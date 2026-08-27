const router = require('express').Router();
const ctrl = require('../controllers/orderController');
const { authenticate, requireRole } = require('../middleware/auth');
const { validate, schemas } = require('../middleware/validate');

router.post('/', authenticate, requireRole('student'), validate(schemas.order), ctrl.createOrder);
router.get('/student', authenticate, requireRole('student'), ctrl.getStudentOrders);
router.get('/merchant', authenticate, requireRole('merchant'), ctrl.getMerchantOrders);
router.get('/', authenticate, requireRole('admin'), ctrl.getAllOrders);
router.put('/:id/status', authenticate, requireRole('merchant', 'admin'), ctrl.updateOrderStatus);
router.put('/:id/screenshot', authenticate, requireRole('student'), validate(schemas.uploadScreenshot), ctrl.uploadPaymentScreenshot);

module.exports = router;
