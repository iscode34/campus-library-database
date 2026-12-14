-- ============================================================================
-- Campus Library Management System
-- File: 04_reports.sql  (DML - SELECT reports)
-- Author: Mohammad Istahad Alam Chowdhury
-- NIM: 20250040225
--
-- Read-only reports that demonstrate joins, grouping, aggregate functions,
-- subqueries, and the views defined in 01_ddl.sql.
-- ============================================================================

-- Report: 1. Book catalog with authors and availability
SELECT
    book_id,
    title,
    authors,
    category,
    available_copies,
    total_copies
FROM v_book_catalog
ORDER BY book_id;

-- Report: 2. Active loans, with overdue days and estimated fine
SELECT
    loan_id,
    book_title,
    member_name,
    due_on,
    days_overdue,
    estimated_fine
FROM v_active_loans
ORDER BY days_overdue DESC, due_on, loan_id;

-- Report: 3. Member loan summary
SELECT
    member_id,
    full_name,
    status,
    total_loans,
    active_loans,
    total_fines_recorded
FROM v_member_loan_summary
ORDER BY member_id;

-- Report: 4. Loans by category
SELECT
    c.name AS category,
    COUNT(DISTINCT b.book_id) AS titles,
    COUNT(l.loan_id) AS total_loans,
    SUM(CASE
            WHEN l.loan_id IS NOT NULL AND l.returned_on IS NULL THEN 1
            ELSE 0
        END) AS active_loans
FROM categories AS c
JOIN books AS b ON b.category_id = c.category_id
LEFT JOIN loans AS l ON l.book_id = b.book_id
GROUP BY c.category_id, c.name
ORDER BY total_loans DESC, c.name;

-- Report: 5. Five most borrowed titles
SELECT
    b.title,
    COUNT(l.loan_id) AS times_borrowed,
    SUM(CASE WHEN l.returned_on IS NULL THEN 1 ELSE 0 END) AS currently_out
FROM books AS b
LEFT JOIN loans AS l ON l.book_id = b.book_id
GROUP BY b.book_id, b.title
ORDER BY times_borrowed DESC, b.title
LIMIT 5;

-- Report: 6. Members with no book currently on loan
SELECT
    m.member_id,
    m.full_name,
    m.status
FROM members AS m
WHERE NOT EXISTS (
    SELECT 1
    FROM loans AS l
    WHERE l.member_id = m.member_id
      AND l.returned_on IS NULL
)
ORDER BY m.member_id;

-- Report: 7. Loan counts and recorded fines by state
SELECT
    CASE WHEN returned_on IS NULL THEN 'on loan' ELSE 'returned' END AS loan_state,
    COUNT(*) AS loan_count,
    ROUND(SUM(fine_amount), 2) AS recorded_fines
FROM loans
GROUP BY CASE WHEN returned_on IS NULL THEN 'on loan' ELSE 'returned' END
ORDER BY loan_state;
