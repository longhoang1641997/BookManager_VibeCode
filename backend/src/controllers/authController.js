import crypto from 'crypto';
import prisma from '../config/database.js';
import { supabaseAdmin } from '../config/supabase.js';

/**
 * Register a new user
 * Creates a user account with status "pending" (Chờ xác nhận)
 * 
 * Integration with Supabase Auth:
 * 1. Create user in Supabase Auth (handles email uniqueness)
 * 2. Get user_id from auth.users
 * 3. Create profile in our database with that user_id
 */
export const register = async (req, res) => {
  try {
    const { email, name, password } = req.validatedData;

    let userId;

    // If Supabase is configured, use Supabase Auth
    if (supabaseAdmin) {
      // Create user in Supabase Auth
      const { data: authData, error: authError } = await supabaseAdmin.auth.admin.createUser({
        email,
        password,
        email_confirm: false, // User needs to confirm email or admin approval
      });

      if (authError) {
        // Handle Supabase Auth errors
        if (authError.message.includes('already registered') || authError.status === 422) {
          return res.status(409).json({
            success: false,
            message: 'Email đã tồn tại',
          });
        }

        throw authError;
      }

      userId = authData.user.id;
    } else {
      // Fallback for development without Supabase
      // In production, Supabase should always be configured
      console.warn('Supabase not configured. Using mock user creation.');
      
      // Check if user already exists by email
      const existingUser = await prisma.$queryRaw`
        SELECT id FROM auth.users WHERE email = ${email} LIMIT 1
      `;
      
      if (existingUser && existingUser.length > 0) {
        userId = existingUser[0].id;
      } else {
        userId = crypto.randomUUID();
        
        // Create user in auth.users table (required for foreign key constraint)
        // Note: This is a development fallback. In production, use Supabase Auth.
        // We insert minimal required fields - Supabase manages the rest
        try {
          await prisma.$executeRaw`
            INSERT INTO auth.users (id, email, created_at, updated_at, raw_app_meta_data, raw_user_meta_data)
            VALUES (
              ${userId}::uuid, 
              ${email}, 
              now(), 
              now(),
              '{}'::jsonb,
              '{}'::jsonb
            )
            ON CONFLICT (id) DO NOTHING
          `;
        } catch (dbError) {
          // If insert fails, try to get existing user by email again
          const retryUser = await prisma.$queryRaw`
            SELECT id FROM auth.users WHERE email = ${email} LIMIT 1
          `;
          
          if (retryUser && retryUser.length > 0) {
            userId = retryUser[0].id;
          } else {
            console.error('Failed to create user in auth.users:', dbError);
            throw dbError;
          }
        }
      }
    }

    // Check if profile already exists (shouldn't happen if Supabase Auth worked)
    const existingProfile = await prisma.profile.findUnique({
      where: { userId },
    });

    if (existingProfile) {
      return res.status(409).json({
        success: false,
        message: 'Tài khoản đã tồn tại',
      });
    }

    // Create profile in our database
    const profile = await prisma.profile.create({
      data: {
        userId,
        name,
        role: 'reader',
        status: 'pending', // Chờ xác nhận
      },
    });

    res.status(201).json({
      success: true,
      message: 'Đăng ký thành công. Tài khoản của bạn đang chờ xác nhận.',
      data: {
        id: profile.id,
        email,
        name: profile.name,
        status: profile.status,
      },
    });
  } catch (error) {
    console.error('Registration error:', error);

    // Handle Prisma unique constraint violation
    if (error.code === 'P2002') {
      return res.status(409).json({
        success: false,
        message: 'Email đã tồn tại',
      });
    }

    // Handle Supabase errors
    if (error.status === 422 || error.message?.includes('already registered')) {
      return res.status(409).json({
        success: false,
        message: 'Email đã tồn tại',
      });
    }

    res.status(500).json({
      success: false,
      message: 'Lỗi hệ thống. Vui lòng thử lại sau.',
    });
  }
};
