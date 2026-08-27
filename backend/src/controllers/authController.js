const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const pool = require('../config/db');

const signToken = (user) =>
  jwt.sign(
    { id: user.id, role: user.role },
    process.env.JWT_SECRET,
    { expiresIn: process.env.JWT_EXPIRES_IN || '7d' }
  );

exports.register = async (req, res, next) => {
  try {
    const { name, email, password, role, university_name, phone } = req.body;
    const existing = await pool.query('SELECT id FROM users WHERE email = $1', [email]);
    if (existing.rows[0]) return res.status(409).json({ error: 'Email already registered' });

    const hashed = await bcrypt.hash(password, 12);
    const status = role === 'merchant' ? 'pending' : 'active';

    const result = await pool.query(
      `INSERT INTO users (name, email, password, role, status, university_name, phone)
       VALUES ($1,$2,$3,$4,$5,$6,$7)
       RETURNING id, name, email, role, status, profile_image, university_name, phone`,
      [name, email, hashed, role, status, university_name || null, phone || null]
    );
    const user = result.rows[0];
    res.status(201).json({ token: signToken(user), user });
  } catch (err) { next(err); }
};

exports.login = async (req, res, next) => {
  try {
    const { email, password } = req.body;
    const result = await pool.query(
      `SELECT id, name, email, password, role, status, profile_image, university_name, phone
       FROM users WHERE email = $1`, [email]
    );
    const user = result.rows[0];
    if (!user) return res.status(401).json({ error: 'Invalid email or password' });

    const valid = await bcrypt.compare(password, user.password);
    if (!valid) return res.status(401).json({ error: 'Invalid email or password' });
    if (user.status === 'suspended') return res.status(403).json({ error: 'Account suspended. Contact admin.' });

    const { password: _, ...safeUser } = user;
    res.json({ token: signToken(safeUser), user: safeUser });
  } catch (err) { next(err); }
};

exports.getMe = async (req, res) => {
  res.json({ user: req.user });
};

exports.updateProfile = async (req, res, next) => {
  try {
    const { name, university_name, phone, profile_image } = req.body;
    const finalImage = req.file?.path || profile_image || null;

    console.log('[updateProfile] body:', req.body);
    console.log('[updateProfile] finalImage:', finalImage);

    // Build update query dynamically with correct $N placeholders
    const setClauses = [];
    const values = [];
    let n = 1;

    if (name)          { setClauses.push('name = $' + n++);             values.push(name); }
    if (university_name != null) { setClauses.push('university_name = $' + n++); values.push(university_name); }
    if (phone != null) { setClauses.push('phone = $' + n++);            values.push(phone); }
    if (finalImage)    { setClauses.push('profile_image = $' + n++);    values.push(finalImage); }

    if (!setClauses.length) return res.json({ user: req.user });

    values.push(req.user.id);
    const sql = `UPDATE users SET ${setClauses.join(', ')} WHERE id = $${n}
                 RETURNING id, name, email, role, status, profile_image, university_name, phone`;

    const result = await pool.query(sql, values);
    res.json({ user: result.rows[0] });
  } catch (err) { next(err); }
};
