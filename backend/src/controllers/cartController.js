const pool = require('../config/db');

const getOrCreateCart = async (studentId) => {
  let result = await pool.query('SELECT id FROM carts WHERE student_id = $1', [studentId]);
  if (!result.rows[0]) {
    result = await pool.query(
      'INSERT INTO carts (student_id) VALUES ($1) RETURNING id',
      [studentId]
    );
  }
  return result.rows[0].id;
};

exports.getCart = async (req, res, next) => {
  try {
    const cartId = await getOrCreateCart(req.user.id);

    const result = await pool.query(
      `SELECT ci.id, ci.quantity, p.id as product_id, p.name, p.price,
              p.image_url, p.category, u.name as merchant_name, p.merchant_id
       FROM cart_items ci
       JOIN products p ON ci.product_id = p.id
       JOIN users u ON p.merchant_id = u.id
       WHERE ci.cart_id = $1`,
      [cartId]
    );

    const items = result.rows;
    const total = items.reduce((sum, i) => sum + i.price * i.quantity, 0);

    res.json({ items, total: parseFloat(total.toFixed(2)) });
  } catch (err) {
    next(err);
  }
};

exports.addToCart = async (req, res, next) => {
  try {
    const { product_id, quantity = 1 } = req.body;

    if (!product_id) return res.status(400).json({ error: 'product_id required' });

    const product = await pool.query(
      `SELECT id FROM products WHERE id = $1 AND status = 'active'`,
      [product_id]
    );
    if (!product.rows[0]) return res.status(404).json({ error: 'Product not found' });

    const cartId = await getOrCreateCart(req.user.id);

    // Upsert: if exists, increment quantity
    await pool.query(
      `INSERT INTO cart_items (cart_id, product_id, quantity)
       VALUES ($1, $2, $3)
       ON CONFLICT (cart_id, product_id)
       DO UPDATE SET quantity = cart_items.quantity + $3`,
      [cartId, product_id, quantity]
    );

    res.json({ message: 'Added to cart' });
  } catch (err) {
    next(err);
  }
};

exports.updateCartItem = async (req, res, next) => {
  try {
    const { product_id, quantity } = req.body;
    const cartId = await getOrCreateCart(req.user.id);

    if (quantity <= 0) {
      await pool.query(
        'DELETE FROM cart_items WHERE cart_id = $1 AND product_id = $2',
        [cartId, product_id]
      );
    } else {
      await pool.query(
        'UPDATE cart_items SET quantity = $1 WHERE cart_id = $2 AND product_id = $3',
        [quantity, cartId, product_id]
      );
    }

    res.json({ message: 'Cart updated' });
  } catch (err) {
    next(err);
  }
};

exports.removeFromCart = async (req, res, next) => {
  try {
    const { product_id } = req.params;
    const cartId = await getOrCreateCart(req.user.id);
    await pool.query(
      'DELETE FROM cart_items WHERE cart_id = $1 AND product_id = $2',
      [cartId, product_id]
    );
    res.json({ message: 'Removed from cart' });
  } catch (err) {
    next(err);
  }
};

exports.clearCart = async (req, res, next) => {
  try {
    const cartId = await getOrCreateCart(req.user.id);
    await pool.query('DELETE FROM cart_items WHERE cart_id = $1', [cartId]);
    res.json({ message: 'Cart cleared' });
  } catch (err) {
    next(err);
  }
};
