DROP MATERIALIZED VIEW IF EXISTS mv_cubo_salud;

CREATE MATERIALIZED VIEW mv_cubo_salud AS
SELECT d.year_month,
       c.city,
       sp.specialty,
       dg.diagnosis_group,
       i.insurance_type,
       pa.gender,
       COUNT(*)            AS total_visitas,
       SUM(f.is_emergency) AS total_emergencias,
       SUM(f.total_cost)   AS costo_total
FROM fact_visits f
JOIN dim_date       d  ON f.date_key      = d.date_key
JOIN dim_city       c  ON f.city_key      = c.city_key
JOIN dim_specialty  sp ON f.specialty_key = sp.specialty_key
JOIN dim_diagnosis  dg ON f.diagnosis_key = dg.diagnosis_key
JOIN dim_insurance  i  ON f.insurance_key = i.insurance_key
JOIN dim_patient    pa ON f.patient_key   = pa.patient_key
GROUP BY d.year_month, c.city, sp.specialty, dg.diagnosis_group,
         i.insurance_type, pa.gender
WITH DATA;

CREATE UNIQUE INDEX ux_mv_cubo_salud
    ON mv_cubo_salud (year_month, city, specialty, diagnosis_group, insurance_type, gender);


/* ----------------------------------------------------------------------------
   Verificación del cubo
   ---------------------------------------------------------------------------- */

-- Control: 89 filas, 100 visitas, 39 emergencias y costo_total 99128.05.
-- Los tres totales deben coincidir con los de fact_visits.
SELECT COUNT(*)               AS filas,
       SUM(total_visitas)     AS visitas,
       SUM(total_emergencias) AS emergencias,
       SUM(costo_total)       AS costo_total
FROM mv_cubo_salud;

-- Control: meses 3, ciudades 5, especialidades 6, diagnósticos 7,
--          seguros 4, géneros 2.
SELECT COUNT(DISTINCT year_month)      AS meses,
       COUNT(DISTINCT city)            AS ciudades,
       COUNT(DISTINCT specialty)       AS especialidades,
       COUNT(DISTINCT diagnosis_group) AS diagnosticos,
       COUNT(DISTINCT insurance_type)  AS seguros,
       COUNT(DISTINCT gender)          AS generos
FROM mv_cubo_salud;

-- Muestra del cubo: se lee sin claves ni JOIN.
SELECT * FROM mv_cubo_salud
ORDER BY year_month, city, specialty
LIMIT 10;

-- Control: ispopulated = true (la vista guarda datos).
SELECT matviewname, ispopulated
FROM pg_matviews
WHERE matviewname = 'mv_cubo_salud';

-- Actualizar el cubo (ejecutar después de cada recarga de fact_visits).
REFRESH MATERIALIZED VIEW mv_cubo_salud;
