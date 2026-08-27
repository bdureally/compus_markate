const pool = require('../config/db');

exports.createReview = async (req, res, next) => {
  try {
    const { product_id, rating, comment } = req.body;

    // Check product exists
    const product = await pool.query('SELECT id FROM products WHERE id = $1', [product_id]);
    if (!product.rows[0]) return res.status(404).json({ error: 'Product not found' });

    const result = await pool.query(
      `INSERT INTO reviews (product_id, student_id, rating, comment)
       VALUES ($1, $2, $3, $4)
       ON CONFLICT (product_id, student_id)
       DO UPDATE SET rating = $3, comment = $4, created_at = NOW()
       RETURNING *`,
      [product_id, req.user.id, rating, comment || '']
    );

    // Update product average rating
    await pool.query(
      `UPDATE products SET
         rating = (SELECT AVG(rating) FROM reviews WHERE product_id = $1),
         reviews_count = (SELECT COUNT(*) FROM reviews WHERE product_id = $1)
       WHERE id = $1`,
      [product_id]
    );

    res.status(201).json({ review: result.rows[0] });
  } catch (err) {
    next(err);
  }
};

exports.getProductReviews = async (req, res, next) => {
  try {
    const result = await pool.query(
      `SELECT r.*, u.name as student_name, u.profile_image as student_image
       FROM reviews r JOIN users u ON r.student_id = u.id
       WHERE r.product_id = $1
       ORDER BY r.created_at DESC`,
      [req.params.id]
    );
    res.json({ reviews: result.rows });
  } catch (err) {
    next(err);
  }
};
