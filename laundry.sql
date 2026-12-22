-- =====================================================================
-- CENG315 Group 13 - Dormitory Laundry Reservation System
-- Oracle SQL implementation
--
-- Run order of this file:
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
              'MAINTENANCE', 'TIME_SLOT', 'MACHINE', 'person',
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

CREATE  TABLE dormitory (
  dorm_id NUMBER,     
  -- TODO: dorm_name (UNIQUE), location
  dorm_name varchar(50)  NOT NULL, 
  location varchar(100) NOT NULL, 
   CONSTRAINT pk_dormitory PRIMARY KEY(dorm_id),
   CONSTRAINT uq_dormitory_name UNIQUE(dorm_name)	 
);



CREATE  TABLE machine_type (  
  type_name varchar(30) UNIQUE NOT NULL, 
  type_id NUMBER, 
  price_per_slot NUMBER NOT NULL, 
  CONSTRAINT pk_type_label PRIMARY KEY(type_id),
  CONSTRAINT ck_price_per_slot CHECK(price_per_slot > 0)
);

CREATE  TABLE time_slot (
  slot_id NUMBER,       
  slot_start DATE NOT NULL, 
  slot_end DATE NOT NULL,
  CONSTRAINT pk_time_slot PRIMARY KEY(slot_id),
  CONSTRAINT ck_interval CHECK (slot_start < slot_end),
  CONSTRAINT uq_slot_start UNIQUE(slot_start,slot_end)
);

-- ---------- Level 2: point to level 1 ----------

CREATE  TABLE person (
  person_id NUMBER,
  -- TODO: first_name, last_name, email (UNIQUE), room_number,
  --       dorm_id  NOT NULL FK -> dormitory                    [accommodates]
 first_name varchar2(20) NOT NULL, 
 last_name varchar2(20) NOT NULL,
 e_mail varchar2(30) UNIQUE NOT NULL,
 room_number NUMBER, 
 role VARCHAR2(20) NOT NULL,
 dorm_id NUMBER,
 CONSTRAINT pk_person PRIMARY KEY(person_id),
 CONSTRAINT fk_dorm_person FOREIGN KEY(dorm_id) REFERENCES dormitory(dorm_id),
 CONSTRAINT ck_person_dorm CHECK(role = 'ADMIN' OR dorm_id IS NOT NULL),
 CONSTRAINT ck_role_check CHECK(role in ('STUDENT', 'STAFF', 'ADMIN') ) -- ADMİN is not there but for acces granting purposes it is added.
);

-- DORM ID staffın sorumlu olduğu dorm'u ve student rollü personların yaşadığı dorm
-- PAYMENT ve INVOICE yalnızca student rolü olan personlara atanabilir
-- MAINTENANCE için maintain eden staff'ın ismi tutulacak. 
-- MAINTENANCE CONSTRAINT yalnız staff rollü personlar maintenance'den sorumlu olabilir
-- MAINTENANCE fault report ile başlatılan maintenance ile periyodik maintenance arasında kısa süre var ise (e.g. 3 gün) tarihi ileride olan record droplanır
-- FAULT REPORT yalnız student ve staff rollü personlar tarafından yapılabilir. Yalnız staff rollü personlar statüs değiştirebilir. Statüs accepted olduğunda otomatik 1 hafta sonra tarihli maintenance recordu oluşturulacak.

CREATE  TABLE machine (
  machine_id NUMBER,        
  -- TODO: machine_label,
  --       dorm_id  NOT NULL FK -> dormitory                    [houses]
  --       type_id  NOT NULL FK -> machine_type                 [classifies]
  --       UNIQUE (dorm_id, machine_label)
  machine_label varchar2(20) NOT NULL,
  machine_status varchar(14) NOT NULL,
  dorm_id NUMBER NOT NULL,
  type_id NUMBER NOT NULL,
  CONSTRAINT pk_machine PRIMARY KEY(machine_id),
  CONSTRAINT fk_dorm_mach FOREIGN KEY (dorm_id) REFERENCES dormitory(dorm_id),
  CONSTRAINT uq_machine UNIQUE(machine_label, dorm_id),
  CONSTRAINT fk_machine_type FOREIGN KEY (type_id) REFERENCES machine_type(type_id),
  CONSTRAINT ck_status_mach CHECK(machine_status IN ('OPERATIONAL', 'INOPERABLE')) 
);

-- ---------- Level 3: point to level 1-2 ----------

CREATE  TABLE maintenance (
  maintenance_id NUMBER NOT NULL,   
  start_at TIMESTAMP NOT NULL,
  end_at TIMESTAMP,
  reason VARCHAR2(100),
  person_id NUMBER NOT NULL,
  machine_id NUMBER NOT NULL,
  CONSTRAINT fk_maintainer FOREIGN KEY(person_id) REFERENCES person(person_id),
  CONSTRAINT fk_mach_id FOREIGN KEY(machine_id) REFERENCES machine(machine_id),
  CONSTRAINT pk_maintenance PRIMARY KEY(maintenance_id),
  CONSTRAINT ck_end_at CHECK (end_at IS NULL OR end_at > start_at)
);

CREATE  TABLE invoice (
  invoice_id NUMBER,        
  billing_month DATE NOT NULL,
  issue_date TIMESTAMP NOT NULL,
  due_date TIMESTAMP NOT NULL,
  total_amount NUMBER(10,2) NOT NULL,
  person_id NUMBER NOT NULL,
  CONSTRAINT pk_invoice PRIMARY KEY(invoice_id),
  CONSTRAINT fk_person_invoice FOREIGN KEY(person_id) REFERENCES person(person_id),
  CONSTRAINT uq_std_invoice UNIQUE (billing_month, person_id),
  CONSTRAINT uq_invoice_total UNIQUE (invoice_id, total_amount), -- target of fk_payment_invoice
  CONSTRAINT ck_issue_due CHECK (issue_date < due_date),
  CONSTRAINT ck_total CHECK (total_amount > 0),
  CONSTRAINT ck_date_of_month CHECK (issue_date = ADD_MONTHS(billing_month, 1 ) + 14), -- ????
  CONSTRAINT ck_billing_month CHECK ( billing_month = TRUNC(billing_month, 'MM'))
);

-- ---------- Level 4: point to level 1-3 ----------

CREATE  TABLE reservation (
  reservation_id NUMBER, 
  reservation_status varchar(10) NOT NULL, 
  created_at TIMESTAMP NOT NULL,   
  person_id NUMBER NOT NULL,
  machine_id NUMBER NOT NULL,
  slot_id NUMBER NOT NULL,
  invoice_id NUMBER, -- NULL until the reservation is billed
  CONSTRAINT pk_reservation PRIMARY KEY(reservation_id),
  CONSTRAINT fk_person_reserv FOREIGN KEY(person_id) REFERENCES person(person_id),
  CONSTRAINT fk_machine_id FOREIGN KEY(machine_id) REFERENCES machine(machine_id),
  CONSTRAINT fk_slot_id FOREIGN KEY(slot_id) REFERENCES time_slot(slot_id),
  CONSTRAINT fk_reserv_invoice FOREIGN KEY(invoice_id) REFERENCES invoice(invoice_id),
  CONSTRAINT ck_reserv_billed CHECK(invoice_id IS NULL OR reservation_status = 'COMPLETED'),
  CONSTRAINT ck_status_reserv CHECK(reservation_status IN ('ACTIVE','COMPLETED','CANCELLED','ON_HOLD'))
);

CREATE  TABLE payment (
  payment_id NUMBER,        
  paid_at TIMESTAMP NOT NULL,
  amount NUMBER(10,2) NOT NULL,
  method VARCHAR(4) NOT NULL, 
  invoice_id NUMBER NOT NULL,
  CONSTRAINT pk_payment PRIMARY KEY(payment_id),
  CONSTRAINT uq_payment_invoice UNIQUE(invoice_id), -- one-to-one, an invoice is paid once
  -- amount must equal the total_amount of the same invoice (BR13)
  CONSTRAINT fk_payment_invoice FOREIGN KEY(invoice_id, amount) REFERENCES invoice(invoice_id, total_amount),
  CONSTRAINT ck_method CHECK(method IN('CASH','CARD'))
);

CREATE  TABLE fault_report (
  report_id NUMBER,
  reported_at DATE NOT NULL,
  description VARCHAR(50) NOT NULL,
  report_status VARCHAR(9) NOT NULL,
  person_id NUMBER NOT NULL,
  machine_id NUMBER NOT NULL,
  maintenance_id NUMBER, -- set when the report is ACCEPTED
  CONSTRAINT pk_fault_report PRIMARY KEY(report_id),
  CONSTRAINT fk_person FOREIGN KEY(person_id) REFERENCES person(person_id),
  CONSTRAINT fk_machine FOREIGN KEY(machine_id) REFERENCES machine(machine_id),
  CONSTRAINT fk_fault_maint FOREIGN KEY(maintenance_id) REFERENCES maintenance(maintenance_id),
  CONSTRAINT ck_status_fault CHECK(report_status IN ('OPEN','ACCEPTED','REJECTED'))
);

-- TODO add staff and student view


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
--    BR5  one ACTIVE reservation per person/slot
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
