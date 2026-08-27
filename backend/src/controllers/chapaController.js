const axios = require('axios');

const CHAPA_SECRET = process.env.CHAPA_SECRET_KEY;
const CHAPA_BASE = 'https://api.chapa.co/v1';

// Initialize Chapa payment — returns checkout URL
exports.initializePayment = async (req, res) => {
  try {
    const { amount, email, first_name, last_name, tx_ref, phone_number } = req.body;

    if (!amount || !email || !tx_ref) {
      return res.status(400).json({ error: 'amount, email, and tx_ref are required' });
    }

    const payload = {
      amount: String(amount),
      currency: 'ETB',
      email,
      first_name: first_name || 'Student',
      last_name: last_name || 'User',
      phone_number: phone_number || '',
      tx_ref,
      callback_url: 'https://campus-marketplace.example.com/chapa/callback',
      return_url: 'https://campus-marketplace.example.com/chapa/success',
    };

    const response = await axios.post(`${CHAPA_BASE}/transaction/initialize`, payload, {
      headers: {
        Authorization: `Bearer ${CHAPA_SECRET}`,
        'Content-Type': 'application/json',
      },
      timeout: 15000,
    });

    const checkoutUrl = response.data?.data?.checkout_url;
    if (!checkoutUrl) {
      console.error('[Chapa] No checkout_url in response:', response.data);
      return res.status(500).json({ error: 'Failed to get checkout URL from Chapa' });
    }

    res.json({ checkout_url: checkoutUrl, tx_ref });
  } catch (err) {
    const chapaError = err.response?.data;
    const msg = chapaError?.message || chapaError?.error || err.message || 'Chapa payment failed';
    console.error('[Chapa Init Error]', chapaError || err.message);
    res.status(500).json({ error: msg });
  }
};

// Verify payment status
exports.verifyPayment = async (req, res) => {
  try {
    const { tx_ref } = req.params;

    const response = await axios.get(`${CHAPA_BASE}/transaction/verify/${tx_ref}`, {
      headers: { Authorization: `Bearer ${CHAPA_SECRET}` },
      timeout: 15000,
    });

    const status = response.data?.data?.status;
    res.json({ status, data: response.data?.data });
  } catch (err) {
    const msg = err.response?.data?.message || err.message;
    console.error('[Chapa Verify Error]', msg);
    res.status(500).json({ error: msg });
  }
};

// Webhook callback from Chapa
exports.callback = async (req, res) => {
  console.log('[Chapa Callback]', req.body);
  res.json({ status: 'received' });
};
