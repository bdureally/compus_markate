const router = require('express').Router();
const ctrl = require('../controllers/cartController');
const { authenticate, requireRole } = require('../middleware/auth');

router.use(authenticate, requireRole('student'));

router.get('/', ctrl.getCart);
router.post('/add', ctrl.addToCart);
router.put('/update', ctrl.updateCartItem);
router.delete('/remove/:product_id', ctrl.removeFromCart);
router.delete('/clear', ctrl.clearCart);

module.exports = router;
