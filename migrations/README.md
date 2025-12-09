# Database Migrations

## Schema Files

- `schema.sql` - Main database schema with all tables, indexes, triggers, and RLS policies
- `fix_book_quantities_trigger.sql` - Fix for book quantities constraint issue

## Running Migrations

### Option 1: Using psql (PostgreSQL client)

```bash
# Connect to your database and run the schema
psql "your-database-connection-string" -f migrations/schema.sql

# Run the fix for book quantities trigger
psql "your-database-connection-string" -f migrations/fix_book_quantities_trigger.sql
```

### Option 2: Using Supabase Dashboard

1. Go to your Supabase project dashboard
2. Navigate to SQL Editor
3. Copy and paste the contents of `schema.sql`
4. Run the SQL script
5. Copy and paste the contents of `fix_book_quantities_trigger.sql`
6. Run the fix script

### Option 3: Using Prisma (if using Prisma migrations)

```bash
cd backend
npx prisma migrate dev --name init
```

## Important Notes

### Book Quantities Constraint Fix

The `books` table has a CHECK constraint: `total_quantity = available_quantity + borrowed_quantity`

When inserting a new book with `total_quantity > 0`, the trigger `set_initial_book_quantities_trigger` automatically sets `available_quantity = total_quantity` to satisfy this constraint.

**This trigger is essential** - without it, inserting books with initial quantities will fail.

## Migration Order

1. Run `schema.sql` first to create all tables and basic structure
2. Run `fix_book_quantities_trigger.sql` to add the trigger for book quantities

