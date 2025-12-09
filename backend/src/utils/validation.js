import Joi from 'joi';

// Email validation schema
export const emailSchema = Joi.string()
  .email({ tlds: { allow: false } })
  .required()
  .messages({
    'string.email': 'Email không hợp lệ',
    'any.required': 'Email là bắt buộc',
  });

// Name validation schema
export const nameSchema = Joi.string()
  .trim()
  .min(1)
  .max(50)
  .required()
  .messages({
    'string.empty': 'Tên không được để trống',
    'string.max': 'Tên tối đa 50 ký tự',
    'any.required': 'Tên là bắt buộc',
  });

// Password validation schema
export const passwordSchema = Joi.string()
  .min(8)
  .max(16)
  .required()
  .messages({
    'string.min': 'Mật khẩu tối thiểu 8 ký tự',
    'string.max': 'Mật khẩu tối đa 16 ký tự',
    'any.required': 'Mật khẩu là bắt buộc',
  });

// Registration validation schema
export const registrationSchema = Joi.object({
  email: emailSchema,
  name: nameSchema,
  password: passwordSchema,
  confirmPassword: Joi.string()
    .valid(Joi.ref('password'))
    .required()
    .messages({
      'any.only': 'Mật khẩu xác nhận không khớp',
      'any.required': 'Xác nhận mật khẩu là bắt buộc',
    }),
});

// Validation middleware
export const validate = (schema) => {
  return (req, res, next) => {
    const { error, value } = schema.validate(req.body, {
      abortEarly: false,
      stripUnknown: true,
    });

    if (error) {
      const errors = error.details.map((detail) => ({
        field: detail.path.join('.'),
        message: detail.message,
      }));

      return res.status(400).json({
        success: false,
        message: 'Dữ liệu không hợp lệ',
        errors,
      });
    }

    req.validatedData = value;
    next();
  };
};

