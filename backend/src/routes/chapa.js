const router = require('express').Router();
const ctrl = require('../controllers/chapaController');
const { authenticate } = require('../middleware/auth');

// Initialize payment (student must be logged in)
router.post('/initialize', authenticate, ctrl.initializePayment);

// Verify payment by tx_ref
router.get('/verify/:tx_ref', authenticate, ctrl.verifyPayment);

// Webhook callback (no auth — called by Chapa servers)
router.post('/callback', ctrl.callback);

module.exports = router;
