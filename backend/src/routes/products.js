const router = require('express').Router();
const ctrl = require('../controllers/productController');
const { authenticate, requireRole, requireMerchantActive } = require('../middleware/auth');
const { validate, schemas } = require('../middleware/validate');
const { uploadProduct } = require('../config/cloudinary');

// Public
router.get('/', ctrl.getProducts);
router.get('/admin/all', authenticate, requireRole('admin'), ctrl.getAllProductsAdmin);
router.get('/merchant/mine', authenticate, requireRole('merchant'), ctrl.getMerchantProducts);
router.get('/:id', ctrl.getProductById);

// Merchant — accepts both JSON (image already on Cloudinary) and multipart
router.post(
  '/',
  authenticate,
  requireRole('merchant'),
  requireMerchantActive,
  (req, res, next) => {
    // If multipart, run multer; otherwise skip to controller
    const ct = req.headers['content-type'] || '';
    if (ct.includes('multipart')) {
      uploadProduct.single('image')(req, res, next);
    } else {
      next();
    }
  },
  validate(schemas.product),
  ctrl.createProduct
);

router.put(
  '/:id',
  authenticate,
  requireRole('merchant', 'admin'),
  (req, res, next) => {
    const ct = req.headers['content-type'] || '';
    if (ct.includes('multipart')) {
      uploadProduct.single('image')(req, res, next);
    } else {
      next();
    }
  },
  ctrl.updateProduct
);

router.delete('/:id', authenticate, requireRole('merchant', 'admin'), ctrl.deleteProduct);

// Admin only
router.put('/:id/status', authenticate, requireRole('admin'), ctrl.updateProductStatus);

module.exports = router;
