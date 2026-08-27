const pool = require('../config/db');

exports.getAllUsers = async (req, res, next) => {
  try {
    const { role, status, page = 1, limit = 20 } = req.query;
    const offset = (page - 1) * limit;

    let query = `SELECT id, name, email, role, status, profile_image, university_name, phone, created_at
                 FROM users WHERE role != 'admin'`;
    const params = [];
    let idx = 1;

    if (role) { query += ` AND role = $${idx++}`; params.push(role); }
    if (status) { query += ` AND status = $${idx++}`; params.push(status); }

    query += ` ORDER BY created_at DESC LIMIT $${idx++} OFFSET $${idx++}`;
    params.push(parseInt(limit), parseInt(offset));

    const result = await pool.query(query, params);
    res.json({ users: result.rows });
  } catch (err) {
    next(err);
  }
};

exports.updateUserStatus = async (req, res, next) => {
  try {
    const { id } = req.params;
    const { status } = req.body;

    if (!['active', 'suspended', 'pending'].includes(status)) {
      return res.status(400).json({ error: 'Invalid status' });
    }

    const result = await pool.query(
      `UPDATE users SET status = $1 WHERE id = $2 AND role != 'admin'
       RETURNING id, name, email, role, status`,
      [status, id]
    );

    if (!result.rows[0]) return res.status(404).json({ error: 'User not found' });

    await pool.query(
      `INSERT INTO notifications (user_id, message) VALUES ($1, $2)`,
      [id, `Your account status has been updated to: ${status}`]
    );

    res.json({ user: result.rows[0] });
  } catch (err) {
    next(err);
  }
};

exports.deleteUser = async (req, res, next) => {
  try {
    const { id } = req.params;
    await pool.query(`DELETE FROM users WHERE id = $1 AND role != 'admin'`, [id]);
    res.json({ message: 'User deleted' });
  } catch (err) {
    next(err);
  }
};

exports.updateUserRole = async (req, res, next) => {
  try {
    const { id } = req.params;
    const { role } = req.body;
    if (!['admin', 'student', 'merchant'].includes(role)) {
      return res.status(400).json({ error: 'Invalid role' });
    }
    const result = await pool.query(
      `UPDATE users SET role = $1, status = 'active' WHERE id = $2
       RETURNING id, name, email, role, status`,
      [role, id]
    );
    if (!result.rows[0]) return res.status(404).json({ error: 'User not found' });
    res.json({ user: result.rows[0] });
  } catch (err) {
    next(err);
  }
};
