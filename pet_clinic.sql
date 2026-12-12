-- ============================================================
-- PET CLINIC SQL PROJECT (single file)
-- Run (SQLite): sqlite3 clinic.db < pet_clinic_project.sql
-- Sections: 1) Schema  2) Sample data  3) Queries
-- ============================================================

-- ======================== 1. SCHEMA ========================
-- Pet Clinic: schema (SQLite / PostgreSQL friendly)
PRAGMA foreign_keys = ON;

DROP VIEW  IF EXISTS v_visit_bills;
DROP TABLE IF EXISTS vaccinations;
DROP TABLE IF EXISTS visit_services;
DROP TABLE IF EXISTS visits;
DROP TABLE IF EXISTS services;
DROP TABLE IF EXISTS vets;
DROP TABLE IF EXISTS pets;
DROP TABLE IF EXISTS owners;

CREATE TABLE owners (
  owner_id INTEGER PRIMARY KEY,
  name     TEXT NOT NULL,
  phone    TEXT,
  email    TEXT UNIQUE
);

CREATE TABLE pets (
  pet_id     INTEGER PRIMARY KEY,
  owner_id   INTEGER NOT NULL REFERENCES owners(owner_id),
  name       TEXT NOT NULL,
  species    TEXT NOT NULL CHECK (species IN ('dog','cat','rabbit','bird','other')),
  breed      TEXT,
  birth_date DATE,
  weight_kg  NUMERIC CHECK (weight_kg > 0)
);

CREATE TABLE vets (
  vet_id    INTEGER PRIMARY KEY,
  name      TEXT NOT NULL,
  specialty TEXT
);

CREATE TABLE services (
  service_id INTEGER PRIMARY KEY,
  name       TEXT NOT NULL UNIQUE,
  price      NUMERIC NOT NULL CHECK (price >= 0)
);

CREATE TABLE visits (
  visit_id   INTEGER PRIMARY KEY,
  pet_id     INTEGER NOT NULL REFERENCES pets(pet_id),
  vet_id     INTEGER NOT NULL REFERENCES vets(vet_id),
  visit_date DATE NOT NULL,
  reason     TEXT NOT NULL,
  notes      TEXT
);

CREATE TABLE visit_services (
  visit_id   INTEGER NOT NULL REFERENCES visits(visit_id),
  service_id INTEGER NOT NULL REFERENCES services(service_id),
  quantity   INTEGER NOT NULL DEFAULT 1 CHECK (quantity > 0),
  PRIMARY KEY (visit_id, service_id)
);

CREATE TABLE vaccinations (
  vaccination_id INTEGER PRIMARY KEY,
  pet_id         INTEGER NOT NULL REFERENCES pets(pet_id),
  vaccine        TEXT NOT NULL,
  given_on       DATE NOT NULL,
  next_due       DATE
);

CREATE INDEX idx_pets_owner   ON pets(owner_id);
CREATE INDEX idx_visits_pet   ON visits(pet_id);
CREATE INDEX idx_visits_vet   ON visits(vet_id);
CREATE INDEX idx_vacc_due     ON vaccinations(next_due);

CREATE VIEW v_visit_bills AS
SELECT v.visit_id, v.pet_id, v.vet_id, v.visit_date,
       SUM(vs.quantity * s.price) AS total
FROM visits v
JOIN visit_services vs ON vs.visit_id = v.visit_id
JOIN services s        ON s.service_id = vs.service_id
GROUP BY v.visit_id, v.pet_id, v.vet_id, v.visit_date;

-- ====================== 2. SAMPLE DATA =====================
INSERT INTO owners VALUES
 (1,'Maria Lopez','555-0101','maria@example.com'),
 (2,'James Chen','555-0102','james@example.com'),
 (3,'Sara Ahmed','555-0103','sara@example.com'),
 (4,'Tom Becker','555-0104','tom@example.com');

INSERT INTO pets VALUES
 (1,1,'Luna','dog','Labrador','2020-04-12',28.5),
 (2,1,'Milo','cat','Tabby','2021-08-03',4.6),
 (3,2,'Bruno','dog','Beagle','2018-01-20',11.2),
 (4,3,'Coco','rabbit','Holland Lop','2023-02-14',1.8),
 (5,3,'Kiwi','bird','Cockatiel','2022-06-30',0.1),
 (6,4,'Shadow','cat','Black Domestic','2015-11-05',5.3);

INSERT INTO vets VALUES
 (1,'Dr. Emily Park','General'),
 (2,'Dr. Raj Singh','Surgery'),
 (3,'Dr. Hannah Weiss','Dentistry');

INSERT INTO services VALUES
 (1,'Checkup',45.00),
 (2,'Vaccination',30.00),
 (3,'Dental Cleaning',120.00),
 (4,'X-Ray',85.00),
 (5,'Surgery',450.00),
 (6,'Microchip',40.00);

INSERT INTO visits VALUES
 (1,1,1,'2026-01-10','Annual checkup',NULL),
 (2,2,1,'2026-01-10','Annual checkup','Slightly overweight'),
 (3,3,3,'2026-02-03','Bad breath','Dental disease, grade 2'),
 (4,4,1,'2026-02-20','Not eating','Mild GI upset'),
 (5,6,2,'2026-03-05','Limping','Fracture, surgery done'),
 (6,1,1,'2026-03-28','Vaccination booster',NULL),
 (7,3,1,'2026-04-12','Checkup',NULL);

INSERT INTO visit_services VALUES
 (1,1,1),(1,2,1),
 (2,1,1),(2,2,1),
 (3,1,1),(3,3,1),
 (4,1,1),
 (5,1,1),(5,4,1),(5,5,1),
 (6,2,1),
 (7,1,1);

INSERT INTO vaccinations VALUES
 (1,1,'Rabies','2026-01-10','2027-01-10'),
 (2,2,'FVRCP','2026-01-10','2027-01-10'),
 (3,1,'DHPP','2026-03-28','2027-03-28'),
 (4,3,'Rabies','2025-04-12','2026-04-12'),
 (5,6,'Rabies','2025-03-01','2026-03-01'),
 (6,4,'Myxomatosis','2025-12-01','2026-06-01');

-- ======================== 3. QUERIES =======================
-- 1. Pets with owner and age in years
SELECT p.name AS pet, p.species, o.name AS owner,
       ROUND((julianday('2026-12-11') - julianday(p.birth_date)) / 365.25, 1) AS age_years
FROM pets p JOIN owners o USING (owner_id)
ORDER BY age_years DESC;
-- Postgres: DATE_PART('year', AGE(birth_date))

-- 2. Overdue vaccinations
SELECT p.name AS pet, o.name AS owner, o.phone, v.vaccine, v.next_due
FROM vaccinations v
JOIN pets p   ON p.pet_id = v.pet_id
JOIN owners o ON o.owner_id = p.owner_id
WHERE v.next_due < '2026-12-11'
  AND NOT EXISTS (   -- no newer shot of the same vaccine
    SELECT 1 FROM vaccinations v2
    WHERE v2.pet_id = v.pet_id AND v2.vaccine = v.vaccine AND v2.given_on > v.given_on)
ORDER BY v.next_due;

-- 3. Revenue per vet
SELECT vt.name AS vet, COUNT(*) AS visits, ROUND(SUM(b.total),2) AS revenue
FROM v_visit_bills b JOIN vets vt USING (vet_id)
GROUP BY vt.vet_id, vt.name
ORDER BY revenue DESC;

-- 4. Most popular services
SELECT s.name, SUM(vs.quantity) AS times_used,
       SUM(vs.quantity * s.price) AS revenue
FROM visit_services vs JOIN services s USING (service_id)
GROUP BY s.service_id, s.name
ORDER BY times_used DESC, revenue DESC;

-- 5. Total spent per owner
SELECT o.name AS owner, COUNT(DISTINCT p.pet_id) AS pets,
       ROUND(COALESCE(SUM(b.total),0),2) AS spent
FROM owners o
JOIN pets p ON p.owner_id = o.owner_id
LEFT JOIN v_visit_bills b ON b.pet_id = p.pet_id
GROUP BY o.owner_id, o.name
ORDER BY spent DESC;

-- 6. Pets that haven't visited in 90+ days (as of 2026-12-11)
SELECT p.name, p.species, MAX(v.visit_date) AS last_visit
FROM pets p LEFT JOIN visits v USING (pet_id)
GROUP BY p.pet_id, p.name, p.species
HAVING last_visit IS NULL OR julianday('2026-12-11') - julianday(last_visit) > 90
ORDER BY last_visit;

-- 7. Visit history with running count per pet (window function)
SELECT p.name AS pet, v.visit_date, v.reason,
       ROW_NUMBER() OVER (PARTITION BY v.pet_id ORDER BY v.visit_date) AS visit_no
FROM visits v JOIN pets p USING (pet_id)
ORDER BY p.name, v.visit_date;
