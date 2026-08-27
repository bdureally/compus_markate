const pool = require('../config/db');
const { cloudinary } = require('../config/cloudinary');

exports.createProduct = async (req, res, next) => {
  try {
    const { name, description, price, category, image_url } = req.body;
    // Accept image_url from JSON body (uploaded directly to Cloudinary from Flutter)
    // OR from multer file upload (multipart)
    const finalImageUrl = req.file?.path || image_url || null;

    const result = await pool.query(
      `INSERT INTO products (name, description, price, category, image_url, merchant_id, status)
       VALUES ($1, $2, $3, $4, $5, $6, 'active') RETURNING *`,
      [name, description || '', price, category, finalImageUrl, req.user.id]
    );

    res.status(201).json({ product: result.rows[0] });
  } catch (err) {
    next(err);
  }
};

exports.getProducts = async (req, res, next) => {
  try {
    const { category, search, min_price, max_price, page = 1, limit = 20 } = req.query;
    const offset = (parseInt(page) - 1) * parseInt(limit);

    let where = `WHERE p.status = 'active' AND u.status = 'active'`;
    const params = [];
    let idx = 1;

    if (category) { where += ` AND p.category ILIKE $${idx++}`; params.push(category); }
    if (search) {
      where += ` AND (p.name ILIKE $${idx} OR p.description ILIKE $${idx})`;
      params.push(`%${search}%`);
      idx++;
    }
    if (min_price) { where += ` AND p.price >= $${idx++}`; params.push(min_price); }
    if (max_price) { where += ` AND p.price <= $${idx++}`; params.push(max_price); }

    const dataParams = [...params, parseInt(limit), offset];
    const result = await pool.query(
      `SELECT p.*, u.name as merchant_name FROM products p
       JOIN users u ON p.merchant_id = u.id
       ${where} ORDER BY p.created_at DESC LIMIT $${idx++} OFFSET $${idx++}`,
      dataParams
    );

    const countResult = await pool.query(
      `SELECT COUNT(*) FROM products p JOIN users u ON p.merchant_id = u.id ${where}`,
      params
    );

    res.json({
      products: result.rows,
      total: parseInt(countResult.rows[0].count),
      page: parseInt(page),
      limit: parseInt(limit),
    });
  } catch (err) {
    next(err);
  }
};

exports.getProductById = async (req, res, next) => {
  try {
    const result = await pool.query(
      `SELECT p.*, u.name as merchant_name, u.profile_image as merchant_image
       FROM products p JOIN users u ON p.merchant_id = u.id WHERE p.id = $1`,
      [req.params.id]
    );
    if (!result.rows[0]) return res.status(404).json({ error: 'Product not found' });
    res.json({ product: result.rows[0] });
  } catch (err) {
    next(err);
  }
};

exports.updateProduct = async (req, res, next) => {
  try {
    const { id } = req.params;
    const { name, description, price, category } = req.body;
    const image_url = req.file?.path;
    // Also accept image_url from JSON body (direct Cloudinary upload from Flutter)
    const finalImageUrl = image_url || req.body.image_url;

    const existing = await pool.query('SELECT * FROM products WHERE id = $1', [id]);
    if (!existing.rows[0]) return res.status(404).json({ error: 'Product not found' });

    if (req.user.role !== 'admin' && existing.rows[0].merchant_id !== req.user.id) {
      return res.status(403).json({ error: 'Not authorized' });
    }

    if (image_url && existing.rows[0].image_url) {
      const publicId = existing.rows[0].image_url.split('/').slice(-2).join('/').split('.')[0];
      await cloudinary.uploader.destroy(publicId).catch(() => {});
    }

    const fields = [];
    const values = [];
    let idx = 1;

    if (name) { fields.push(`name = $${idx++}`); values.push(name); }
    if (description !== undefined) { fields.push(`description = $${idx++}`); values.push(description); }
    if (price) { fields.push(`price = $${idx++}`); values.push(price); }
    if (category) { fields.push(`category = $${idx++}`); values.push(category); }
    if (finalImageUrl) { fields.push(`image_url = $${idx++}`); values.push(finalImageUrl); }

    if (!fields.length) return res.json({ product: existing.rows[0] });

    values.push(id);
    const result = await pool.query(
      `UPDATE products SET ${fields.join(', ')} WHERE id = $${idx} RETURNING *`,
      values
    );

    res.json({ product: result.rows[0] });
  } catch (err) {
    next(err);
  }
};

exports.deleteProduct = async (req, res, next) => {
  try {
    const { id } = req.params;
    const existing = await pool.query('SELECT * FROM products WHERE id = $1', [id]);
    if (!existing.rows[0]) return res.status(404).json({ error: 'Product not found' });

    if (req.user.role !== 'admin' && existing.rows[0].merchant_id !== req.user.id) {
      return res.status(403).json({ error: 'Not authorized' });
    }

    // Try to delete from Cloudinary but don't let it block DB deletion
    if (existing.rows[0].image_url && existing.rows[0].image_url.includes('cloudinary')) {
      try {
        const parts = existing.rows[0].image_url.split('/');
        const publicId = parts.slice(-2).join('/').split('.')[0];
        await cloudinary.uploader.destroy(publicId);
      } catch (e) {
        console.error('Cloudinary delete failed:', e.message);
      }
    }

    // Manual cascade to avoid foreign key constraints
    await pool.query('DELETE FROM cart_items WHERE product_id = $1', [id]);
    await pool.query('DELETE FROM favorites WHERE product_id = $1', [id]);
    await pool.query('DELETE FROM reviews WHERE product_id = $1', [id]);
    await pool.query('DELETE FROM order_items WHERE product_id = $1', [id]);
    
    await pool.query('DELETE FROM products WHERE id = $1', [id]);
    res.json({ message: 'Product deleted' });
  } catch (err) {
    next(err);
  }
};

exports.getMerchantProducts = async (req, res, next) => {
  try {
    const result = await pool.query(
      `SELECT * FROM products WHERE merchant_id = $1 ORDER BY created_at DESC`,
      [req.user.id]
    );
    res.json({ products: result.rows });
  } catch (err) {
    next(err);
  }
};

exports.updateProductStatus = async (req, res, next) => {
  try {
    const { id } = req.params;
    const { status } = req.body;
    if (!['active', 'suspended'].includes(status)) {
      return res.status(400).json({ error: 'Invalid status' });
    }
    const result = await pool.query(
      `UPDATE products SET status = $1 WHERE id = $2 RETURNING *`,
      [status, id]
    );
    if (!result.rows[0]) return res.status(404).json({ error: 'Product not found' });
    res.json({ product: result.rows[0] });
  } catch (err) {
    next(err);
  }
};

exports.getAllProductsAdmin = async (req, res, next) => {
  try {
    const result = await pool.query(
      `SELECT p.*, u.name as merchant_name FROM products p
       JOIN users u ON p.merchant_id = u.id ORDER BY p.created_at DESC`
    );
    res.json({ products: result.rows });
  } catch (err) {
    next(err);
  }
};
