const pool = require('../config/db');

exports.createOrder = async (req, res, next) => {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    const {
      merchant_id, items, university_name, campus_name,
      phone_number, delivery_location, delivery_instructions,
      payment_method, payment_screenshot,
    } = req.body;

    // Fetch product prices (price snapshot)
    let total = 0;
    const enrichedItems = [];

    for (const item of items) {
      const p = await client.query(
        `SELECT id, price, merchant_id FROM products WHERE id = $1 AND status = 'active'`,
        [item.product_id]
      );
      if (!p.rows[0]) {
        await client.query('ROLLBACK');
        return res.status(400).json({ error: `Product ${item.product_id} not found` });
      }
      const price = parseFloat(p.rows[0].price);
      total += price * item.quantity;
      enrichedItems.push({ ...item, price_snapshot: price });
    }

    total = parseFloat((total + 20).toFixed(2)); // +20 delivery fee

    // Create order
    const orderResult = await client.query(
      `INSERT INTO orders
         (student_id, merchant_id, total_price, university_name, campus_name,
          phone_number, delivery_location, delivery_instructions, payment_method, payment_screenshot)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10)
       RETURNING *`,
      [
        req.user.id, merchant_id, total, university_name, campus_name,
        phone_number, delivery_location, delivery_instructions || '',
        payment_method, payment_screenshot || null,
      ]
    );

    const order = orderResult.rows[0];

    // Insert order items
    for (const item of enrichedItems) {
      await client.query(
        `INSERT INTO order_items (order_id, product_id, quantity, price_snapshot)
         VALUES ($1, $2, $3, $4)`,
        [order.id, item.product_id, item.quantity, item.price_snapshot]
      );
    }

    // Clear cart
    const cart = await client.query(
      'SELECT id FROM carts WHERE student_id = $1', [req.user.id]
    );
    if (cart.rows[0]) {
      await client.query('DELETE FROM cart_items WHERE cart_id = $1', [cart.rows[0].id]);
    }

    // Notify student
    await client.query(
      `INSERT INTO notifications (user_id, message, order_id) VALUES ($1, $2, $3)`,
      [req.user.id, `Order #${order.id.slice(-6).toUpperCase()} placed successfully!`, order.id]
    );

    // Notify merchant
    await client.query(
      `INSERT INTO notifications (user_id, message, order_id) VALUES ($1, $2, $3)`,
      [merchant_id, `New order received from ${req.user.name}`, order.id]
    );

    await client.query('COMMIT');
    res.status(201).json({ order });
  } catch (err) {
    await client.query('ROLLBACK');
    next(err);
  } finally {
    client.release();
  }
};

const getOrdersWithItems = async (whereClause, params) => {
  const orders = await pool.query(
    `SELECT o.*,
            s.name as student_name, s.email as student_email,
            m.name as merchant_name
     FROM orders o
     JOIN users s ON o.student_id = s.id
     JOIN users m ON o.merchant_id = m.id
     ${whereClause}
     ORDER BY o.created_at DESC`,
    params
  );

  for (const order of orders.rows) {
    const items = await pool.query(
      `SELECT oi.*, p.name as product_name, p.image_url
       FROM order_items oi JOIN products p ON oi.product_id = p.id
       WHERE oi.order_id = $1`,
      [order.id]
    );
    order.items = items.rows;
  }

  return orders.rows;
};

exports.getStudentOrders = async (req, res, next) => {
  try {
    const orders = await getOrdersWithItems('WHERE o.student_id = $1', [req.user.id]);
    res.json({ orders });
  } catch (err) {
    next(err);
  }
};

exports.getMerchantOrders = async (req, res, next) => {
  try {
    const orders = await getOrdersWithItems('WHERE o.merchant_id = $1', [req.user.id]);
    res.json({ orders });
  } catch (err) {
    next(err);
  }
};

exports.getAllOrders = async (req, res, next) => {
  try {
    const orders = await getOrdersWithItems('', []);
    res.json({ orders });
  } catch (err) {
    next(err);
  }
};

exports.updateOrderStatus = async (req, res, next) => {
  try {
    const { id } = req.params;
    const { status } = req.body;

    const validStatuses = ['pending', 'confirmed', 'out_for_delivery', 'delivered', 'cancelled'];
    if (!validStatuses.includes(status)) {
      return res.status(400).json({ error: 'Invalid status' });
    }

    const order = await pool.query('SELECT * FROM orders WHERE id = $1', [id]);
    if (!order.rows[0]) return res.status(404).json({ error: 'Order not found' });

    // Merchants can only update their own orders
    if (req.user.role === 'merchant' && order.rows[0].merchant_id !== req.user.id) {
      return res.status(403).json({ error: 'Not authorized' });
    }

    const result = await pool.query(
      'UPDATE orders SET status = $1 WHERE id = $2 RETURNING *',
      [status, id]
    );

    // Notify student
    const messages = {
      confirmed: 'Your order has been confirmed by the merchant!',
      out_for_delivery: 'Your order is out for delivery!',
      delivered: 'Your order has been delivered. Enjoy!',
      cancelled: 'Your order was cancelled.',
    };

    if (messages[status]) {
      await pool.query(
        `INSERT INTO notifications (user_id, message, order_id) VALUES ($1, $2, $3)`,
        [order.rows[0].student_id, messages[status], id]
      );
    }

    res.json({ order: result.rows[0] });
  } catch (err) {
    next(err);
  }
};

exports.uploadPaymentScreenshot = async (req, res, next) => {
  try {
    const { id } = req.params;
    const { payment_screenshot } = req.body;

    const order = await pool.query('SELECT * FROM orders WHERE id = $1', [id]);
    if (!order.rows[0]) return res.status(404).json({ error: 'Order not found' });

    // Students can only update their own orders
    if (order.rows[0].student_id !== req.user.id) {
      return res.status(403).json({ error: 'Not authorized' });
    }

    const result = await pool.query(
      'UPDATE orders SET payment_screenshot = $1 WHERE id = $2 RETURNING *',
      [payment_screenshot, id]
    );

    // Notify merchant
    await pool.query(
      `INSERT INTO notifications (user_id, message, order_id) VALUES ($1, $2, $3)`,
      [order.rows[0].merchant_id, `Payment screenshot uploaded for order #${id.slice(-6).toUpperCase()}`, id]
    );

    // Notify all admins
    const admins = await pool.query("SELECT id FROM users WHERE role = 'admin'");
    for (const admin of admins.rows) {
      await pool.query(
        `INSERT INTO notifications (user_id, message, order_id) VALUES ($1, $2, $3)`,
        [admin.id, `Payment screenshot uploaded for order #${id.slice(-6).toUpperCase()} by ${req.user.name}`, id]
      );
    }

    res.json({ order: result.rows[0] });
  } catch (err) {
    next(err);
  }
};
