DROP TABLE IF EXISTS fact_visits;
DROP TABLE IF EXISTS dim_date;
DROP TABLE IF EXISTS dim_city;
DROP TABLE IF EXISTS dim_specialty;
DROP TABLE IF EXISTS dim_diagnosis;
DROP TABLE IF EXISTS dim_insurance;
DROP TABLE IF EXISTS dim_patient;
DROP TABLE IF EXISTS dim_department;
DROP TABLE IF EXISTS dim_procedure;
DROP TABLE IF EXISTS stg_salud;

-- Staging: copia fiel del CSV (mismo orden de columnas)
CREATE TABLE stg_salud (
    visit_id             INT,
    visit_date           DATE,
    patient_id           INT,
    patient_age          INT,
    patient_gender       VARCHAR(1),
    city                 VARCHAR(30),
    hospital_department  VARCHAR(40),
    doctor_id            INT,
    specialty            VARCHAR(40),
    diagnosis_group      VARCHAR(40),
    procedure_type       VARCHAR(40),
    insurance_type       VARCHAR(20),
    is_emergency         INT,
    length_of_stay_days  INT,
    cost_medicine        NUMERIC(12,2),
    cost_procedure       NUMERIC(12,2),
    total_cost           NUMERIC(12,2),
    outcome              VARCHAR(20)
);

-- Dimensiones
CREATE TABLE dim_date (
    date_key    INT PRIMARY KEY,
    full_date   DATE NOT NULL UNIQUE,
    year        INT NOT NULL,
    month       INT NOT NULL,
    month_name  VARCHAR(15) NOT NULL,
    year_month  CHAR(7) NOT NULL
);

CREATE TABLE dim_city (
    city_key  SERIAL PRIMARY KEY,
    city      VARCHAR(30) NOT NULL UNIQUE
);

CREATE TABLE dim_specialty (
    specialty_key  SERIAL PRIMARY KEY,
    specialty      VARCHAR(40) NOT NULL UNIQUE
);

CREATE TABLE dim_diagnosis (
    diagnosis_key    SERIAL PRIMARY KEY,
    diagnosis_group  VARCHAR(40) NOT NULL UNIQUE
);

CREATE TABLE dim_insurance (
    insurance_key   SERIAL PRIMARY KEY,
    insurance_type  VARCHAR(20) NOT NULL UNIQUE
);

CREATE TABLE dim_department (
    department_key       SERIAL PRIMARY KEY,
    hospital_department  VARCHAR(40) NOT NULL UNIQUE
);

CREATE TABLE dim_procedure (
    procedure_key   SERIAL PRIMARY KEY,
    procedure_type  VARCHAR(40) NOT NULL UNIQUE
);

-- Perfil de paciente: combinación de género y grupo de edad
CREATE TABLE dim_patient (
    patient_key  SERIAL PRIMARY KEY,
    gender       VARCHAR(1) NOT NULL,
    age_group    VARCHAR(10) NOT NULL,
    UNIQUE (gender, age_group)
);

-- Tabla de hechos
CREATE TABLE fact_visits (
    visit_id             INT PRIMARY KEY,
    date_key             INT NOT NULL REFERENCES dim_date (date_key),
    city_key             INT NOT NULL REFERENCES dim_city (city_key),
    specialty_key        INT NOT NULL REFERENCES dim_specialty (specialty_key),
    diagnosis_key        INT NOT NULL REFERENCES dim_diagnosis (diagnosis_key),
    insurance_key        INT NOT NULL REFERENCES dim_insurance (insurance_key),
    department_key       INT NOT NULL REFERENCES dim_department (department_key),
    procedure_key        INT NOT NULL REFERENCES dim_procedure (procedure_key),
    patient_key          INT NOT NULL REFERENCES dim_patient (patient_key),
    patient_id           INT NOT NULL,
    doctor_id            INT NOT NULL,
    outcome              VARCHAR(20) NOT NULL,
    is_emergency         INT NOT NULL,
    length_of_stay_days  INT NOT NULL,
    cost_medicine        NUMERIC(12,2) NOT NULL,
    cost_procedure       NUMERIC(12,2) NOT NULL,
    total_cost           NUMERIC(12,2) NOT NULL
);
