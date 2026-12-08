/* ----------------------------------------------------------------------------
   Pregunta 1. ¿Cuál es el costo total de atención por especialidad, ciudad
               y mes?
   Control   : 48 filas; la suma del costo total es 99128.05.
               Valores más altos: 2023-02 Traumatología Ambato 16001.00;
               2023-02 Traumatología Quito 11140.00;
               2023-02 Traumatología Cuenca 9820.00;
               2023-01 Oncología Loja 8920.00.
   ---------------------------------------------------------------------------- */
-- Pregunta 1: costo total por especialidad, ciudad y mes
SELECT specialty        AS especialidad,
       city             AS ciudad,
       year_month       AS mes,
       SUM(costo_total) AS costo_total
FROM mv_cubo_salud
GROUP BY specialty, city, year_month
ORDER BY year_month, specialty, city;


/* ----------------------------------------------------------------------------
   Pregunta 2. ¿Qué ciudad o ciudades tuvieron el mayor número de emergencias
               por mes y género?
   Detalle   : RANK() ordena las ciudades dentro de cada mes y género; con
               empate ambas quedan en la posición 1 (por eso no se usa
               LIMIT 1). HAVING > 0 evita nombrar ganadora a una ciudad sin
               emergencias.
   Control   : 7 filas:
               2023-01 F Guayaquil 3 | 2023-01 M Loja 3
               2023-02 F Ambato 3 y Quito 3 (empate) | 2023-02 M Quito 5
               2023-03 F Quito 1 | 2023-03 M Ambato 1
   ---------------------------------------------------------------------------- */
--Pregunta 2: ciudad con más emergencias por mes y género
SELECT year_month        AS mes,
       gender            AS genero,
       city              AS ciudad,
       total_emergencias
FROM (
    SELECT year_month,
           gender,
           city,
           SUM(total_emergencias) AS total_emergencias,
           RANK() OVER (PARTITION BY year_month, gender
                        ORDER BY SUM(total_emergencias) DESC) AS posicion
    FROM mv_cubo_salud
    GROUP BY year_month, gender, city
    HAVING SUM(total_emergencias) > 0
) t
WHERE posicion = 1
ORDER BY year_month, gender, city;


/* ----------------------------------------------------------------------------
   Pregunta 3. Por diagnóstico y tipo de seguro, ¿cuál es el costo promedio
               por visita y en qué ciudad o ciudades es más alto?
   Detalle   : "general" calcula el promedio real por diagnóstico y seguro
               (suma de costos entre suma de visitas). "por_ciudad" calcula
               el mismo promedio por ciudad y lo ordena con RANK(); posicion
               = 1 deja la ciudad (o ciudades, si hay empate) más alta.
   Control   : 24 filas (23 combinaciones de diagnóstico y seguro; la
               combinación Embarazo / Privado aparece dos veces por empate
               entre Ambato y Loja, ambas con 218.00).
   Nota      : en 16 de las 24 filas la ciudad más alta se basa en una sola
               visita.
   ---------------------------------------------------------------------------- */
-- Pregunta 3: costo promedio por diagnóstico y seguro, y ciudad más alta
WITH general AS (
    SELECT diagnosis_group,
           insurance_type,
           SUM(costo_total) / SUM(total_visitas) AS costo_promedio_visita
    FROM mv_cubo_salud
    GROUP BY diagnosis_group, insurance_type
),
por_ciudad AS (
    SELECT diagnosis_group,
           insurance_type,
           city,
           SUM(costo_total) / SUM(total_visitas) AS promedio_ciudad,
           RANK() OVER (PARTITION BY diagnosis_group, insurance_type
                        ORDER BY SUM(costo_total) / SUM(total_visitas) DESC) AS posicion
    FROM mv_cubo_salud
    GROUP BY diagnosis_group, insurance_type, city
)
SELECT g.diagnosis_group                    AS diagnostico,
       g.insurance_type                     AS seguro,
       ROUND(g.costo_promedio_visita, 2)    AS costo_promedio_visita,
       p.city                               AS ciudad_mas_alta,
       ROUND(p.promedio_ciudad, 2)          AS promedio_en_esa_ciudad
FROM general g
JOIN por_ciudad p
  ON g.diagnosis_group = p.diagnosis_group
 AND g.insurance_type  = p.insurance_type
WHERE p.posicion = 1
ORDER BY g.diagnosis_group, g.insurance_type, p.city;
