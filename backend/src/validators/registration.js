import Joi from 'joi';

export const registrationSchema = Joi.object({
  email: Joi.string()
    .email({ tlds: { allow: false } })
    .required()
    .messages({
      'string.email': 'Email không hợp lệ',
      'string.empty': 'Email không được để trống',
      'any.required': 'Email là bắt buộc',
    }),
  
  name: Joi.string()
    .trim()
    .min(1)
    .max(50)
    .required()
    .messages({
      'string.empty': 'Tên không được để trống',
      'string.max': 'Tên không được vượt quá 50 ký tự',
      'any.required': 'Tên là bắt buộc',
    }),
  
  password: Joi.string()
    .min(8)
    .max(16)
    .required()
    .messages({
      'string.min': 'Mật khẩu phải có tối thiểu 8 ký tự',
      'string.max': 'Mật khẩu không được vượt quá 16 ký tự',
      'string.empty': 'Mật khẩu không được để trống',
      'any.required': 'Mật khẩu là bắt buộc',
    }),
  
  confirmPassword: Joi.string()
    .valid(Joi.ref('password'))
    .required()
    .messages({
      'any.only': 'Mật khẩu xác nhận không khớp',
      'string.empty': 'Mật khẩu xác nhận không được để trống',
      'any.required': 'Mật khẩu xác nhận là bắt buộc',
    }),
});


