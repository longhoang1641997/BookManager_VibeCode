# Database Schema - Library Management System

## Entity-Relationship Diagram

```mermaid
erDiagram
    auth_users ||--o| profiles : "has"
    profiles ||--o{ borrowings : "creates"
    profiles ||--o{ fines : "receives"
    book_categories ||--o{ books : "categorizes"
    books ||--o{ borrowings : "borrowed_in"
    borrowings ||--o| return_requests : "has"
    borrowings ||--o{ fines : "generates"
    fine_levels ||--o{ fines : "defines"
    profiles ||--o| profiles : "confirmed_by"

    auth_users {
        uuid id PK
        string email UK
        timestamp created_at
    }

    profiles {
        uuid id PK
        uuid user_id FK "references auth.users"
        string name
        string phone
        string address
        string role "reader|librarian|admin"
        string status "pending|active|inactive"
        timestamp created_at
        timestamp updated_at
    }

    book_categories {
        uuid id PK
        string name UK
        timestamp created_at
        timestamp updated_at
    }

    books {
        uuid id PK
        string title
        string author
        string isbn
        integer publication_year
        text description
        uuid category_id FK
        integer total_quantity
        integer available_quantity
        integer borrowed_quantity
        string status "available|unavailable"
        timestamp created_at
        timestamp updated_at
    }

    borrowings {
        uuid id PK
        uuid user_id FK "references profiles"
        uuid book_id FK
        integer loan_period_days
        date due_date
        string status "pending|approved|rejected|borrowed|overdue|returned"
        timestamp requested_at
        timestamp confirmed_at
        uuid confirmed_by FK "references profiles"
        timestamp rejected_at
        uuid rejected_by FK "references profiles"
        text rejection_reason
        timestamp returned_at
        string return_condition "normal|damaged|lost"
        timestamp extended_at
        integer extension_count
        timestamp created_at
        timestamp updated_at
    }

    return_requests {
        uuid id PK
        uuid borrowing_id FK
        string status "pending|confirmed|rejected"
        timestamp requested_at
        timestamp confirmed_at
        uuid confirmed_by FK "references profiles"
        timestamp created_at
        timestamp updated_at
    }

    fine_levels {
        uuid id PK
        string name
        decimal amount
        date effective_date
        timestamp created_at
        timestamp updated_at
    }

    fines {
        uuid id PK
        uuid user_id FK "references profiles"
        uuid borrowing_id FK
        uuid fine_level_id FK
        string reason "late_return|damage|lost"
        decimal amount
        date fine_date
        string status "unpaid|pending_confirmation|paid|rejected"
        timestamp payment_requested_at
        timestamp payment_confirmed_at
        uuid payment_confirmed_by FK "references profiles"
        text rejection_reason
        text notes
        timestamp created_at
        timestamp updated_at
    }
```

## Table Descriptions

### auth_users
Managed by Supabase Auth. Contains email/password authentication data. Referenced via foreign keys in the `profiles` table.

### profiles
Extended user profile information linked to Supabase Auth users. Stores personal information, role, and account status.

**Key Fields:**
- `user_id`: Foreign key to `auth.users.id`
- `role`: User role (reader, librarian, admin)
- `status`: Account status (pending, active, inactive)

### book_categories
Categories for organizing books in the library.

### books
Book catalog with inventory tracking. Tracks total, available, and borrowed quantities.

**Key Fields:**
- `total_quantity`: Total copies of the book
- `available_quantity`: Copies currently available
- `borrowed_quantity`: Copies currently borrowed

### borrowings
Borrowing requests and loan records. Tracks the complete lifecycle from request to return.

**Status Flow:**
- `pending` → `approved`/`rejected` → `borrowed` → `returned`
- Can become `overdue` if not returned by due date

**Key Features:**
- Extension tracking (max 1 extension, +7 days)
- Return condition tracking (normal, damaged, lost)
- Rejection reason for rejected requests

### return_requests
Return requests created by readers. Links to borrowings and tracks confirmation by librarians.

### fine_levels
Configurable fine levels managed by admins. Defines penalty amounts for different violations.

### fines
Fine records generated from late returns, damage, or loss. Tracks payment status and confirmation.

**Status Flow:**
- `unpaid` → `pending_confirmation` → `paid`/`rejected`

**Key Features:**
- Multiple fines can be created per borrowing (e.g., damage + late return)
- Payment confirmation workflow (reader marks paid, librarian confirms)

## Indexes

### Performance Indexes
- Foreign key indexes on all FK columns
- Composite indexes for common query patterns:
  - `borrowings(user_id, status)`
  - `borrowings(book_id, status)`
  - `fines(user_id, status)`
  - `books(category_id, status)`
- Unique indexes on email, category names

## Relationships

1. **One-to-Many:**
   - `profiles` → `borrowings` (one user can have many borrowings)
   - `profiles` → `fines` (one user can have many fines)
   - `book_categories` → `books` (one category has many books)
   - `books` → `borrowings` (one book can be borrowed many times)
   - `borrowings` → `fines` (one borrowing can generate multiple fines)
   - `fine_levels` → `fines` (one fine level used in many fines)

2. **One-to-One:**
   - `auth_users` → `profiles` (one auth user has one profile)
   - `borrowings` → `return_requests` (one borrowing can have one active return request)

3. **Self-Referencing:**
   - `profiles` → `profiles` (confirmed_by, rejected_by, payment_confirmed_by)

