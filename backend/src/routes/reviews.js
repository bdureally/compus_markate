const router = require('express').Router();
const ctrl = require('../controllers/reviewController');
const { authenticate, requireRole } = require('../middleware/auth');
const { validate, schemas } = require('../middleware/validate');

router.post('/', authenticate, requireRole('student'), validate(schemas.review), ctrl.createReview);
router.get('/product/:id', ctrl.getProductReviews);

module.exports = router;
