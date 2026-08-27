const Joi = require('joi');

const validate = (schema) => (req, res, next) => {
  const { error } = schema.validate(req.body, { abortEarly: false });
  if (error) {
    const messages = error.details.map((d) => d.message);
    return res.status(400).json({ error: messages.join(', ') });
  }
  next();
};

const schemas = {
  register: Joi.object({
    name: Joi.string().min(2).max(100).required(),
    email: Joi.string().email().required(),
    password: Joi.string().min(6).required(),
    role: Joi.string().valid('student', 'merchant').required(),
    university_name: Joi.string().max(200).optional().allow(''),
    phone: Joi.string().max(20).optional().allow(''),
  }),

  login: Joi.object({
    email: Joi.string().email().required(),
    password: Joi.string().required(),
  }),

  product: Joi.object({
    name: Joi.string().min(2).max(200).required(),
    description: Joi.string().max(2000).optional().allow(''),
    price: Joi.number().positive().required(),
    category: Joi.string().required(),
    image_url: Joi.string().uri().optional().allow('', null),
  }),

  order: Joi.object({
    merchant_id: Joi.string().uuid().required(),
    items: Joi.array()
      .items(
        Joi.object({
          product_id: Joi.string().uuid().required(),
          quantity: Joi.number().integer().min(1).required(),
        })
      )
      .min(1)
      .required(),
    university_name: Joi.string().required(),
    campus_name: Joi.string().required(),
    phone_number: Joi.string().required(),
    delivery_location: Joi.string().required(),
    delivery_instructions: Joi.string().optional().allow(''),
    payment_method: Joi.string().valid('cash', 'mobile', 'banking').required(),
    payment_screenshot: Joi.string().uri().optional().allow('', null),
  }),

  uploadScreenshot: Joi.object({
    payment_screenshot: Joi.string().uri().required(),
  }),

  review: Joi.object({
    product_id: Joi.string().uuid().required(),
    rating: Joi.number().integer().min(1).max(5).required(),
    comment: Joi.string().max(1000).optional().allow(''),
  }),
};

module.exports = { validate, schemas };
