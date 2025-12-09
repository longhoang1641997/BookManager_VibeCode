import express from 'express';
import { register } from '../controllers/authController.js';
import { validate, registrationSchema } from '../utils/validation.js';

const router = express.Router();

// POST /api/auth/register
router.post('/register', validate(registrationSchema), register);

export default router;
