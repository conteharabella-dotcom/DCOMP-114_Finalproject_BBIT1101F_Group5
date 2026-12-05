SELECT relname AS table_name, n_live_tup AS approx_rows
FROM pg_stat_user_tables
ORDER BY relname;


SELECT conname AS constraint_name,
       CASE contype WHEN 'p' THEN 'PRIMARY KEY' WHEN 'f' THEN 'FOREIGN KEY'
                    WHEN 'u' THEN 'UNIQUE'      WHEN 'c' THEN 'CHECK' END AS type,
       pg_get_constraintdef(oid) AS definition
FROM pg_constraint
WHERE conrelid = 'applications'::regclass
ORDER BY type;


SELECT i.first_name || ' ' || i.last_name AS applicant, d.district_name, r.region_name
FROM individual_applicants i
JOIN applicants a ON a.applicant_id = i.applicant_id
JOIN districts  d ON d.district_id  = a.district_id
JOIN regions    r ON r.region_id    = d.region_id
ORDER BY r.region_name, applicant;


SELECT o.office_name, COUNT(*) AS payments, SUM(p.amount) AS total_sle
FROM payments p
JOIN applications    a ON a.application_id = p.application_id
JOIN issuing_offices o ON o.office_id      = a.office_id
WHERE p.status = 'COMPLETED'
GROUP BY o.office_name
HAVING SUM(p.amount) > 10000
ORDER BY total_sle DESC;


SELECT fn_applicant_name(applicant_id) AS applicant, applicant_type
FROM applicants
WHERE applicant_id NOT IN (SELECT a.applicant_id
                           FROM applications a JOIN permits p USING (application_id))
ORDER BY applicant;


CALL sp_register_individual('SLN19880412001', 'Copy', 'Person', '1990-01-01', 'M',
     '+232 76 999 999', NULL, 'Freetown', 1, NULL);


SELECT fn_applicant_name(22)                     AS business_name,
       fn_calculate_expiry(7, CURRENT_DATE)      AS class_b_expires,
       fn_is_paid(33)                            AS app_33_is_paid,
       fn_next_application_number()              AS next_application_no;


BEGIN;
CALL sp_register_individual('SLN20040505123', 'Mabinty', 'Conteh', '2004-05-05', 'F',
     '+232 77 123 456', NULL, '9 Circular Road, Freetown', 1, NULL);
INSERT INTO applications (applicant_id, permit_type_id, office_id, purpose)
SELECT applicant_id, 7, 1, 'Private car' FROM individual_applicants WHERE nin = 'SLN20040505123';
UPDATE applications SET assigned_officer_id = 3, status = 'UNDER_REVIEW'
WHERE applicant_id = (SELECT applicant_id FROM individual_applicants WHERE nin = 'SLN20040505123');
INSERT INTO payments (application_id, amount, payment_method, transaction_ref, status)
SELECT application_id, 400, 'ORANGE_MONEY', 'OM-LIVE-DEMO-1', 'COMPLETED' FROM applications
WHERE applicant_id = (SELECT applicant_id FROM individual_applicants WHERE nin = 'SLN20040505123');
UPDATE applications SET status = 'APPROVED', decision_notes = 'Passed road test.'
WHERE applicant_id = (SELECT applicant_id FROM individual_applicants WHERE nin = 'SLN20040505123');
DO $$
DECLARE
    v_app_id INT;
    v_number VARCHAR;
BEGIN
    SELECT application_id INTO v_app_id FROM applications
    WHERE applicant_id = (SELECT applicant_id FROM individual_applicants WHERE nin = 'SLN20040505123');
    CALL sp_issue_permit(v_app_id, 1, v_number);     
    RAISE NOTICE 'Permit issued: %', v_number;
END $$;

SELECT permit_number, holder, issue_date, expiry_date, status
FROM vw_permit_register WHERE holder = 'Mabinty Conteh';
-- the history: every row was written by trigger trg_log_status_change
SELECT old_status, new_status, remarks FROM application_status_history
WHERE application_id = (SELECT application_id FROM applications WHERE applicant_id =
      (SELECT applicant_id FROM individual_applicants WHERE nin = 'SLN20040505123'))
ORDER BY history_id;
ROLLBACK;


INSERT INTO applications (applicant_id, permit_type_id, office_id) VALUES (22, 7, 3);


UPDATE applications SET status = 'SUBMITTED' WHERE application_id = 2;


CALL sp_issue_permit(33, 10, NULL);


UPDATE permits SET status = 'ACTIVE' WHERE permit_id = 23;



SELECT * FROM vw_application_details WHERE status IN ('SUBMITTED', 'UNDER_REVIEW');
SELECT * FROM vw_permits_expiring_soon;
SELECT * FROM vw_revenue_summary;
SELECT * FROM vw_officer_workload;


SELECT tablename, indexname, indexdef
FROM pg_indexes WHERE schemaname = 'public' AND indexname LIKE 'idx_%'
ORDER BY tablename;

EXPLAIN SELECT * FROM individual_applicants WHERE nin = 'SLN19880412001';


BEGIN;
SELECT COUNT(*) AS payments_before FROM payments;
DELETE FROM permit_renewals;
DELETE FROM payments;                       
SELECT COUNT(*) AS payments_after_mistake FROM payments;
ROLLBACK;                                   
SELECT COUNT(*) AS payments_after_rollback FROM payments;



SELECT permit_number, expiry_date FROM permits WHERE permit_id = 1;
CALL sp_renew_permit(1, 1, 'BANK_TRANSFER', 'BT-25010811');      
SELECT permit_number, expiry_date FROM permits WHERE permit_id = 1;   


SELECT * FROM vw_recent_activity ORDER BY happened_at DESC LIMIT 10;
