# Prisma Setup với Supabase

## ⚠️ QUAN TRỌNG: Không sử dụng `prisma db push` hoặc `prisma migrate`

Khi sử dụng Prisma với Supabase có foreign keys đến schema `auth`, bạn **KHÔNG THỂ** sử dụng:
- ❌ `prisma db push` - Sẽ báo lỗi về cross-schema references
- ❌ `prisma migrate` - Sẽ báo lỗi về cross-schema references

## Vấn đề

1. **Foreign key cross-schema:**
   - Bảng `profiles` có foreign key đến `auth.users(id)`
   - Prisma yêu cầu schema `auth` phải có trong `schemas` để validate
   - Nhưng nếu thêm `auth` vào, sẽ gây lỗi: "must be owner of table identities"

2. **Schema `auth` là schema hệ thống:**
   - Schema `auth` được quản lý bởi Supabase
   - Prisma không có quyền thay đổi các bảng trong schema `auth`

## Giải pháp

### 1. Chỉ sử dụng schema `public` trong Prisma:
```prisma
datasource db {
  provider = "postgresql"
  url      = env("DATABASE_URL")
  directUrl = env("DIRECT_URL")
  schemas  = ["public"]  // Chỉ public, không có auth
}
```

### 2. Sử dụng SQL migrations thay vì Prisma migrations:
- Supabase có RLS policies, triggers, và foreign keys phức tạp
- Prisma không thể quản lý cross-schema foreign keys
- **Chỉ sử dụng SQL migrations trực tiếp trên Supabase**

### 3. Prisma chỉ dùng để generate client:
- Prisma Client vẫn hoạt động bình thường với các bảng trong schema `public`
- Foreign keys đến `auth.users` hoạt động ở database level, không cần Prisma validate

## Cách sử dụng đúng

### ✅ Generate Prisma Client (sau khi đã chạy SQL migrations)
```bash
cd backend
npm run prisma:generate
```

### ✅ Chạy SQL migrations trên Supabase:
1. Mở Supabase Dashboard → SQL Editor
2. Chạy `migrations/schema.sql` để tạo schema ban đầu
3. Chạy `migrations/fix_book_quantities_issues.sql` để fix bugs (nếu cần)

### ✅ Prisma Studio (để xem dữ liệu)
```bash
npm run prisma:studio
```

### ❌ KHÔNG sử dụng:
```bash
# KHÔNG chạy các lệnh này:
npx prisma db push
npx prisma migrate dev
npx prisma migrate deploy
```

## Workflow đúng

1. **Tạo/update database schema:**
   - Viết SQL migrations trong thư mục `migrations/`
   - Chạy SQL migrations trên Supabase SQL Editor

2. **Update Prisma schema (nếu cần):**
   - Chỉ cập nhật Prisma schema để match với database
   - Không thêm foreign keys đến `auth.users` trong Prisma schema

3. **Generate Prisma Client:**
   ```bash
   npm run prisma:generate
   ```

## Lưu ý

- Foreign key `REFERENCES auth.users(id)` được định nghĩa trong SQL migrations
- Prisma schema không cần (và không thể) định nghĩa foreign key đến `auth.users`
- Prisma Client vẫn có thể query các bảng trong schema `public` bình thường
- Supabase Auth được quản lý hoàn toàn bởi Supabase, không qua Prisma

