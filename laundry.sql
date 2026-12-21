-- =====================================================================
-- CENG315 Group 13 - Dormitory Laundry Reservation System
-- Oracle SQL implementation (BOILERPLATE: primary keys only)
--
-- Run order of this file:
--   0. Drop old tables (so the script can be re-run)
--   1. Create the 10 tables (primary keys only for now)
--   2. Add the remaining columns              -- TODO
--   3. Add FK / UNIQUE / CHECK constraints    -- TODO
--   4. Insert sample data (BEFORE triggers, because of BR8)  -- TODO
--   5. Create triggers / procedures (BR3-BR18)              -- TODO
--   6. Create views (invoice_status_v)                      -- TODO
--   7. Test queries + inserts that must fail                -- TODO
-- =====================================================================


-- =====================================================================
-- 0. DROP TABLES
--    Reverse FK order. Oracle (before 23ai) has no DROP TABLE IF EXISTS,
--    so each drop ignores "table does not exist" (ORA-00942).
-- =====================================================================
BEGIN
  FOR t IN (SELECT column_value AS name FROM TABLE(sys.odcivarchar2list(
              'FAULT_REPORT', 'PAYMENT', 'RESERVATION', 'INVOICE',
              'MAINTENANCE', 'TIME_SLOT', 'MACHINE', 'STUDENT',
              'MACHINE_TYPE', 'DORMITORY'))) LOOP
    BEGIN
      EXECUTE IMMEDIATE 'DROP TABLE ' || t.name || ' CASCADE CONSTRAINTS PURGE';
    EXCEPTION
      WHEN OTHERS THEN
        IF SQLCODE != -942 THEN RAISE; END IF;
    END;
  END LOOP;
END;
/


-- =====================================================================
-- 1. CREATE TABLES (primary keys only)
--    Order: parents before children, so the FKs added later
--    always point to an existing table.
--    The TODO under each table lists the columns still to add
--    (taken from Section 7.3 "Updated Entity Sets" of the report).
-- =====================================================================

-- ---------- Level 1: no foreign keys ----------

CREATE OR ALTER TABLE dormitory (
  dorm_id        NUMBER      
  -- TODO: dorm_name (UNIQUE), location
  dorm_name varchar(50)  UNIQUE NOT NULL, 
  location varchar(100) NOT NULL, 
   CONSTRAINT pk_dormitory PRIMARY KEY
	 
);



CREATE OR ALTER TABLE machine_type (
  type_id  NUMBER,     -- burda type_id den kurtulup type namei primary key yapalım mı?    
  type_name varchar(20)  UNIQUE NOT NULL,
  price_per_slot NUMBER NOT NULL, 
  CONSTRAINT type_id PRIMARY KEY,
  CONSTRAINT chk_price_per_slot CHECK(price_per_slot > 0),
);

CREATE OR ALTER TABLE time_slot (
  slot_id        NUMBER,       
  -- TODO: slot_start (UNIQUE), slot_end (> slot_start)         [BR2]
   slot_start DATE NOOT NULL, 
   slot_end DATE NOT NULL,
   CONSTRAINT pk_time_slot PRIMARY KEY,
   CONSTRAINT chk_interval CHECK (slot_start < slot_end ),
   CONSTRAINT uq_slot_start UNIQUE
);

-- ---------- Level 2: point to level 1 ----------

CREATE OR ALTER TABLE student (
  student_id NUMBER,
  -- TODO: first_name, last_name, email (UNIQUE), room_number,
  --       dorm_id  NOT NULL FK -> dormitory                    [accommodates]
 first_name varchar2(20) NOT NULL, 
 last_name varchar2(20) NOT NULL,
 e_mail varchar2(30) UNIQUE NOT NULL,
 room_number NUMBER NOT NULL, 
 CONSTRAINT pk_student PRIMARY KEY,
 CONSTRAINT fk_dorm_id FOREIGN KEY(dorm_id) REFERENCES dormitory(dorm_id)
);

CREATE OR ALTER TABLE machine (
  machine_id NUMBER,        
  -- TODO: machine_label,
  --       dorm_id  NOT NULL FK -> dormitory                    [houses]
  --       type_id  NOT NULL FK -> machine_type                 [classifies]
  --       UNIQUE (dorm_id, machine_label)
  machine_label varhcar2(20) NOT NULL, 
   CONSTRAINT pk_machine PRIMARY KEY,
   CONSTRAINT fk_dorm_id FOREIGN KEY (dorm_id) REFERENCES dormitory(dorm_id),
   CONSTRAINT uq_machine UNIQUE(machine_label, fk_dorm_id),
   CONSTRAINT fk_machine_type FOREIGN KEY (machine_type) REFERENCES machine(machine_type)
   
);

-- ---------- Level 3: point to level 1-2 ----------

CREATE OR ALTER TABLE maintenance (
  maintenance_id NUMBER        CONSTRAINT pk_maintenance PRIMARY KEY
  -- TODO: start_at, end_at (NULLABLE: NULL = still broken), reason,
  --       machine_id NOT NULL FK -> machine                    [undergoes]
  --       CHECK (end_at IS NULL OR start_at < end_at)          [BR2]
);

CREATE OR ALTER TABLE invoice (
  invoice_id     NUMBER        CONSTRAINT pk_invoice PRIMARY KEY
  -- TODO: billing_month, issue_date, due_date, total_amount,
  --       student_id NOT NULL FK -> student                    [billed]
  --       UNIQUE (student_id, billing_month)                   [BR12]
  --       CHECK issue_date = 15th of next month, due_date > issue_date,
  --             total_amount > 0                               [BR12]
);

-- ---------- Level 4: point to level 1-3 ----------

CREATE OR ALTER TABLE reservation (
  reservation_id NUMBER        CONSTRAINT pk_reservation PRIMARY KEY
  -- TODO: reservation_status (ACTIVE / COMPLETED / CANCELLED), created_at,
  --       student_id NOT NULL FK -> student                    [makes]
  --       machine_id NOT NULL FK -> machine                    [books]
  --       slot_id    NOT NULL FK -> time_slot                  [scheduled_in]
  --       invoice_id NULLABLE FK -> invoice                    [covers]
);

CREATE OR ALTER TABLE payment (
  payment_id     NUMBER        CONSTRAINT pk_payment PRIMARY KEY
  -- TODO: paid_at, amount, method (CASH / CARD),
  --       invoice_id NOT NULL UNIQUE FK -> invoice             [settles, 1:1]
);

CREATE OR ALTER TABLE fault_report (
  report_id      NUMBER        CONSTRAINT pk_fault_report PRIMARY KEY
  -- TODO: reported_at, description, report_status (OPEN / ACCEPTED / REJECTED),
  --       student_id     NOT NULL FK -> student                [reports]
  --       machine_id     NOT NULL FK -> machine                [concerns]
  --       maintenance_id NULLABLE FK -> maintenance            [addresses]
  --       CHECK maintenance_id set  <=>  report_status = 'ACCEPTED'  [BR17]
);


-- =====================================================================
-- 2. ADD REMAINING COLUMNS                                        -- TODO
--    e.g. ALTER TABLE dormitory ADD (dorm_name VARCHAR2(50) NOT NULL,
--                                    location  VARCHAR2(100));
--    (or move the columns straight into the CREATE TABLEs above)
-- =====================================================================


-- =====================================================================
-- 3. CONSTRAINTS: FOREIGN KEY / UNIQUE / CHECK                    -- TODO
--    e.g. ALTER TABLE student ADD CONSTRAINT fk_student_dorm
--           FOREIGN KEY (dorm_id) REFERENCES dormitory (dorm_id);
-- =====================================================================


-- =====================================================================
-- 4. SAMPLE DATA                                                  -- TODO
--    Insert BEFORE the triggers in step 5: BR8 (future slots only)
--    would reject past COMPLETED reservations.
--    Insert in the same parent -> child order as the CREATE TABLEs.
-- =====================================================================


-- =====================================================================
-- 5. TRIGGERS AND PROCEDURES                                      -- TODO
--    BR3  slots do not overlap                 (time_slot)
--    BR4  one ACTIVE reservation per machine/slot
--    BR5  one ACTIVE reservation per student/slot
--    BR6  own dormitory only                   (reservation)
--    BR7  no reservation during maintenance    (reservation + maintenance)
--    BR8  future slots only                    (reservation)
--    BR9  allowed status transitions           (reservation)
--    BR10 no delete                            (reservation, maintenance)
--    BR11 billing only completed use           (reservation.invoice_id)
--    BR12 invoice has >= 1 completed reservation, total = sum (invoice)
--    BR13 amount = total_amount, paid_at >= issue_date (payment)
--    BR14 overdue unpaid invoice blocks new reservations
--    BR15 no delete                            (invoice, payment)
--    BR16 report own dormitory only            (fault_report)
--    BR17 report status transitions, same machine as maintenance
--    BR18 no delete                            (fault_report)
--    PROCEDURE issue_invoices(p_month DATE)
-- =====================================================================


-- =====================================================================
-- 6. VIEWS                                                        -- TODO
--    invoice_status_v (PAID / WAITING / PENDING / OVERDUE)
-- =====================================================================


-- =====================================================================
-- 7. TESTS                                                        -- TODO
--    - normal queries (free slots, usage per machine, unpaid invoices)
--    - one insert/update per business rule that MUST fail
-- =====================================================================
