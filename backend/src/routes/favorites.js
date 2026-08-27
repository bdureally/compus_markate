const router = require('express').Router();
const ctrl = require('../controllers/favoriteController');
const { authenticate, requireRole } = require('../middleware/auth');

router.use(authenticate, requireRole('student'));

router.get('/', ctrl.getFavorites);
router.post('/', ctrl.addFavorite);
router.delete('/:product_id', ctrl.removeFavorite);

module.exports = router;
