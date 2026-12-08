/* ----------------------------------------------------------------------------
   SECCIÓN 1. Validación del staging (después de t01_carga_staging)
   Control: 100 filas, 100 visitas, costo total 99128.05,
            primera fecha 2023-01-05 y última 2023-03-03.
            El costo total confirma que los decimales se leyeron bien.
   ---------------------------------------------------------------------------- */
SELECT COUNT(*) AS filas,
       COUNT(DISTINCT visit_id) AS visitas,
       SUM(total_cost) AS costo_total,
       MIN(visit_date) AS primera,
       MAX(visit_date) AS ultima
FROM stg_salud;


/* ----------------------------------------------------------------------------
   SECCIÓN 2. Validación de las dimensiones (después de t02_dimensiones)
   Control: dim_city 5, dim_specialty 6, dim_diagnosis 7, dim_insurance 4,
            dim_department 5, dim_procedure 5, dim_patient 7.
            dim_patient tiene 7 y no 8 combinaciones porque no existe el
            grupo M / 0-17 en los datos.
   ---------------------------------------------------------------------------- */
SELECT 'dim_city' AS tabla, COUNT(*) AS filas FROM dim_city
UNION ALL SELECT 'dim_specialty',  COUNT(*) FROM dim_specialty
UNION ALL SELECT 'dim_diagnosis',  COUNT(*) FROM dim_diagnosis
UNION ALL SELECT 'dim_insurance',  COUNT(*) FROM dim_insurance
UNION ALL SELECT 'dim_department', COUNT(*) FROM dim_department
UNION ALL SELECT 'dim_procedure',  COUNT(*) FROM dim_procedure
UNION ALL SELECT 'dim_patient',    COUNT(*) FROM dim_patient;

-- Control: patient_key de 1 a 7 (F: 0-17, 18-39, 40-59, 60+; M: 18-39, 40-59, 60+)
SELECT * FROM dim_patient ORDER BY patient_key;


/* ----------------------------------------------------------------------------
   SECCIÓN 3. Validación de la tabla de hechos (después de t03_hechos)
   ---------------------------------------------------------------------------- */

-- Control: 100 visitas, costo_total 99128.05, costo_medicinas 4405.20,
--          costo_procedimientos 94722.85, 39 emergencias y 162 días de estancia.
SELECT COUNT(*)                  AS visitas,
       SUM(total_cost)           AS costo_total,
       SUM(cost_medicine)        AS costo_medicinas,
       SUM(cost_procedure)       AS costo_procedimientos,
       SUM(is_emergency)         AS emergencias,
       SUM(length_of_stay_days)  AS dias_estancia
FROM fact_visits;

-- Control por ciudad (visitas / costo / emergencias):
--   Ambato 19 / 27531.00 / 10      Cuenca 20 / 18563.00 / 6
--   Guayaquil 20 / 13341.05 / 8    Loja 20 / 15848.00 / 4
--   Quito 21 / 23845.00 / 11
SELECT c.city,
       COUNT(*)           AS visitas,
       SUM(f.total_cost)  AS costo_total,
       SUM(f.is_emergency) AS emergencias
FROM fact_visits f
JOIN dim_city c ON f.city_key = c.city_key
GROUP BY c.city
ORDER BY c.city;

-- Integridad: une las 8 dimensiones a la vez. Control: 100 (ninguna visita
-- quedó sin dimensión).
SELECT COUNT(*) AS visitas_con_todas_las_dimensiones
FROM fact_visits f
JOIN dim_date       d  ON f.date_key       = d.date_key
JOIN dim_city       c  ON f.city_key       = c.city_key
JOIN dim_specialty  sp ON f.specialty_key  = sp.specialty_key
JOIN dim_diagnosis  dg ON f.diagnosis_key  = dg.diagnosis_key
JOIN dim_insurance  i  ON f.insurance_key  = i.insurance_key
JOIN dim_department de ON f.department_key = de.department_key
JOIN dim_procedure  p  ON f.procedure_key  = p.procedure_key
JOIN dim_patient    pa ON f.patient_key    = pa.patient_key;
