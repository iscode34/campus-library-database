#!/usr/bin/env python3
"""
Campus Library Management System - database runner.

Author : Mohammad Istahad Alam Chowdhury
NIM    : 20250040225
DBMS   : SQLite 3 (Python standard library, no external packages)

What this script does:
  1. Deletes the old library.db (if present).
  2. Runs 01_ddl.sql   -> creates tables, indexes, triggers, and views.
  3. Runs 02_seed.sql  -> inserts the starting data.
  4. Runs 03_dml.sql   -> applies INSERT / UPDATE / DELETE operations.
  5. Checks integrity and expected row counts.
  6. Runs 04_reports.sql and prints each report as an ASCII table.
"""

from __future__ import annotations

import sqlite3
import sys
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent
SQL_DIR = BASE_DIR / "sql"
DB_PATH = BASE_DIR / "library.db"

LOAD_FILES = ["01_ddl.sql", "02_seed.sql", "03_dml.sql"]
EXPECTED_COUNTS = {
    "categories": 6,
    "authors": 11,
    "books": 10,
    "book_authors": 11,
    "members": 7,
    "loans": 14,
}


def remove_old_database() -> None:
    """Delete the database plus any SQLite journal sidecar files."""
    for suffix in ("", "-journal", "-wal", "-shm"):
        candidate = Path(f"{DB_PATH}{suffix}")
        if candidate.exists():
            candidate.unlink()


def run_sql_file(connection: sqlite3.Connection, filename: str) -> None:
    """Execute a complete SQL script and report success."""
    path = SQL_DIR / filename
    sql = path.read_text(encoding="utf-8")
    connection.executescript(sql)
    print(f"[OK] {filename}")


def split_statements(sql: str) -> list[tuple[str | None, str]]:
    """
    Split a SQL script into complete statements.

    A preceding line of the form '-- Report: title' is attached to the
    statement as its display label. This lets one .sql file hold every report.
    """
    statements: list[tuple[str | None, str]] = []
    buffer: list[str] = []

    for line in sql.splitlines(keepends=True):
        buffer.append(line)
        candidate = "".join(buffer)
        if sqlite3.complete_statement(candidate):
            text = candidate.strip()
            if text:
                label = None
                for comment in text.splitlines():
                    stripped = comment.strip()
                    if stripped.lower().startswith("-- report:"):
                        label = stripped.split(":", 1)[1].strip()
                statements.append((label, text))
            buffer = []

    remainder = "".join(buffer).strip()
    if remainder:
        statements.append((None, remainder))

    return statements


def format_cell(value: object) -> str:
    if value is None:
        return "NULL"
    if isinstance(value, float):
        return f"{value:.2f}"
    return str(value)


def print_table(columns: list[str], rows: list[tuple[object, ...]]) -> None:
    cells = [[format_cell(value) for value in row] for row in rows]
    widths = [
        max(len(column), *(len(row[index]) for row in cells))
        if cells
        else len(column)
        for index, column in enumerate(columns)
    ]

    header = " | ".join(column.ljust(widths[index]) for index, column in enumerate(columns))
    divider = "-+-".join("-" * width for width in widths)
    print(header)
    print(divider)
    for row in cells:
        print(" | ".join(value.ljust(widths[index]) for index, value in enumerate(row)))
    print(f"({len(rows)} row{'s' if len(rows) != 1 else ''})")


def show_reports(connection: sqlite3.Connection) -> None:
    sql = (SQL_DIR / "04_reports.sql").read_text(encoding="utf-8")

    for label, statement in split_statements(sql):
        if label:
            print(f"\n{label}")
            print("=" * len(label))
        cursor = connection.execute(statement)
        if cursor.description:
            columns = [item[0] for item in cursor.description]
            rows = cursor.fetchall()
            print_table(columns, rows)
        cursor.close()


def verify_database(connection: sqlite3.Connection) -> None:
    print("\nVerification")
    print("=" * 12)

    print("\nRow counts")
    actual_counts = {}
    for table in ("categories", "authors", "books", "book_authors", "members", "loans"):
        count = connection.execute(f"SELECT COUNT(*) FROM {table}").fetchone()[0]
        actual_counts[table] = count
        print(f"  {table:<14} {count}")

    for table, expected in EXPECTED_COUNTS.items():
        if actual_counts[table] != expected:
            raise AssertionError(
                f"Expected {expected} rows in {table}, found {actual_counts[table]}."
            )

    foreign_key_errors = connection.execute("PRAGMA foreign_key_check").fetchall()
    if foreign_key_errors:
        raise AssertionError(f"Foreign key violations: {foreign_key_errors}")
    print("\nForeign key check: OK (no violations)")

    integrity = connection.execute("PRAGMA integrity_check").fetchone()[0]
    if integrity != "ok":
        raise AssertionError(f"Database integrity check failed: {integrity}")
    print("Integrity check: OK")

    availability_mismatches = connection.execute(
        """
        SELECT COUNT(*)
        FROM books AS b
        WHERE b.available_copies <> b.total_copies - (
            SELECT COUNT(*)
            FROM loans AS l
            WHERE l.book_id = b.book_id
              AND l.returned_on IS NULL
        )
        """
    ).fetchone()[0]
    if availability_mismatches:
        raise AssertionError(
            f"{availability_mismatches} book(s) have inconsistent copy counts."
        )
    print("Copy-count consistency: OK (available_copies = total_copies - open loans)")


def main() -> int:
    print("Campus Library Management System")
    print("Mohammad Istahad Alam Chowdhury | NIM 20250040225")
    print("Database engine: SQLite 3")
    print(f"Database file  : {DB_PATH}")
    print("-" * 72)

    remove_old_database()

    connection = sqlite3.connect(DB_PATH)
    try:
        connection.execute("PRAGMA foreign_keys = ON;")

        for filename in LOAD_FILES:
            run_sql_file(connection, filename)

        verify_database(connection)
        show_reports(connection)
    finally:
        connection.close()

    print("\nDone. The database is ready at:")
    print(f"  {DB_PATH}")
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (AssertionError, sqlite3.Error, OSError) as error:
        print(f"\nERROR: {error}", file=sys.stderr)
        sys.exit(1)
