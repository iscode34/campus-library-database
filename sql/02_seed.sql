-- ============================================================================
-- Campus Library Management System
-- File: 02_seed.sql  (DML - INSERT seed data)
-- Author: Mohammad Istahad Alam Chowdhury
-- NIM: 20250040225
--
-- Loads a realistic starting data set: 6 categories, 11 authors, 10 books,
-- 11 author credits, 6 members, and 14 loan records (7 returned, 7 active).
-- All dates are relative to the day the script is executed so the reports
-- always contain current and overdue loans.
-- ============================================================================

PRAGMA foreign_keys = ON;

BEGIN TRANSACTION;

INSERT INTO categories (category_id, name, shelf_area) VALUES
    (1, 'Software Engineering', 'A1'),
    (2, 'Databases', 'A2'),
    (3, 'Fiction', 'B1'),
    (4, 'History', 'B2'),
    (5, 'Personal Development', 'C1'),
    (6, 'Science', 'C2');

INSERT INTO authors (author_id, full_name, nationality, birth_year) VALUES
    (1, 'Robert C. Martin', 'USA', 1952),
    (2, 'Andrew Hunt', 'USA', 1964),
    (3, 'David Thomas', 'USA', 1956),
    (4, 'Abraham Silberschatz', 'Israel', 1947),
    (5, 'Martin Kleppmann', 'Germany', 1984),
    (6, 'Paulo Coelho', 'Brazil', 1947),
    (7, 'Yuval Noah Harari', 'Israel', 1976),
    (8, 'James Clear', 'USA', 1986),
    (9, 'F. Scott Fitzgerald', 'USA', 1896),
    (10, 'Stephen Hawking', 'UK', 1942),
    (11, 'Anthony Molinaro', 'USA', 1972);

INSERT INTO books
    (book_id, title, isbn, category_id, published_year,
     total_copies, available_copies, shelf_code)
VALUES
    (1, 'Clean Code', '9780132350884', 1, 2008, 3, 3, 'A1-01'),
    (2, 'The Pragmatic Programmer', '9780135957059', 1, 2019, 2, 2, 'A1-02'),
    (3, 'Database System Concepts', '9780078022159', 2, 2019, 2, 2, 'A2-01'),
    (4, 'Designing Data-Intensive Applications', '9781449373320', 2, 2017, 2, 2, 'A2-02'),
    (5, 'The Alchemist', '9780062315007', 3, 1988, 2, 2, 'B1-01'),
    (6, 'Sapiens: A Brief History of Humankind', '9780062316097', 4, 2011, 2, 2, 'B2-01'),
    (7, 'Atomic Habits', '9780735211292', 5, 2018, 3, 3, 'C1-01'),
    (8, 'The Great Gatsby', '9780743273565', 3, 1925, 1, 1, 'B1-02'),
    (9, 'A Brief History of Time', '9780553380163', 6, 1988, 2, 2, 'C2-01'),
    (10, 'SQL Cookbook', '9781492075492', 2, 2020, 2, 2, 'A2-03');

INSERT INTO book_authors (book_id, author_id, role) VALUES
    (1, 1, 'author'),
    (2, 2, 'author'),
    (2, 3, 'co-author'),
    (3, 4, 'author'),
    (4, 5, 'author'),
    (5, 6, 'author'),
    (6, 7, 'author'),
    (7, 8, 'author'),
    (8, 9, 'author'),
    (9, 10, 'author'),
    (10, 11, 'author');

INSERT INTO members
    (member_id, full_name, email, phone, membership_date, status)
VALUES
    (1, 'Alice Johnson', 'alice.johnson@example.edu', '+1-555-0101',
     date('now', '-400 days'), 'active'),
    (2, 'Brian Lee', 'brian.lee@example.edu', '+1-555-0102',
     date('now', '-300 days'), 'active'),
    (3, 'Chloe Patel', 'chloe.patel@example.edu', '+1-555-0103',
     date('now', '-250 days'), 'active'),
    (4, 'David Kim', 'david.kim@example.edu', '+1-555-0104',
     date('now', '-500 days'), 'suspended'),
    (5, 'Emma Garcia', 'emma.garcia@example.edu', '+1-555-0105',
     date('now', '-180 days'), 'active'),
    (6, 'Farah Ahmed', 'farah.ahmed@example.edu', '+1-555-0106',
     date('now', '-600 days'), 'expired');

-- Returned loans. Their returned_on value means the copy is already back,
-- so the availability triggers do not fire for these rows.
INSERT INTO loans
    (loan_id, book_id, member_id, borrowed_on, due_on, returned_on, fine_amount)
VALUES
    (1, 5, 1, date('now', '-45 days'), date('now', '-31 days'),
     date('now', '-35 days'), 0.00),
    (2, 6, 2, date('now', '-40 days'), date('now', '-26 days'),
     date('now', '-27 days'), 0.00),
    (3, 8, 3, date('now', '-30 days'), date('now', '-16 days'),
     date('now', '-6 days'), 5.00),
    (4, 9, 1, date('now', '-25 days'), date('now', '-11 days'),
     date('now', '-14 days'), 0.00),
    (5, 10, 5, date('now', '-20 days'), date('now', '-6 days'),
     date('now', '-2 days'), 2.00),
    (6, 7, 6, date('now', '-18 days'), date('now', '-4 days'),
     date('now', '-8 days'), 0.00),
    (7, 4, 4, date('now', '-15 days'), date('now', '-1 days'),
     date('now', '-5 days'), 0.00);

-- Active loans. Inserting these rows makes the trigger reduce the matching
-- book's available_copies count.
INSERT INTO loans
    (loan_id, book_id, member_id, borrowed_on, due_on)
VALUES
    (8, 1, 2, date('now', '-12 days'), date('now', '+2 days')),
    (9, 3, 3, date('now', '-9 days'), date('now', '+5 days')),
    (10, 2, 5, date('now', '-6 days'), date('now', '+8 days')),
    (11, 7, 1, date('now', '-4 days'), date('now', '+10 days')),
    (12, 1, 3, date('now', '-2 days'), date('now', '+12 days')),
    (13, 5, 2, date('now', '-22 days'), date('now', '-8 days')),
    (14, 6, 5, date('now', '-17 days'), date('now', '-3 days'));

COMMIT;
