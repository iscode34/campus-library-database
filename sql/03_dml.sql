-- ============================================================================
-- Campus Library Management System
-- File: 03_dml.sql  (DML - INSERT, UPDATE, DELETE)
-- Author: Mohammad Istahad Alam Chowdhury
-- NIM: 20250040225
--
-- Applies a normal day of library activity. Each statement is wrapped in one
-- transaction so either all changes succeed or none of them do.
-- Run run.py to apply this file to a freshly built database.
-- ============================================================================

PRAGMA foreign_keys = ON;

BEGIN TRANSACTION;

-- 1. INSERT: register a new member.
INSERT INTO members
    (member_id, full_name, email, phone, membership_date, status)
VALUES
    (7, 'Grace Chen', 'grace.chen@example.edu', '+1-555-0107',
     date('now'), 'active');

-- 2. UPDATE: correct Brian Lee's phone number.
UPDATE members
   SET phone = '+1-555-0199'
 WHERE member_id = 2;

-- 3. INSERT: Grace borrows a copy of "Designing Data-Intensive Applications".
--    The insert trigger checks her membership and reduces available_copies.
INSERT INTO loans
    (loan_id, book_id, member_id, borrowed_on, due_on)
VALUES
    (15, 4, 7, date('now'), date('now', '+14 days'));

-- 4. UPDATE: loan 13 is returned today. It was due 8 days ago, so the fine
--    is 8 days x 0.50 = 4.00. The update trigger restores one copy.
UPDATE loans
   SET returned_on = date('now'),
       fine_amount = ROUND(
           MAX(
               0,
               CAST(julianday(date('now')) - julianday(due_on) AS INTEGER)
           ) * 0.50,
           2
       )
 WHERE loan_id = 13
   AND returned_on IS NULL;

-- 5. DELETE: remove a closed historical loan that was recorded twice.
--    Already-returned loans do not affect available_copies.
DELETE FROM loans
 WHERE loan_id = 1
   AND returned_on IS NOT NULL;

COMMIT;
