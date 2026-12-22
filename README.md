# Dormitory Laundry Reservation System

CENG315 Information Management, Group 13. Oracle SQL implementation of the database designed in our project report.

Students reserve the laundry machines in their own dormitory for predefined time slots. Every month they are billed for the machines they used and pay each invoice with a single payment. Students and staff can report faulty machines, and staff handle the reports and the maintenance.

> **Status:** work in progress. `laundry.sql` creates the tables with their constraints. It has not been run in Oracle yet.

| Part | State |
|---|---|
| Tables, keys and constraints | Written |
| Sample data | To do |
| Triggers and procedures | To do |
| Views (`student_v`, `staff_v`, `invoice_status_v`) | To do |
| Test queries | To do |

## Files

| File | Contents |
|---|---|
| `laundry.sql` | The whole implementation, in this order: drop, tables and constraints, sample data, triggers, views, tests |

## Running it

Requires an Oracle database.

- **Oracle APEX:** upload `laundry.sql` under *SQL Workshop > SQL Scripts* and run it. *SQL Commands* is meant for single statements.
- **SQL Developer:** open `laundry.sql` and use *Run Script* (F5), not *Run Statement*.
- **SQL*Plus / SQLcl:** `@laundry.sql`

The script starts by dropping the existing tables **and their data**, so each run starts from scratch.

To see times in query results in SQL Developer, SQL*Plus or SQLcl, set the date format first:
```sql
ALTER SESSION SET NLS_DATE_FORMAT = 'YYYY-MM-DD HH24:MI';
```

## Database design

### Tables (10)

| Table | Primary key | Foreign keys |
|---|---|---|
| `dormitory` | dorm_id | – |
| `machine_type` | type_id | – |
| `time_slot` | slot_id | – |
| `person` | person_id | dorm_id |
| `machine` | machine_id | dorm_id, type_id |
| `maintenance` | maintenance_id | machine_id, person_id (responsible staff member) |
| `invoice` | invoice_id | person_id |
| `reservation` | reservation_id | person_id, machine_id, slot_id, invoice_id (empty until billed) |
| `payment` | payment_id | (invoice_id, amount) → `invoice` (invoice_id, total_amount) |
| `fault_report` | report_id | person_id, machine_id, maintenance_id (set when accepted) |

Tables are created in this order, parents before children.

Students and staff are both stored in `person` and are distinguished by `role` (`STUDENT`, `STAFF` or `ADMIN`). They will be shown separately through views.

### Enforced by the tables

- Every student and staff member belongs to a dormitory.
- Machine labels are unique within a dormitory.
- A person has at most one invoice per month, issued on the 15th of the following month.
- Only a `COMPLETED` reservation can be linked to an invoice.
- An invoice is paid at most once, by cash or card, and the amount must equal the invoice total.
- Status columns accept only these values:
  - Reservation: `ACTIVE`, `ON_HOLD`, `COMPLETED`, `CANCELLED`
  - Machine: `OPERATIONAL`, `INOPERABLE`
  - Fault report: `OPEN`, `ACCEPTED`, `REJECTED`

### Designed, not implemented yet

- **Reservations:** only students can reserve, only in their own dormitory and only future slots. A machine, and a student, can have at most one `ACTIVE` or `ON_HOLD` reservation per slot.
- **Routine maintenance:** all machines are under maintenance on the 25th of every month, so slots on that day cannot be reserved.
- **Faults:** when staff accept a report, the machine becomes `INOPERABLE` and maintenance is planned for 7 days later. If that date is within 3 days of the 25th, the report is linked to the routine maintenance instead.
- **Affected reservations:** reservations before a fault maintenance starts are cancelled, and those in the following 3 days are put `ON_HOLD`. A daily check cancels the ones whose day arrives while the machine is still under maintenance. The rest become `ACTIVE` again after the repair.
- **Billing:** the invoice total is the sum of the student's `COMPLETED` reservations in that month, priced by machine type. A student with an overdue unpaid invoice cannot make new reservations.
- **History:** reservations, maintenance records, invoices, payments and fault reports are never deleted.

The full list of business rules, the ER diagram and the relational schema are in the project design report.
