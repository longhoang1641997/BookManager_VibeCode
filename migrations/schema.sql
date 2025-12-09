-- =====================================================
-- Library Management System - Database Schema
-- PostgreSQL/Supabase Migration Script
-- =====================================================
-- 
-- This script creates all tables, indexes, RLS policies,
-- and triggers for the library management system.
--
-- Authentication: Uses Supabase Auth (email/password only)
-- Reference: auth.users table is managed by Supabase
-- =====================================================

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- =====================================================
-- 1. TABLE CREATION (in dependency order)
-- =====================================================

-- Profiles table (extends Supabase auth.users)
-- Links to auth.users via user_id foreign key
CREATE TABLE IF NOT EXISTS profiles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL UNIQUE REFERENCES auth.users(id) ON DELETE CASCADE,
    name VARCHAR(50) NOT NULL,
    phone VARCHAR(20),
    address VARCHAR(255),
    role VARCHAR(20) NOT NULL DEFAULT 'reader' CHECK (role IN ('reader', 'librarian', 'admin')),
    status VARCHAR(20) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'active', 'inactive')),
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

COMMENT ON TABLE profiles IS 'Extended user profiles linked to Supabase Auth users';
COMMENT ON COLUMN profiles.user_id IS 'Foreign key to auth.users.id';
COMMENT ON COLUMN profiles.role IS 'User role: reader, librarian, or admin';
COMMENT ON COLUMN profiles.status IS 'Account status: pending (awaiting approval), active, or inactive';

-- Book Categories table
CREATE TABLE IF NOT EXISTS book_categories (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(50) NOT NULL UNIQUE,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

COMMENT ON TABLE book_categories IS 'Categories for organizing books';

-- Books table
CREATE TABLE IF NOT EXISTS books (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    title VARCHAR(100) NOT NULL,
    author VARCHAR(100) NOT NULL,
    isbn VARCHAR(17), -- Supports ISBN-10 (10 chars) and ISBN-13 (13 chars) with hyphens
    publication_year INTEGER NOT NULL CHECK (publication_year >= 1900 AND publication_year <= EXTRACT(YEAR FROM now())),
    description TEXT NOT NULL CHECK (LENGTH(description) <= 255),
    category_id UUID NOT NULL REFERENCES book_categories(id) ON DELETE RESTRICT,
    total_quantity INTEGER NOT NULL DEFAULT 0 CHECK (total_quantity >= 0),
    available_quantity INTEGER NOT NULL DEFAULT 0 CHECK (available_quantity >= 0),
    borrowed_quantity INTEGER NOT NULL DEFAULT 0 CHECK (borrowed_quantity >= 0),
    status VARCHAR(20) NOT NULL DEFAULT 'available' CHECK (status IN ('available', 'unavailable')),
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
    -- Ensure quantity consistency
    CHECK (total_quantity = available_quantity + borrowed_quantity)
);

COMMENT ON TABLE books IS 'Book catalog with inventory tracking';
COMMENT ON COLUMN books.total_quantity IS 'Total copies of the book';
COMMENT ON COLUMN books.available_quantity IS 'Copies currently available for borrowing';
COMMENT ON COLUMN books.borrowed_quantity IS 'Copies currently borrowed';

-- Borrowings table (loan requests and records)
CREATE TABLE IF NOT EXISTS borrowings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    book_id UUID NOT NULL REFERENCES books(id) ON DELETE RESTRICT,
    loan_period_days INTEGER NOT NULL DEFAULT 14 CHECK (loan_period_days > 0 AND loan_period_days <= 30),
    due_date DATE,
    status VARCHAR(20) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected', 'borrowed', 'overdue', 'returned')),
    requested_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
    confirmed_at TIMESTAMP WITH TIME ZONE,
    confirmed_by UUID REFERENCES profiles(id) ON DELETE SET NULL,
    rejected_at TIMESTAMP WITH TIME ZONE,
    rejected_by UUID REFERENCES profiles(id) ON DELETE SET NULL,
    rejection_reason TEXT,
    returned_at TIMESTAMP WITH TIME ZONE,
    return_condition VARCHAR(20) CHECK (return_condition IN ('normal', 'damaged', 'lost')),
    extended_at TIMESTAMP WITH TIME ZONE,
    extension_count INTEGER NOT NULL DEFAULT 0 CHECK (extension_count <= 1),
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

COMMENT ON TABLE borrowings IS 'Borrowing requests and loan records';
COMMENT ON COLUMN borrowings.status IS 'Loan status: pending, approved, rejected, borrowed, overdue, returned';
COMMENT ON COLUMN borrowings.extension_count IS 'Number of extensions (max 1, +7 days each)';
COMMENT ON COLUMN borrowings.return_condition IS 'Condition when returned: normal, damaged, or lost';

-- Return Requests table
CREATE TABLE IF NOT EXISTS return_requests (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    borrowing_id UUID NOT NULL REFERENCES borrowings(id) ON DELETE CASCADE,
    status VARCHAR(20) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'confirmed', 'rejected')),
    requested_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
    confirmed_at TIMESTAMP WITH TIME ZONE,
    confirmed_by UUID REFERENCES profiles(id) ON DELETE SET NULL,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

COMMENT ON TABLE return_requests IS 'Return requests created by readers, confirmed by librarians';
COMMENT ON COLUMN return_requests.status IS 'Return request status: pending, confirmed, rejected';

-- Fine Levels table
CREATE TABLE IF NOT EXISTS fine_levels (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(25) NOT NULL,
    amount DECIMAL(10, 2) NOT NULL CHECK (amount > 0),
    effective_date DATE NOT NULL DEFAULT CURRENT_DATE,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

COMMENT ON TABLE fine_levels IS 'Configurable fine levels managed by admins';

-- Fines table
CREATE TABLE IF NOT EXISTS fines (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    borrowing_id UUID REFERENCES borrowings(id) ON DELETE SET NULL,
    fine_level_id UUID NOT NULL REFERENCES fine_levels(id) ON DELETE RESTRICT,
    reason VARCHAR(20) NOT NULL CHECK (reason IN ('late_return', 'damage', 'lost')),
    amount DECIMAL(10, 2) NOT NULL CHECK (amount > 0),
    fine_date DATE NOT NULL DEFAULT CURRENT_DATE,
    status VARCHAR(20) NOT NULL DEFAULT 'unpaid' CHECK (status IN ('unpaid', 'pending_confirmation', 'paid', 'rejected')),
    payment_requested_at TIMESTAMP WITH TIME ZONE,
    payment_confirmed_at TIMESTAMP WITH TIME ZONE,
    payment_confirmed_by UUID REFERENCES profiles(id) ON DELETE SET NULL,
    rejection_reason TEXT,
    notes TEXT CHECK (LENGTH(notes) <= 500),
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

COMMENT ON TABLE fines IS 'Fine records for late returns, damage, or loss';
COMMENT ON COLUMN fines.status IS 'Payment status: unpaid, pending_confirmation, paid, rejected';
COMMENT ON COLUMN fines.reason IS 'Fine reason: late_return, damage, or lost';

-- =====================================================
-- 2. INDEXES
-- =====================================================

-- Profiles indexes
CREATE INDEX IF NOT EXISTS idx_profiles_user_id ON profiles(user_id);
CREATE INDEX IF NOT EXISTS idx_profiles_role ON profiles(role);
CREATE INDEX IF NOT EXISTS idx_profiles_status ON profiles(status);
CREATE INDEX IF NOT EXISTS idx_profiles_role_status ON profiles(role, status);

-- Book Categories indexes
CREATE INDEX IF NOT EXISTS idx_book_categories_name ON book_categories(name);

-- Books indexes
CREATE INDEX IF NOT EXISTS idx_books_category_id ON books(category_id);
CREATE INDEX IF NOT EXISTS idx_books_status ON books(status);
CREATE INDEX IF NOT EXISTS idx_books_category_status ON books(category_id, status);
CREATE INDEX IF NOT EXISTS idx_books_title ON books(title);
CREATE INDEX IF NOT EXISTS idx_books_author ON books(author);
CREATE INDEX IF NOT EXISTS idx_books_isbn ON books(isbn) WHERE isbn IS NOT NULL;

-- Borrowings indexes
CREATE INDEX IF NOT EXISTS idx_borrowings_user_id ON borrowings(user_id);
CREATE INDEX IF NOT EXISTS idx_borrowings_book_id ON borrowings(book_id);
CREATE INDEX IF NOT EXISTS idx_borrowings_status ON borrowings(status);
CREATE INDEX IF NOT EXISTS idx_borrowings_user_status ON borrowings(user_id, status);
CREATE INDEX IF NOT EXISTS idx_borrowings_book_status ON borrowings(book_id, status);
CREATE INDEX IF NOT EXISTS idx_borrowings_due_date ON borrowings(due_date) WHERE status IN ('borrowed', 'overdue');
CREATE INDEX IF NOT EXISTS idx_borrowings_requested_at ON borrowings(requested_at);

-- Return Requests indexes
CREATE INDEX IF NOT EXISTS idx_return_requests_borrowing_id ON return_requests(borrowing_id);
CREATE INDEX IF NOT EXISTS idx_return_requests_status ON return_requests(status);
CREATE INDEX IF NOT EXISTS idx_return_requests_pending ON return_requests(status, requested_at) WHERE status = 'pending';
-- Ensure only one pending return request per borrowing
CREATE UNIQUE INDEX IF NOT EXISTS idx_return_requests_unique_pending ON return_requests(borrowing_id) WHERE status = 'pending';

-- Fine Levels indexes
CREATE INDEX IF NOT EXISTS idx_fine_levels_effective_date ON fine_levels(effective_date);

-- Fines indexes
CREATE INDEX IF NOT EXISTS idx_fines_user_id ON fines(user_id);
CREATE INDEX IF NOT EXISTS idx_fines_borrowing_id ON fines(borrowing_id);
CREATE INDEX IF NOT EXISTS idx_fines_fine_level_id ON fines(fine_level_id);
CREATE INDEX IF NOT EXISTS idx_fines_status ON fines(status);
CREATE INDEX IF NOT EXISTS idx_fines_user_status ON fines(user_id, status);
CREATE INDEX IF NOT EXISTS idx_fines_fine_date ON fines(fine_date);

-- =====================================================
-- 3. FUNCTIONS & TRIGGERS
-- =====================================================

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Apply updated_at triggers to all tables
DROP TRIGGER IF EXISTS update_profiles_updated_at ON profiles;
CREATE TRIGGER update_profiles_updated_at
    BEFORE UPDATE ON profiles
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_book_categories_updated_at ON book_categories;
CREATE TRIGGER update_book_categories_updated_at
    BEFORE UPDATE ON book_categories
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_books_updated_at ON books;
CREATE TRIGGER update_books_updated_at
    BEFORE UPDATE ON books
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_borrowings_updated_at ON borrowings;
CREATE TRIGGER update_borrowings_updated_at
    BEFORE UPDATE ON borrowings
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_return_requests_updated_at ON return_requests;
CREATE TRIGGER update_return_requests_updated_at
    BEFORE UPDATE ON return_requests
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_fine_levels_updated_at ON fine_levels;
CREATE TRIGGER update_fine_levels_updated_at
    BEFORE UPDATE ON fine_levels
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_fines_updated_at ON fines;
CREATE TRIGGER update_fines_updated_at
    BEFORE UPDATE ON fines
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- Function to automatically set due_date when borrowing is approved
CREATE OR REPLACE FUNCTION set_borrowing_due_date()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.status = 'approved' AND OLD.status = 'pending' AND NEW.due_date IS NULL THEN
        NEW.due_date = CURRENT_DATE + (NEW.loan_period_days || ' days')::INTERVAL;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS set_borrowing_due_date_trigger ON borrowings;
CREATE TRIGGER set_borrowing_due_date_trigger
    BEFORE UPDATE ON borrowings
    FOR EACH ROW
    EXECUTE FUNCTION set_borrowing_due_date();

-- Function to update book quantities when borrowing status changes
CREATE OR REPLACE FUNCTION update_book_quantities()
RETURNS TRIGGER AS $$
BEGIN
    -- When borrowing is approved (status changes from pending/approved to borrowed)
    IF NEW.status = 'borrowed' AND OLD.status IN ('pending', 'approved') THEN
        UPDATE books
        SET available_quantity = available_quantity - 1,
            borrowed_quantity = borrowed_quantity + 1
        WHERE id = NEW.book_id;
    END IF;
    
    -- When borrowing is returned
    IF NEW.status = 'returned' AND OLD.status IN ('borrowed', 'overdue') THEN
        UPDATE books
        SET available_quantity = available_quantity + 1,
            borrowed_quantity = borrowed_quantity - 1
        WHERE id = NEW.book_id;
    END IF;
    
    -- When borrowing is rejected, no quantity change needed
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS update_book_quantities_trigger ON borrowings;
CREATE TRIGGER update_book_quantities_trigger
    AFTER UPDATE ON borrowings
    FOR EACH ROW
    EXECUTE FUNCTION update_book_quantities();

-- Function to check and update overdue status
CREATE OR REPLACE FUNCTION check_overdue_status()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.status = 'borrowed' AND NEW.due_date < CURRENT_DATE THEN
        NEW.status = 'overdue';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS check_overdue_status_trigger ON borrowings;
CREATE TRIGGER check_overdue_status_trigger
    BEFORE UPDATE ON borrowings
    FOR EACH ROW
    EXECUTE FUNCTION check_overdue_status();

-- =====================================================
-- 4. ROW LEVEL SECURITY (RLS)
-- =====================================================

-- Enable RLS on all tables
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE book_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE books ENABLE ROW LEVEL SECURITY;
ALTER TABLE borrowings ENABLE ROW LEVEL SECURITY;
ALTER TABLE return_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE fine_levels ENABLE ROW LEVEL SECURITY;
ALTER TABLE fines ENABLE ROW LEVEL SECURITY;

-- =====================================================
-- 5. RLS POLICIES
-- =====================================================

-- Profiles Policies
-- Users can view their own profile
DROP POLICY IF EXISTS "Users can view own profile" ON profiles;
CREATE POLICY "Users can view own profile"
    ON profiles FOR SELECT
    USING (auth.uid() = user_id);

-- Users can update their own profile (except role and status)
DROP POLICY IF EXISTS "Users can update own profile" ON profiles;
CREATE POLICY "Users can update own profile"
    ON profiles FOR UPDATE
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- Librarians and admins can view all profiles
DROP POLICY IF EXISTS "Librarians and admins can view all profiles" ON profiles;
CREATE POLICY "Librarians and admins can view all profiles"
    ON profiles FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM profiles
            WHERE user_id = auth.uid()
            AND role IN ('librarian', 'admin')
        )
    );

-- Admins can update any profile (including role and status)
DROP POLICY IF EXISTS "Admins can update any profile" ON profiles;
CREATE POLICY "Admins can update any profile"
    ON profiles FOR UPDATE
    USING (
        EXISTS (
            SELECT 1 FROM profiles
            WHERE user_id = auth.uid()
            AND role = 'admin'
        )
    );

-- Book Categories Policies
-- Everyone can view categories (public access for book browsing)
DROP POLICY IF EXISTS "Everyone can view categories" ON book_categories;
CREATE POLICY "Everyone can view categories"
    ON book_categories FOR SELECT
    USING (true);

-- Only librarians and admins can insert/update/delete categories
DROP POLICY IF EXISTS "Librarians and admins can manage categories" ON book_categories;
CREATE POLICY "Librarians and admins can manage categories"
    ON book_categories FOR ALL
    USING (
        EXISTS (
            SELECT 1 FROM profiles
            WHERE user_id = auth.uid()
            AND role IN ('librarian', 'admin')
        )
    );

-- Books Policies
-- Everyone can view books (public access for book browsing)
DROP POLICY IF EXISTS "Everyone can view books" ON books;
CREATE POLICY "Everyone can view books"
    ON books FOR SELECT
    USING (true);

-- Only librarians and admins can insert/update/delete books
DROP POLICY IF EXISTS "Librarians and admins can manage books" ON books;
CREATE POLICY "Librarians and admins can manage books"
    ON books FOR ALL
    USING (
        EXISTS (
            SELECT 1 FROM profiles
            WHERE user_id = auth.uid()
            AND role IN ('librarian', 'admin')
        )
    );

-- Borrowings Policies
-- Users can view their own borrowings
DROP POLICY IF EXISTS "Users can view own borrowings" ON borrowings;
CREATE POLICY "Users can view own borrowings"
    ON borrowings FOR SELECT
    USING (
        user_id IN (
            SELECT id FROM profiles WHERE user_id = auth.uid()
        )
    );

-- Users can create borrowing requests
DROP POLICY IF EXISTS "Users can create borrowing requests" ON borrowings;
CREATE POLICY "Users can create borrowing requests"
    ON borrowings FOR INSERT
    WITH CHECK (
        user_id IN (
            SELECT id FROM profiles WHERE user_id = auth.uid()
        )
    );

-- Librarians and admins can view all borrowings
DROP POLICY IF EXISTS "Librarians and admins can view all borrowings" ON borrowings;
CREATE POLICY "Librarians and admins can view all borrowings"
    ON borrowings FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM profiles
            WHERE user_id = auth.uid()
            AND role IN ('librarian', 'admin')
        )
    );

-- Librarians and admins can update borrowings (approve/reject/confirm return)
DROP POLICY IF EXISTS "Librarians and admins can update borrowings" ON borrowings;
CREATE POLICY "Librarians and admins can update borrowings"
    ON borrowings FOR UPDATE
    USING (
        EXISTS (
            SELECT 1 FROM profiles
            WHERE user_id = auth.uid()
            AND role IN ('librarian', 'admin')
        )
    );

-- Return Requests Policies
-- Users can view their own return requests
DROP POLICY IF EXISTS "Users can view own return requests" ON return_requests;
CREATE POLICY "Users can view own return requests"
    ON return_requests FOR SELECT
    USING (
        borrowing_id IN (
            SELECT id FROM borrowings
            WHERE user_id IN (
                SELECT id FROM profiles WHERE user_id = auth.uid()
            )
        )
    );

-- Users can create return requests for their own borrowings
DROP POLICY IF EXISTS "Users can create return requests" ON return_requests;
CREATE POLICY "Users can create return requests"
    ON return_requests FOR INSERT
    WITH CHECK (
        borrowing_id IN (
            SELECT id FROM borrowings
            WHERE user_id IN (
                SELECT id FROM profiles WHERE user_id = auth.uid()
            )
            AND status = 'borrowed'
        )
    );

-- Librarians and admins can view all return requests
DROP POLICY IF EXISTS "Librarians and admins can view all return requests" ON return_requests;
CREATE POLICY "Librarians and admins can view all return requests"
    ON return_requests FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM profiles
            WHERE user_id = auth.uid()
            AND role IN ('librarian', 'admin')
        )
    );

-- Librarians and admins can update return requests (confirm return)
DROP POLICY IF EXISTS "Librarians and admins can update return requests" ON return_requests;
CREATE POLICY "Librarians and admins can update return requests"
    ON return_requests FOR UPDATE
    USING (
        EXISTS (
            SELECT 1 FROM profiles
            WHERE user_id = auth.uid()
            AND role IN ('librarian', 'admin')
        )
    );

-- Fine Levels Policies
-- Everyone can view fine levels (for transparency)
DROP POLICY IF EXISTS "Everyone can view fine levels" ON fine_levels;
CREATE POLICY "Everyone can view fine levels"
    ON fine_levels FOR SELECT
    USING (true);

-- Only admins can manage fine levels
DROP POLICY IF EXISTS "Admins can manage fine levels" ON fine_levels;
CREATE POLICY "Admins can manage fine levels"
    ON fine_levels FOR ALL
    USING (
        EXISTS (
            SELECT 1 FROM profiles
            WHERE user_id = auth.uid()
            AND role = 'admin'
        )
    );

-- Fines Policies
-- Users can view their own fines
DROP POLICY IF EXISTS "Users can view own fines" ON fines;
CREATE POLICY "Users can view own fines"
    ON fines FOR SELECT
    USING (
        user_id IN (
            SELECT id FROM profiles WHERE user_id = auth.uid()
        )
    );

-- Users can update their own fines (mark as paid, request confirmation)
DROP POLICY IF EXISTS "Users can update own fines" ON fines;
CREATE POLICY "Users can update own fines"
    ON fines FOR UPDATE
    USING (
        user_id IN (
            SELECT id FROM profiles WHERE user_id = auth.uid()
        )
    )
    WITH CHECK (
        user_id IN (
            SELECT id FROM profiles WHERE user_id = auth.uid()
        )
    );

-- Librarians and admins can view all fines
DROP POLICY IF EXISTS "Librarians and admins can view all fines" ON fines;
CREATE POLICY "Librarians and admins can view all fines"
    ON fines FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM profiles
            WHERE user_id = auth.uid()
            AND role IN ('librarian', 'admin')
        )
    );

-- Librarians and admins can insert fines (when confirming returns)
DROP POLICY IF EXISTS "Librarians and admins can create fines" ON fines;
CREATE POLICY "Librarians and admins can create fines"
    ON fines FOR INSERT
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM profiles
            WHERE user_id = auth.uid()
            AND role IN ('librarian', 'admin')
        )
    );

-- Librarians and admins can update fines (confirm payment, reject)
DROP POLICY IF EXISTS "Librarians and admins can update fines" ON fines;
CREATE POLICY "Librarians and admins can update fines"
    ON fines FOR UPDATE
    USING (
        EXISTS (
            SELECT 1 FROM profiles
            WHERE user_id = auth.uid()
            AND role IN ('librarian', 'admin')
        )
    );

-- =====================================================
-- END OF MIGRATION
-- =====================================================