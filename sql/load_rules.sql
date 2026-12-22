-- Run this file in the Databricks SQL editor after terraform apply of infra/databricks.
-- Set your own domain and catalog in the first two statements.
-- Rules are data owned by the business: change them here, never in Terraform.
DECLARE OR REPLACE VARIABLE upn_domain STRING DEFAULT 'yourtenant.onmicrosoft.com';
USE CATALOG your_catalog;
USE SCHEMA dbx_lab;

INSERT OVERWRITE sales VALUES
  ('Alpha', DATE'2026-10-01', 1000.00, 210.00),
  ('Alpha', DATE'2026-11-01', 1200.00, 260.00),
  ('Beta', DATE'2026-10-01', 800.00, 120.00),
  ('Beta', DATE'2026-11-01', 950.00, 150.00),
  ('Gamma', DATE'2026-11-01', 400.00, 40.00);

-- Customer Service sees revenue only. Controlling sees revenue and margin.
INSERT OVERWRITE rule_group_report VALUES
  ('dbx-lab-customer-service', 'sales_overview', 'revenue'),
  ('dbx-lab-controlling', 'sales_overview', 'revenue'),
  ('dbx-lab-controlling', 'margin', 'revenue'),
  ('dbx-lab-controlling', 'margin', 'margin');

-- A person sees only the companies listed here. Nobody is listed for Gamma.
INSERT OVERWRITE rule_person_company VALUES
  (concat('dbx-lab-anna@', upn_domain), 'Alpha'),
  (concat('dbx-lab-ben@', upn_domain), 'Beta'),
  (concat('dbx-lab-kira@', upn_domain), 'Alpha'),
  (concat('dbx-lab-carla@', upn_domain), 'Alpha'),
  (concat('dbx-lab-carla@', upn_domain), 'Beta');
