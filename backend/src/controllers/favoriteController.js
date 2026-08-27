const pool = require('../config/db');

exports.getFavorites = async (req, res, next) => {
  try {
    const result = await pool.query(
      `SELECT f.id, p.*, u.name as merchant_name
       FROM favorites f
       JOIN products p ON f.product_id = p.id
       JOIN users u ON p.merchant_id = u.id
       WHERE f.student_id = $1
       ORDER BY f.created_at DESC`,
      [req.user.id]
    );
    res.json({ favorites: result.rows });
  } catch (err) {
    next(err);
  }
};

exports.addFavorite = async (req, res, next) => {
  try {
    const { product_id } = req.body;
    if (!product_id) return res.status(400).json({ error: 'product_id required' });

    await pool.query(
      `INSERT INTO favorites (student_id, product_id) VALUES ($1, $2)
       ON CONFLICT DO NOTHING`,
      [req.user.id, product_id]
    );
    res.status(201).json({ message: 'Added to favorites' });
  } catch (err) {
    next(err);
  }
};

exports.removeFavorite = async (req, res, next) => {
  try {
    await pool.query(
      'DELETE FROM favorites WHERE student_id = $1 AND product_id = $2',
      [req.user.id, req.params.product_id]
    );
    res.json({ message: 'Removed from favorites' });
  } catch (err) {
    next(err);
  }
};
