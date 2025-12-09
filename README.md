# Hệ Thống Quản Lý Thư Viện

Hệ thống quản lý thư viện web-based cho phép độc giả mượn trả sách trực tuyến và nhân viên quản lý kho sách hiệu quả.

## Tech Stack

### Backend
- Node.js (v18+)
- Express.js
- Prisma ORM
- PostgreSQL (Supabase)
- Joi (Validation)
- JWT (Authentication)
- Supabase Auth

### Frontend
- React 18
- Vite
- TailwindCSS
- React Router DOM
- React Hook Form
- Axios
- Day.js

## Cài đặt

### Backend

1. Di chuyển vào thư mục backend:
```bash
cd backend
```

2. Cài đặt dependencies:
```bash
npm install
```

3. Tạo file `.env` từ `env.example`:
```bash
cp env.example .env
```

4. Cấu hình các biến môi trường trong `.env`:
- `DATABASE_URL`: Connection string đến PostgreSQL database (từ Supabase Dashboard > Settings > Database)
- `DIRECT_URL`: Direct connection URL (cho migrations, giống DATABASE_URL)
- `SUPABASE_URL`: URL của Supabase project (từ Supabase Dashboard > Settings > API)
- `SUPABASE_ANON_KEY`: Anon/Public key từ Supabase
- `SUPABASE_SERVICE_ROLE_KEY`: Service role key từ Supabase (WARNING: Không bao giờ expose trong client-side)
- `JWT_SECRET`: Secret key cho JWT (tạo bằng: `openssl rand -base64 32`)
- `JWT_EXPIRES_IN`: Thời hạn JWT token (mặc định: "24h")
- `PORT`: Port cho server (mặc định: 3001)
- `NODE_ENV`: Môi trường (development/production)
- `CORS_ORIGIN`: CORS origin cho frontend (mặc định: "http://localhost:3000")

5. Chạy SQL migrations trên Supabase:
   - Mở Supabase Dashboard → SQL Editor
   - Copy và chạy nội dung từ `migrations/schema.sql`
   - Copy và chạy nội dung từ `migrations/fix_book_quantities_issues.sql` (nếu cần)

6. Generate Prisma Client:
```bash
npm run prisma:generate
```

**Lưu ý:** Không sử dụng `prisma db push` hoặc `prisma migrate` với Supabase vì có foreign keys đến schema `auth`. Xem `backend/PRISMA_SETUP.md` để biết thêm chi tiết.

6. Khởi chạy server:
```bash
npm run dev
```

Server sẽ chạy tại `http://localhost:3001`

### Frontend

1. Di chuyển vào thư mục frontend:
```bash
cd frontend
```

2. Cài đặt dependencies:
```bash
npm install
```

3. (Tùy chọn) Tạo file `.env` từ `env.example` nếu cần cấu hình API URL:
```bash
cp env.example .env
```

4. Cấu hình các biến môi trường trong `.env` (nếu cần):
- `VITE_API_URL`: URL của backend API (mặc định: "http://localhost:3001")
- `VITE_SUPABASE_URL`: Supabase URL (nếu frontend cần truy cập Supabase trực tiếp)
- `VITE_SUPABASE_ANON_KEY`: Supabase Anon key (nếu frontend cần truy cập Supabase trực tiếp)

5. Khởi chạy development server:
```bash
npm run dev
```

Frontend sẽ chạy tại `http://localhost:3000`

## Cấu trúc dự án

```
library_starter/
├── backend/
│   ├── src/
│   │   ├── config/          # Database, Supabase config
│   │   ├── controllers/     # Route controllers
│   │   ├── routes/          # API routes
│   │   ├── utils/           # Utilities (validation, etc.)
│   │   └── server.js        # Express server
│   ├── prisma/
│   │   └── schema.prisma    # Prisma schema
│   └── package.json
├── frontend/
│   ├── src/
│   │   ├── components/      # React components
│   │   │   └── layout/     # Layout components
│   │   ├── pages/          # Page components
│   │   ├── config/         # Axios config
│   │   ├── App.jsx         # Main app component
│   │   └── main.jsx        # Entry point
│   └── package.json
├── design/                  # Design documents
├── migrations/              # SQL migrations
└── PRD.md                   # Product Requirements Document
```

## Tính năng đã triển khai

- ✅ Đăng ký tài khoản (2.1.1)
  - Validation đầy đủ theo yêu cầu
  - Tích hợp Supabase Auth
  - Tạo profile với trạng thái "pending"

## Tính năng đang phát triển

- ⏳ Đăng nhập (2.1.2)
- ⏳ Hồ sơ cá nhân (2.1.3)

## API Endpoints

### Authentication

- `POST /api/auth/register` - Đăng ký tài khoản mới
  - Body: `{ email, name, password, confirmPassword }`
  - Response: `{ success, message, data }`

## Development

### Backend
- `npm run dev` - Chạy server với auto-reload
- `npm run prisma:studio` - Mở Prisma Studio để xem database

### Frontend
- `npm run dev` - Chạy development server
- `npm run build` - Build production
- `npm run preview` - Preview production build

## Notes

- Database schema được quản lý bằng Prisma
- Authentication sử dụng Supabase Auth
- Frontend sử dụng Vite để build nhanh
- TailwindCSS được cấu hình với custom colors và utilities

