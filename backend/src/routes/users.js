const router = require('express').Router();
const { getAllUsers, updateUserStatus, updateUserRole, deleteUser } = require('../controllers/userController');
const { authenticate, requireRole } = require('../middleware/auth');

router.use(authenticate, requireRole('admin'));

router.get('/', getAllUsers);
router.put('/:id/status', updateUserStatus);
router.put('/:id/role', updateUserRole);
router.delete('/:id', deleteUser);

module.exports = router;
