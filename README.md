Digital Permit & License Management System: PostgreSQL Database

The PostgreSQL back end of a system that lets licensing offices in Sierra Leone manage business licences, building permits and driving licences from application to issue and renewal.

Module: DCOMP114 – Database Systems 
Lecturer: Sheik Umar Kanu 
Institution: Limkokwing University of Creative Technology, Sierra Leone 
Linked project: PROG211 OOP 1: Python + PyQt6 application that uses this database – https://github.com/conteharabella dotcom/PROG211_Finalproject_BBIT1101_Group5.git
DBMS: PostgreSQL 14 or newer (tested on PostgreSQL 16 and 18)
Licence: MIT 

Group members:
Saffie Ella Conteh      905005470
Joseph Robert Sumaila   905005710
Francess Glennis Jones  905006191
Joshua Samura           905006038
Judith Hazeley.         905006508


1. What the database does

The database stores every step of the permit process and **enforces the business rules itself**, so invalid data cannot be saved, even if the application has a mistake.

```
Applicant  →  Application  →  Payment  →  Officer decision  →  Permit  →  Renewal
```

An application moves through this life cycle:

```
SUBMITTED ──► UNDER_REVIEW ──► APPROVED ──► ISSUED   (a permit is created)
                    └────────► REJECTED
(before a decision)  ────────► CANCELLED
```

A permit is then `ACTIVE`, `EXPIRED`, `SUSPENDED` or `REVOKED`. Every status change is recorded automatically in an audit table.


2. Repository contents

File and Contents 

[`database/01_schema.sql`] Create script: 15 tables with primary keys, foreign keys, `UNIQUE`, `NOT NULL`, `CHECK` and `DEFAULT` constraints.

[`database/02_sample_data.sql`] Sample data: real Sierra Leone regions, districts and towns; fictional people and businesses. 

[`database/03_advanced_features.sql`]Functions, stored procedures, triggers, views and indexes.

[`database/04_demo_and_tests.sql`] Queries and tests: basic SQL, views, functions, a full life cycle, 18 rule tests, the unique features, transactions, `EXPLAIN`.

[`database/05_watch_changes.sql`] Queries to watch the PyQt6 app's changes arrive in the database.

[`database/06_presentation_demo.sql`] Live presentation demo, split by group member; safe to run many times 

[`docs/physical_model.png`] Physical model (ERD) with data types and keys 

[`docs/01_database_design.md`] Entities, relationships, business rules and normalization 

[`docs/test_results.txt`] Database testing results: the full output of file 04 



3. Setup

1In pgAdmin, create the database:
```sql
CREATE DATABASE permit_system_db;
```

2. Open the Query Tool on `permit_system_db`. Open each file with the folder icon and run it with Execute script (F5), in this order:

Order -> File -> Result 

1 -> `01_schema.sql` -> 15 tables 
2 -> `02_sample_data.sql` -> Data loaded; the last result lists the row count of every table 
3 -> `03_advanced_features.sql` -> The last result lists the functions, procedures, triggers, views and indexes created 

3. Set the local time zone (one time only):
```sql
ALTER DATABASE permit_system_db SET timezone TO 'Africa/Freetown';
```

4. Optional: run `04_demo_and_tests.sql` to test everything. It ends with `ROLLBACK`, so it never changes your data and can be run many times. Read the results in both the Data Output and Messages tabs.

To reset the data, for example before the presentation, run 01 -> 02 -> 03 again. 

Refresh pgAdmin to see the objects: right-click Schemas -> public -> Refresh. Triggers are listed inside their table: Tables -> applications -> Triggers and Tables -> permits -> Triggers.



4. Physical model

![Physical model](docs/physical_model.png)

| # | Table | Primary key | Main foreign keys | Rows |

| 1 | `regions` | `region_id` | – | 5 |
| 2 | `districts` | `district_id` | `region_id` | 16 |
| 3 | `issuing_offices` | `office_id` | `district_id` | 7 |
| 4 | `permit_types` | `permit_type_id` | – | 8 |
| 5 | `applicants` | `applicant_id` | `district_id` | 30 |
| 6 | `individual_applicants` | `applicant_id` (also FK) | `applicant_id` | 20 |
| 7 | `business_applicants` | `applicant_id` (also FK) | `applicant_id` | 10 |
| 8 | `officers` | `officer_id` | `office_id` | 11 |
| 9 | `applications` | `application_id` | `applicant_id`, `permit_type_id`, `office_id`, `assigned_officer_id` | 38 |
| 10 | `payments` | `payment_id` | `application_id` | 38 |
| 11 | `permits` | `permit_id` | `application_id` (UNIQUE → 1:1), `issued_by` | 23 |
| 12 | `application_status_history` | `history_id` | `application_id`, `changed_by` | 125 |
| 13 | `permit_renewals` | `renewal_id` | `permit_id`, `payment_id`, `renewed_by` | 2 |

Supertype / subtype design: `applicants` holds the details every applicant shares, while `individual_applicants` and `business_applicants` hold the details only a person or a business has (1 : 1). This avoids empty columns and matches the inheritance in the Python classes (`Applicant` → `IndividualApplicant` / `BusinessApplicant`).

Normalization (3NF)

1NF: every column holds one value, and repeating data such as payments is stored in its own table.
2NF: every table has a single-column primary key, so there are no partial dependencies.
3NF: there are no transitive dependencies. For example, `region_name` is stored only in `regions`, and the fee and validity period only in `permit_types` (not on each application). Applicant and office details are stored once and referenced by a foreign key.

`payments.amount` repeats the fee on purpose. It records the amount actually paid that day, so old payments stay correct if the fee changes later.

The full design is in [`docs/01_database_design.md`](docs/01_database_design.md).


5. Advanced PostgreSQL features

Functions (10)

| Function | Returns | Purpose |
|---|---|---|
| `fn_calculate_expiry(type_id, issue_date)` | DATE | Issue date + the permit type's validity months |
| `fn_applicant_name(applicant_id)` | VARCHAR | "First Last" for a person, business name for a business |
| `fn_is_paid(application_id)` | BOOLEAN | TRUE if there is a COMPLETED payment |
| `fn_next_application_number()` | VARCHAR | e.g. `APP-2026-0028`; used as the column's DEFAULT |
| `fn_next_permit_number(type_id)` | VARCHAR | e.g. `DL-2026-00006` (prefix BL / BP / DL) |
| `fn_mark_expired_permits()` | INT | Sets out-of-date ACTIVE permits to EXPIRED; returns how many changed |
| `fn_current_officer()` | INT | The officer logged in to the app (read from `set_config('app.officer_id')`) |
| `fn_has_permission(officer_id, permission)` | BOOLEAN | Does this active officer's role allow this action? |
| `fn_renewal_fee(permit_id)` | NUMERIC | Renewal fee **plus a late penalty**: +10% per month after expiry, max +50% |
| `fn_verify_permit(permit_number)` | TABLE | **Public verification**: VALID / EXPIRED / SUSPENDED / REVOKED, or no row if fake |

Stored procedures (4), each one an all-or-nothing transaction

| Procedure | What it does |
|---|---|
| `sp_register_individual(...)` | Inserts into `applicants` and `individual_applicants`; returns the new id |
| `sp_register_business(...)` | Inserts into `applicants` and `business_applicants`; returns the new id |
| `sp_issue_permit(application_id, officer_id)` | Checks the application is APPROVED and PAID, creates the permit, sets the status to ISSUED; returns the permit number |
| `sp_renew_permit(permit_id, officer_id, method, ref)` | Refuses SUSPENDED/REVOKED permits, records the payment, extends the expiry, saves the renewal, sets the permit ACTIVE |

Triggers (10)

| Trigger | Table / timing | Rule enforced |
| `trg_set_permit_expiry` | `permits`, BEFORE INSERT | Fills in the expiry date automatically |
| `trg_check_eligibility` | `applications`, BEFORE INSERT | Driving permits only for individuals; learner 16+, other licences 18+ |
| `trg_check_status_change` | `applications`, BEFORE UPDATE OF status | Only valid status changes; an active officer from the same office must be assigned before review; stamps `decided_at` |
| `trg_log_status_change` | `applications`, AFTER INSERT / UPDATE OF status | Writes every change to `application_status_history` (audit trail) |
| `trg_check_payment` | `payments`, BEFORE INSERT | No payments for REJECTED or CANCELLED applications |
| `trg_check_permit_status` | `permits`, BEFORE UPDATE OF status | REVOKED is final; only ACTIVE permits can be suspended; an expired permit must be renewed; role check (only admins revoke) |
| `trg_audit_permits`, `trg_audit_payments`, `trg_audit_officers`, `trg_audit_permit_types` | AFTER INSERT / UPDATE / DELETE | Audit trail: one shared function `trg_fn_audit` writes who did it and the old → new values (JSONB) to `audit_log`; passwords are never copied |

Views (7)

| View | Used for |
| `vw_application_details` | Applications with applicant name, permit type, office, officer and paid status |
| `vw_permit_register` | Permits with holder name and days left |
| `vw_permits_expiring_soon` | Active permits expiring within 30 days (reminders) |
| `vw_revenue_summary` | Money collected per office and permit category |
| `vw_officer_workload` | Pending, awaiting-issue and completed applications per officer |
| `vw_recent_activity` | Everything that happened in the system, newest first |
| `vw_processing_times` | Average and slowest days from submission to decision, per office and category |

Indexes (9)

PostgreSQL automatically indexes every primary key and `UNIQUE` column (e.g. `nin`, `permit_number`). We added indexes for columns that are frequently searched or joined:

`idx_applications_status`, `idx_applications_applicant`, `idx_applications_officer`, `idx_payments_application`, `idx_history_application_time`, `idx_individuals_name`, the partial index `idx_permits_active_expiry` (only ACTIVE permits, by expiry date), and `idx_audit_log_time` / `idx_audit_log_officer` for the audit log.

Transactions

- `02_sample_data.sql` loads all data inside `BEGIN … COMMIT`.
- Every stored procedure is atomic: `RAISE EXCEPTION` undoes all of its steps.
- `04_demo_and_tests.sql` shows `BEGIN`, `SAVEPOINT`, `ROLLBACK TO SAVEPOINT` and `ROLLBACK` (section F).
- `sp_issue_permit` and `sp_renew_permit` use `SELECT … FOR UPDATE` so two officers cannot change the same record at the same time.


6. Sample data

| Data | Rows | Notes |
| Regions / districts | 5 / 16 | All real regions and districts of Sierra Leone |
| Issuing offices | 7 | Freetown, Waterloo, Makeni, Port Loko, Bo, Kenema, Koidu |
| Permit types | 8 | 3 business, 2 building, 3 driving; fees in New Leones (SLE) |
| Applicants | 30 | 20 individuals and 10 businesses (fictional names and ID numbers) |
| Officers | 11 | 1 inactive; each officer has a different password, stored only as a PBKDF2 hash |
| Role permissions | 44 | Reviewer 7, Supervisor 15, Admin 22 |
| Applications | 38 | Every status is represented |
| Payments | 38 | Including FAILED, PENDING, REFUNDED and 2 renewals |
| Permits | 23 | ACTIVE, EXPIRED, SUSPENDED and REVOKED; 2 expire within 30 days |

Fees are realistic examples for this project, not official government rates.

---

7. Example queries and output

Applications by status (GROUP BY):
```sql
SELECT status, COUNT(*) AS total FROM applications GROUP BY status ORDER BY total DESC;
```
```
    status    | total
--------------+-------
 ISSUED       |    23
 UNDER_REVIEW |     4
 SUBMITTED    |     4
 REJECTED     |     3
 APPROVED     |     3
 CANCELLED    |     1
```

pplications waiting for a decision (view):
```sql
SELECT application_number, applicant_name, permit_type, status, is_paid
FROM vw_application_details WHERE status = 'UNDER_REVIEW';
```
```
 application_number |               applicant_name               |          permit_type          |    status    | is_paid
--------------------+--------------------------------------------+-------------------------------+--------------+---------
 APP-2026-0019      | Adama Fofanah                              | Residential Building Permit   | UNDER_REVIEW | t
 APP-2026-0020      | Kadiatu Bah                                | Class B Driving Licence (Car) | UNDER_REVIEW | t
 APP-2026-0021      | Ramatu Samura                              | Small Business Licence        | UNDER_REVIEW | t
 APP-2026-0022      | Kenema Valley Hardware & Building Supplies | Large Enterprise Licence      | UNDER_REVIEW | f
```

Money collected in Freetown (view):
```sql
SELECT * FROM vw_revenue_summary WHERE office_name LIKE 'Freetown%';
```
```
            office_name            | category | payments_received | total_sle
-----------------------------------+----------+-------------------+-----------
 Freetown Central Licensing Office | BUILDING |                 4 |  20000.00
 Freetown Central Licensing Office | BUSINESS |                 5 |   6500.00
 Freetown Central Licensing Office | DRIVING  |                 4 |   1350.00
```

Issue a permit (stored procedure):
```sql
CALL sp_issue_permit(28, 1, NULL);     -- returns the new permit number, e.g. BP-2026-00003
```



8. Testing results

`04_demo_and_tests.sql` was run on a fresh database. The full output is in [`docs/test_results.txt`](docs/test_results.txt).

| Section | What was tested | Result |
|---|---|---|
| A | SELECT, 3-table JOIN, GROUP BY, HAVING, subquery | Correct results |
| B | All views | Correct results |
| C | All functions | Correct values |
| D | Full life cycle: register → apply → review → pay → approve → issue → history → renew → delete | Permit issued with automatic expiry; 4 history rows written by the trigger; expired permit renewed |
| E | 18 business-rule and role tests (see below) | 18 / 18 blocked as expected, 0 errors |
| H | Unique features: permissions, verification, late fee, audit trail, processing times | Correct results |
| F | `SAVEPOINT` / `ROLLBACK`; a failed renewal saves nothing | Data restored; nothing half-saved |
| G | `EXPLAIN` | Index Scan used for NIN search and for the partial index |

| # | Invalid action attempted | Blocked by |
|---|---|---|
| E1 | Issue a permit for an application that is not approved | `sp_issue_permit` |
| E2 | A business applies for a driving licence | `trg_check_eligibility` |
| E3 | A 15-year-old applies for a Class B licence | `trg_check_eligibility` |
| E4 | Change an ISSUED application back to SUBMITTED | `trg_check_status_change` |
| E5 | Start review with no officer assigned | `trg_check_status_change` |
| E6 | Renew a REVOKED permit | `sp_renew_permit` |
| E7 | Register a duplicate NIN | `UNIQUE` constraint |
| E8 | Record a payment of zero | `CHECK (amount > 0)` |
| E9 | Pay for a REJECTED application | `trg_check_payment` |
| E10 | Assign an inactive officer | `trg_check_status_change` |
| E11 | Assign an officer from another office | `trg_check_status_change` |
| E12 | Make a REVOKED permit ACTIVE again | `trg_check_permit_status` |
| E13 | Re-activate an EXPIRED permit without renewing it | `trg_check_permit_status` |
| E14 | A reviewer issues a permit | `sp_issue_permit` (role check) |
| E15 | A supervisor from another office issues a permit | `sp_issue_permit` (office check) |
| E16 | Logged in as a reviewer, approve an application | `trg_check_status_change` (role check) |
| E17 | Logged in as a reviewer, assign an application to someone else | `trg_check_status_change` (role check) |
| E18 | Logged in as a supervisor, revoke a permit | `trg_check_permit_status` (role check) |


9. Roles and security in the database

| Table / object | Purpose |

| `role_permissions` (role, permission) | 44 rows: Reviewer 7, Supervisor 15, Admin 22 permissions |
| `officers.password_hash` | PBKDF2-SHA256 hash; the real password is never stored |
| `set_config('app.officer_id', …)` | Run by the app at login so the database knows who is working |
| `fn_has_permission()` | Used in `sp_issue_permit`, `sp_renew_permit` and the status triggers |
| `audit_log` + `trg_fn_audit` | Automatic record of every change, with the officer's id |

Role checks inside triggers only run when the app has set the logged-in officer. Running SQL directly in pgAdmin, as the database owner, still works for administration and testing.

10. How the database supports the OOP application

The PyQt6 application (PROG211) connects with psycopg2 and never builds SQL from user input; it always uses `%s` parameters.

| App screen | Tables | Database objects used |

| Login | `officers` | – |
| Dashboard | all | `vw_officer_workload`, `vw_permit_register` |
| Applicants | `applicants`, `individual_applicants`, `business_applicants` | `sp_register_individual`, `sp_register_business` |
| Applications | `applications`, `application_status_history`, `permits` | `fn_next_application_number`, all 3 application triggers; Issue permit calls `sp_issue_permit` (which uses `fn_is_paid`, `fn_next_permit_number` and `trg_set_permit_expiry`) |
| Payments | `payments` | `trg_check_payment` |
| Permits | `permits`, `permit_renewals`, `payments` | `sp_renew_permit`, `fn_mark_expired_permits`, `trg_check_permit_status`, `vw_permit_register` |
| Login & Officers | `officers`, `role_permissions`, `audit_log` | `set_config('app.officer_id')` at login, `fn_has_permission`, audit triggers |
| Verify Permit | `permits` | `fn_verify_permit` |
| Audit Log | `audit_log` | written by `trg_fn_audit` |

To watch the app's changes, arrive, open `05_watch_changes.sql`, use the app, then highlight a query and press F5.


11. Troubleshooting

| Problem | Cause | Fix |

| `unterminated dollar-quoted string` | Only part of a procedure was run | Open the whole file and use Execute script (F5) with nothing highlighted |
| `duplicate key value violates unique constraint "applicants_pkey"` | The ID counters were not reset after loading sample data | Run the `setval(...)` block at the end of `02_sample_data.sql` again |
| `trigger "..." already exists` | File 03 was run twice | Run 01 → 02 → 03 again |
| Times are a few hours wrong | Server time zone | `ALTER DATABASE permit_system_db SET timezone TO 'Africa/Freetown';` |

-

12. Licence

Released under the MIT Licence (see [`LICENSE`](LICENSE)). All sample people and businesses are fictional.

