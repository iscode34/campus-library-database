# Campus Library Management System

**Student:** Mohammad Istahad Alam Chowdhury  
**NIM:** 20250040225  
**Database engine:** SQLite 3

## Assignment

Set up a database and implement **DDL (Data Definition Language)** and
**DML (Data Manipulation Language)** in files.

SQLite was chosen because it is a complete relational database that runs from a
single file, requires no server or account setup, and is available through the
Python standard library. The project still uses real SQL: primary keys, foreign
keys, constraints, indexes, triggers, views, and transactions.

## Project structure

```text
campus-library-database/
├── README.md
├── run.py                  # Builds the database, verifies it, prints the reports
├── library.db              # Generated SQLite database
└── sql/
    ├── 01_ddl.sql          # CREATE TABLE / INDEX / TRIGGER / VIEW
    ├── 02_seed.sql         # INSERT starting data
    ├── 03_dml.sql          # INSERT / UPDATE / DELETE operations
    └── 04_reports.sql      # SELECT reports and aggregate queries
```

## Quick start

Requires **Python 3.10 or newer**; no packages need to be installed.

```powershell
cd campus-library-database
python run.py
```

`run.py` deletes the old `library.db`, rebuilds it from scratch, applies the DML,
runs integrity checks, and prints all reports. The database is then ready at
`library.db`.

<details>
<summary>Run the scripts manually with the SQLite CLI</summary>

```powershell
sqlite3 library.db ".read sql/01_ddl.sql"
sqlite3 library.db ".read sql/02_seed.sql"
sqlite3 library.db ".read sql/03_dml.sql"
sqlite3 -header -column library.db ".read sql/04_reports.sql"
```

</details>

## Database design

```mermaid
erDiagram
    CATEGORIES ||--o{ BOOKS : classifies
    BOOKS ||--o{ BOOK_AUTHORS : has
    AUTHORS ||--o{ BOOK_AUTHORS : "writes / co-writes"
    MEMBERS ||--o{ LOANS : borrows
    BOOKS ||--o{ LOANS : "is lent as"

    CATEGORIES {
        INTEGER category_id PK
        TEXT name UK
        TEXT shelf_area
    }
    AUTHORS {
        INTEGER author_id PK
        TEXT full_name
        TEXT nationality
        INTEGER birth_year
    }
    BOOKS {
        INTEGER book_id PK
        TEXT title
        TEXT isbn UK
        INTEGER category_id FK
        INTEGER total_copies
        INTEGER available_copies
    }
    BOOK_AUTHORS {
        INTEGER book_id PK,FK
        INTEGER author_id PK,FK
        TEXT role PK
    }
    MEMBERS {
        INTEGER member_id PK
        TEXT full_name
        TEXT email UK
        TEXT status
    }
    LOANS {
        INTEGER loan_id PK
        INTEGER book_id FK
        INTEGER member_id FK
        TEXT borrowed_on
        TEXT due_on
        TEXT returned_on
        NUMERIC fine_amount
    }
```

### Tables

| Table | Purpose | Important constraints |
|---|---|---|
| `categories` | Subject areas and shelf locations | `name` unique |
| `authors` | Author details | Primary key, birth-year check |
| `members` | Library members | Case-insensitive unique email, status check (`active`, `suspended`, `expired`) |
| `books` | Copies held by the library | Unique ISBN, `0 <= available_copies <= total_copies`, category foreign key |
| `book_authors` | Many-to-many link between books and authors | Composite primary key `(book_id, author_id, role)`, cascading book delete |
| `loans` | Borrowing transactions | Foreign keys, due date not before borrow date, return date not before borrow date, active loans cannot carry a fine |

### DDL highlights (`01_ddl.sql`)

- **6 tables** with primary keys, foreign keys, `NOT NULL`, `UNIQUE`, and
  `CHECK` constraints.
- **6 indexes**, including a partial unique index that stops one member from
  holding two active loans of the same title.
- **6 triggers** enforce circulation rules and keep
  `books.available_copies` equal to `total_copies - open loans`:
  - reject a loan when the member is inactive or no copy is available;
  - decrease availability when an active loan is inserted;
  - restore availability when a loan is returned or deleted;
  - prevent a loan from being moved to another book/member;
  - prevent a returned loan from being reopened.
- **3 views** (`v_book_catalog`, `v_active_loans`,
  `v_member_loan_summary`) provide reusable reporting data.

### DML highlights (`02_seed.sql`, `03_dml.sql`, `04_reports.sql`)

- **Seed data:** 6 categories, 11 authors, 10 books, 11 author credits,
  6 members, and 14 loans (7 returned and 7 active, including overdue loans).
- **Applied DML operations:**
  - insert a new member (Grace Chen);
  - update a member's phone number;
  - insert a new loan and let the trigger reduce availability;
  - return an overdue loan, calculate the fine (`8 days x 0.50 = 4.00`), and let
    the trigger restore the copy;
  - delete a closed duplicate loan record.
- **Reports:** catalog with authors, active loans with overdue days, member
  summary, category circulation, top borrowed titles, members with no open
  loans, and loan counts with fines.

## Verification

The last run of `python run.py` produced:

```text
categories     6
authors        11
books          10
book_authors   11
members        7
loans          14

Foreign key check: OK (no violations)
Integrity check: OK
Copy-count consistency: OK (available_copies = total_copies - open loans)
```

The complete terminal output is saved in `sample_output.txt`.
