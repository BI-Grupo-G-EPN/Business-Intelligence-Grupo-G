-- dim_date: calendario completo de 2023
INSERT INTO dim_date (date_key, full_date, year, month, month_name, year_month)
SELECT to_char(d, 'YYYYMMDD')::INT,
       d::DATE,
       EXTRACT(YEAR FROM d)::INT,
       EXTRACT(MONTH FROM d)::INT,
       (ARRAY['Enero','Febrero','Marzo','Abril','Mayo','Junio','Julio','Agosto',
              'Septiembre','Octubre','Noviembre','Diciembre'])[EXTRACT(MONTH FROM d)::INT],
       to_char(d, 'YYYY-MM')
FROM generate_series('2023-01-01'::DATE, '2023-12-31'::DATE, '1 day') AS d;

SELECT COUNT(*) AS dias_dim_date FROM dim_date;
