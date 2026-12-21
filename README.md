# Dormitory Laundry Reservation System

CENG315 Information Management, Group 13. Oracle SQL implementation of the database designed in our project report.

Students reserve the laundry machines in their own dormitory for predefined time slots. Staff record maintenance, and every month students are billed for the machines they used. Students pay each invoice with a single payment and can report faulty machines.

> **Status:** work in progress. `laundry.sql` currently creates the tables; columns, constraints, sample data and triggers are being added.

## Files

| File | Contents |
|---|---|
| `laundry.sql` | The whole implementation: drop, create tables, constraints, sample data, triggers, views and tests, in that order |

## Running it

Requires an Oracle database (tested target: Oracle 19c or later).

**SQL*Plus / SQLcl**
```sql
@laundry.sql
```

**SQL Developer:** open `laundry.sql` and use *Run Script* (F5), not *Run Statement*.

The script starts by dropping the existing tables, so it can be run again from scratch at any time.

To see times in query results, set the date format first:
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
| `student` | student_id | dorm_id |
| `machine` | machine_id | dorm_id, type_id |
| `maintenance` | maintenance_id | machine_id |
| `invoice` | invoice_id | student_id |
| `reservation` | reservation_id | student_id, machine_id, slot_id, invoice_id (nullable) |
| `payment` | payment_id | invoice_id (unique: one payment per invoice) |
| `fault_report` | report_id | student_id, machine_id, maintenance_id (nullable) |

Tables are created in this order (parents before children), and dropped in reverse.

### Main business rules

- **Reservations:** at most one ACTIVE reservation per machine per slot, and one per student per slot. Students reserve only in their own dormitory and only future slots. Status moves from ACTIVE to COMPLETED or CANCELLED, and both are final.
- **Maintenance:** a machine cannot be reserved during maintenance. A maintenance period without an end time means the machine is broken until it is repaired.
- **Billing:** on the 15th of each month, every student with at least one COMPLETED reservation in the previous month gets one invoice, priced by machine type. Each invoice is paid once, in full, by cash or card. A student with an overdue unpaid invoice cannot make new reservations.
- **Fault reports:** students report machines in their own dormitory. Staff accept or reject each report, and an accepted report is linked to the maintenance period that repairs the machine.
- **History:** reservations, maintenance records, invoices, payments and fault reports are never deleted.

The full list of rules (BR1–BR18), the ER diagram and the relational schema are in the project design report.
