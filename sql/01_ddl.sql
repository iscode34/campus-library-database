-- ============================================================================
-- Campus Library Management System
-- File: 01_ddl.sql  (Data Definition Language)
-- DBMS: SQLite 3
-- Author: Mohammad Istahad Alam Chowdhury
-- NIM: 20250040225
--
-- This script rebuilds the database from scratch:
--   6 tables, 6 indexes, 6 triggers, and 3 reporting views.
-- Run it through run.py or with: sqlite3 library.db < sql/01_ddl.sql
-- ============================================================================

PRAGMA foreign_keys = OFF;

-- Drop objects that depend on the tables first, then the tables themselves.
DROP TRIGGER IF EXISTS trg_loans_block_reopen;
DROP TRIGGER IF EXISTS trg_loans_keep_identity;
DROP TRIGGER IF EXISTS trg_loans_restore_copy_on_return;
DROP TRIGGER IF EXISTS trg_loans_restore_copy_on_delete;
DROP TRIGGER IF EXISTS trg_loans_take_copy_on_insert;
DROP TRIGGER IF EXISTS trg_loans_validate_insert;
DROP VIEW IF EXISTS v_member_loan_summary;
DROP VIEW IF EXISTS v_active_loans;
DROP VIEW IF EXISTS v_book_catalog;
DROP TABLE IF EXISTS loans;
DROP TABLE IF EXISTS book_authors;
DROP TABLE IF EXISTS books;
DROP TABLE IF EXISTS authors;
DROP TABLE IF EXISTS members;
DROP TABLE IF EXISTS categories;

PRAGMA foreign_keys = ON;

-- ----------------------------------------------------------------------------
-- 1. categories: one row per subject area
-- ----------------------------------------------------------------------------
CREATE TABLE categories (
    category_id  INTEGER PRIMARY KEY,
    name         TEXT NOT NULL UNIQUE,
    shelf_area   TEXT NOT NULL
);

-- ----------------------------------------------------------------------------
-- 2. authors: people who write, co-write, edit, or translate books
-- ----------------------------------------------------------------------------
CREATE TABLE authors (
    author_id    INTEGER PRIMARY KEY,
    full_name    TEXT NOT NULL,
    nationality  TEXT,
    birth_year   INTEGER CHECK (birth_year BETWEEN 1000 AND 2100)
);

-- ----------------------------------------------------------------------------
-- 3. members: library card holders
-- ----------------------------------------------------------------------------
CREATE TABLE members (
    member_id        INTEGER PRIMARY KEY,
    full_name        TEXT NOT NULL,
    email            TEXT NOT NULL COLLATE NOCASE UNIQUE,
    phone            TEXT,
    membership_date  TEXT NOT NULL DEFAULT (date('now')),
    status           TEXT NOT NULL DEFAULT 'active'
                     CHECK (status IN ('active', 'suspended', 'expired'))
);

-- ----------------------------------------------------------------------------
-- 4. books: titles held by the library
--    available_copies is kept in sync with open loans by the triggers below.
-- ----------------------------------------------------------------------------
CREATE TABLE books (
    book_id           INTEGER PRIMARY KEY,
    title             TEXT NOT NULL,
    isbn              TEXT NOT NULL UNIQUE,
    category_id       INTEGER NOT NULL,
    published_year    INTEGER CHECK (published_year BETWEEN 1000 AND 2100),
    total_copies      INTEGER NOT NULL CHECK (total_copies > 0),
    available_copies  INTEGER NOT NULL
                      CHECK (available_copies BETWEEN 0 AND total_copies),
    shelf_code        TEXT NOT NULL,
    FOREIGN KEY (category_id) REFERENCES categories (category_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
);

-- ----------------------------------------------------------------------------
-- 5. book_authors: resolves the many-to-many relationship between books
--    and authors, with the role played on that book.
-- ----------------------------------------------------------------------------
CREATE TABLE book_authors (
    book_id    INTEGER NOT NULL,
    author_id  INTEGER NOT NULL,
    role       TEXT NOT NULL DEFAULT 'author'
               CHECK (role IN ('author', 'co-author', 'translator', 'editor')),
    PRIMARY KEY (book_id, author_id, role),
    FOREIGN KEY (book_id) REFERENCES books (book_id)
        ON UPDATE CASCADE
        ON DELETE CASCADE,
    FOREIGN KEY (author_id) REFERENCES authors (author_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
);

-- ----------------------------------------------------------------------------
-- 6. loans: one row per borrowing transaction
--    A NULL returned_on means the copy is still out.
-- ----------------------------------------------------------------------------
CREATE TABLE loans (
    loan_id      INTEGER PRIMARY KEY,
    book_id      INTEGER NOT NULL,
    member_id    INTEGER NOT NULL,
    borrowed_on  TEXT NOT NULL DEFAULT (date('now')),
    due_on       TEXT NOT NULL DEFAULT (date('now', '+14 days')),
    returned_on  TEXT,
    fine_amount  NUMERIC NOT NULL DEFAULT 0 CHECK (fine_amount >= 0),
    CHECK (due_on >= borrowed_on),
    CHECK (returned_on IS NULL OR returned_on >= borrowed_on),
    CHECK (returned_on IS NOT NULL OR fine_amount = 0),
    FOREIGN KEY (book_id) REFERENCES books (book_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    FOREIGN KEY (member_id) REFERENCES members (member_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
);

-- ----------------------------------------------------------------------------
-- Indexes for the searches and joins used by the reports.
-- ----------------------------------------------------------------------------
CREATE INDEX idx_books_category ON books (category_id);
CREATE INDEX idx_book_authors_author ON book_authors (author_id);
CREATE INDEX idx_loans_book ON loans (book_id);
CREATE INDEX idx_loans_member ON loans (member_id);
CREATE INDEX idx_loans_open_due ON loans (due_on) WHERE returned_on IS NULL;
-- The same member may not hold two active loans of the same title.
CREATE UNIQUE INDEX uq_open_loan_per_member_book
    ON loans (member_id, book_id) WHERE returned_on IS NULL;

-- ----------------------------------------------------------------------------
-- Triggers: enforce circulation rules and keep copy counts consistent.
-- ----------------------------------------------------------------------------
CREATE TRIGGER trg_loans_validate_insert
BEFORE INSERT ON loans
FOR EACH ROW
WHEN NEW.returned_on IS NULL
BEGIN
    SELECT CASE
        WHEN (SELECT status FROM members WHERE member_id = NEW.member_id)
             IS NOT 'active'
        THEN RAISE(ABORT, 'Member must be active to borrow a book.')
    END;

    SELECT CASE
        WHEN (SELECT available_copies FROM books WHERE book_id = NEW.book_id) <= 0
        THEN RAISE(ABORT, 'No copies are available for this book.')
    END;
END;

CREATE TRIGGER trg_loans_take_copy_on_insert
AFTER INSERT ON loans
FOR EACH ROW
WHEN NEW.returned_on IS NULL
BEGIN
    UPDATE books
       SET available_copies = available_copies - 1
     WHERE book_id = NEW.book_id;
END;

CREATE TRIGGER trg_loans_restore_copy_on_return
AFTER UPDATE OF returned_on ON loans
FOR EACH ROW
WHEN OLD.returned_on IS NULL AND NEW.returned_on IS NOT NULL
BEGIN
    UPDATE books
       SET available_copies = available_copies + 1
     WHERE book_id = OLD.book_id;
END;

CREATE TRIGGER trg_loans_restore_copy_on_delete
AFTER DELETE ON loans
FOR EACH ROW
WHEN OLD.returned_on IS NULL
BEGIN
    UPDATE books
       SET available_copies = available_copies + 1
     WHERE book_id = OLD.book_id;
END;

CREATE TRIGGER trg_loans_keep_identity
BEFORE UPDATE OF book_id, member_id ON loans
FOR EACH ROW
WHEN NEW.book_id IS NOT OLD.book_id OR NEW.member_id IS NOT OLD.member_id
BEGIN
    SELECT RAISE(ABORT, 'A loan cannot be moved to another book or member.');
END;

CREATE TRIGGER trg_loans_block_reopen
BEFORE UPDATE OF returned_on ON loans
FOR EACH ROW
WHEN OLD.returned_on IS NOT NULL AND NEW.returned_on IS NULL
BEGIN
    SELECT RAISE(ABORT, 'A returned loan cannot be reopened.');
END;

-- ----------------------------------------------------------------------------
-- Views: reusable read-only summaries used by 04_reports.sql.
-- ----------------------------------------------------------------------------
CREATE VIEW v_book_catalog AS
SELECT
    b.book_id,
    b.title,
    b.isbn,
    c.name AS category,
    b.published_year,
    b.total_copies,
    b.available_copies,
    b.shelf_code,
    COALESCE(GROUP_CONCAT(a.full_name, ', '), '') AS authors
FROM books AS b
JOIN categories AS c ON c.category_id = b.category_id
LEFT JOIN book_authors AS ba ON ba.book_id = b.book_id
LEFT JOIN authors AS a ON a.author_id = ba.author_id
GROUP BY b.book_id, b.title, b.isbn, c.name, b.published_year,
         b.total_copies, b.available_copies, b.shelf_code;

CREATE VIEW v_active_loans AS
SELECT
    l.loan_id,
    b.title AS book_title,
    m.full_name AS member_name,
    m.email AS member_email,
    l.borrowed_on,
    l.due_on,
    MAX(0, CAST(julianday(date('now')) - julianday(l.due_on) AS INTEGER))
        AS days_overdue,
    ROUND(
        MAX(0, CAST(julianday(date('now')) - julianday(l.due_on) AS INTEGER))
        * 0.50,
        2
    ) AS estimated_fine
FROM loans AS l
JOIN books AS b ON b.book_id = l.book_id
JOIN members AS m ON m.member_id = l.member_id
WHERE l.returned_on IS NULL;

CREATE VIEW v_member_loan_summary AS
SELECT
    m.member_id,
    m.full_name,
    m.email,
    m.status,
    COUNT(l.loan_id) AS total_loans,
    COALESCE(SUM(CASE WHEN l.returned_on IS NULL THEN 1 ELSE 0 END), 0)
        AS active_loans,
    ROUND(COALESCE(SUM(l.fine_amount), 0), 2) AS total_fines_recorded
FROM members AS m
LEFT JOIN loans AS l ON l.member_id = m.member_id
GROUP BY m.member_id, m.full_name, m.email, m.status;
