<p align="center">
  <img src="https://raw.githubusercontent.com/fernygeek/Business-Intelligence-Grupo-G/main/logos/EscudoEPN.png" alt="Logo EPN" width="150">&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;<img src="https://raw.githubusercontent.com/fernygeek/Business-Intelligence-Grupo-G/main/logos/logoFIS.png" alt="Logo FIS" width="200">
</p>


<div align="center">

<h3>Escuela Politécnica Nacional</h3>
<h4>Facultad de Ingeniería de Sistemas</h4>
<h5>Business Intelligence GR2SW</h5>

</div>

<hr>

**Integrantes Grupo G**

- Erick Caicedo
- Nahomy Llumiquinga
- Jhonny Moreira
- Fernanda Rueda

**Docente:** PhD. Diana Martínez

**Fecha de entrega:** 8 de diciembre de 2026

<h3 align="center">
Tarea MOLAP: Modelo estrella, proceso ETL en Pentaho y vista materializada en PostgreSQL
</h3>

## Índice

- [1. Introducción](#1-introducción)
- [2. Objetivos](#2-objetivos)
  - [2.1. Objetivo general](#21-objetivo-general)
  - [2.2. Objetivos específicos](#22-objetivos-específicos)
- [3. Herramientas y fuentes](#3-herramientas-y-fuentes)
- [4. Desarrollo](#4-desarrollo)
  - [4.1. Análisis del dataset y diseño del modelo estrella](#41-análisis-del-dataset-y-diseño-del-modelo-estrella)
  - [4.2. Creación de la base de datos y del modelo (DDL)](#42-creación-de-la-base-de-datos-y-del-modelo-ddl)
  - [4.3. ETL 1: carga del staging (t01\_carga\_staging)](#43-etl-1-carga-del-staging-t01_carga_staging)
  - [4.4. ETL 2: carga de las dimensiones (t02\_dimensiones)](#44-etl-2-carga-de-las-dimensiones-t02_dimensiones)
  - [4.5. ETL 3: carga de la tabla de hechos (t03\_hechos)](#45-etl-3-carga-de-la-tabla-de-hechos-t03_hechos)
  - [4.6. Verificación de la carga](#46-verificación-de-la-carga)
  - [4.7. Vista materializada (cubo MOLAP)](#47-vista-materializada-cubo-molap)
  - [4.8. Consultas MOLAP](#48-consultas-molap)
- [5. Validación y evidencias](#5-validación-y-evidencias)
  - [5.1. Tabla de evidencias por actividad](#51-tabla-de-evidencias-por-actividad)
  - [5.2. Criterios de calidad](#52-criterios-de-calidad)
- [6. Conclusiones](#6-conclusiones)
- [7. Referencias bibliográficas](#7-referencias-bibliográficas)
- [8. Declaración de uso de la IA](#8-declaración-de-uso-de-la-ia)

<hr>

# 1. Introducción
El procesamiento analítico multidimensional (OLAP) permite responder preguntas de negocio sobre grandes volúmenes de datos organizados por dimensiones como tiempo, lugar o categoría. En su variante MOLAP, las agregaciones se calculan y almacenan de antemano en una estructura multidimensional, de modo que las consultas leen resultados ya sumados en lugar de recorrer todos los registros detallados.

El presente informe documenta la construcción de un cubo MOLAP para el análisis de visitas hospitalarias. A partir de un archivo CSV con 100 visitas se diseñó un modelo estrella, se implementó el proceso ETL (Extracción, Transformación y Carga) con Pentaho Data Integration sobre PostgreSQL, se materializó el cubo mediante una vista materializada y se respondieron tres preguntas de negocio sobre costos y emergencias.

# 2. Objetivos

## 2.1. Objetivo general
Implementar un modelo estrella y un cubo MOLAP para el análisis de visitas hospitalarias, cargando los datos mediante un proceso ETL en Pentaho Data Integration y consultándolos desde una vista materializada en PostgreSQL.

## 2.2. Objetivos específicos
- Analizar el dataset de visitas hospitalarias, identificar sus problemas de calidad y diseñar un modelo estrella con su granularidad, dimensiones y medidas.
- Construir en Pentaho tres transformaciones ETL: carga del staging, carga de las dimensiones y carga de la tabla de hechos mediante búsquedas de claves sustitutas.
- Crear una vista materializada que pre-agregue los datos y que funcione como cubo MOLAP.
- Resolver, a partir del cubo, tres preguntas de negocio sobre costo de atención, emergencias y costo promedio por visita.

# 3. Herramientas y fuentes
Para el desarrollo y la validación de la práctica se configuró un entorno local (localhost) con los siguientes recursos:

- **Gestor de Base de Datos Relacional (RDBMS):** PostgreSQL (versión 18) [1], como motor de almacenamiento del modelo. Se administró con pgAdmin 4, donde se ejecutaron los scripts DDL (creación de tablas) y DML (carga de la dimensión fecha, validaciones, vista materializada y consultas).
- **Herramienta de integración de datos (ETL):** Pentaho Data Integration (PDI), versión 10.2, operado a través de su cliente gráfico Spoon [2]. Se configuró una conexión nativa mediante el controlador JDBC para comunicarse con PostgreSQL, y se utilizaron los pasos *CSV file input*, *Table input*, *Database lookup*, *Select values* y *Table output*.
- **Fuente de datos:** `salud.csv`, con 100 visitas hospitalarias y 18 columnas, delimitador coma y codificación UTF-8, correspondientes a visitas del 5 de enero al 3 de marzo de 2023 en cinco ciudades de Ecuador [3].
- **Entorno de ejecución y conectividad:** equipo de escritorio con PostgreSQL ejecutándose localmente en el puerto por defecto (5432), en la base de datos `SaludDW`.

**Archivos entregables del repositorio:**

- Scripts SQL numerados en orden de ejecución: [carpeta `sql/`](sql/)
- Transformaciones de Pentaho y archivo de datos: [carpeta `pentaho/`](pentaho/). El archivo `salud.csv` debe permanecer en la misma carpeta que los archivos `.ktr`, porque el paso *CSV file input* lo busca en el directorio de la transformación.

# 4. Desarrollo
El desarrollo se dividió en el diseño del modelo, la creación de la base de datos, tres transformaciones ETL en Pentaho, la creación del cubo y la resolución de las consultas. Cada paso se respalda con capturas numeradas como figuras.

## 4.1. Análisis del dataset y diseño del modelo estrella
`salud.csv` contiene 100 registros y 18 columnas, sin valores nulos. Se verificó que `total_cost` es igual a `cost_medicine + cost_procedure` en las 100 filas y que cada `visit_id` es único. El análisis reveló dos problemas de calidad en los identificadores:

- **`patient_id`:** 3 de 97 pacientes aparecen con edad, género o ciudad distintos según la visita.
- **`doctor_id`:** 20 de 51 médicos aparecen con más de una especialidad.

Por ello ninguno de los dos se utilizó como clave de una dimensión: se conservan como **dimensiones degeneradas** en la tabla de hechos, y la especialidad se modeló como dimensión propia. El paciente se representa mediante un perfil de género y grupo de edad.

Se definió como **granularidad** una visita hospitalaria: cada fila de la tabla de hechos visita hospitalaria que se describe por su fecha, ciudad, especialidad, diagnóstico, seguro, departamento, procedimiento y perfil del paciente. Es el nivel más detallado que ofrece el dataset, y desde él se puede agregar por cualquier dimensión, por ejemplo costo por mes, por ciudad o por tipo de seguro. Las **medidas** de la tabla de hechos son:

- **`is_emergency`:** indicador 0/1 de si la visita fue de emergencia; su suma da el número de emergencias.
- **`length_of_stay_days`:** días de estancia hospitalaria; se suma o se promedia.
- **`cost_medicine`:** costo de los medicamentos de la visita.
- **`cost_procedure`:** costo del procedimiento realizado.
- **`total_cost`:** costo total de la visita, igual a `cost_medicine + cost_procedure`.

Todas son numéricas y aditivas, y el conteo de filas da el número de visitas. La Tabla 1 resume la clasificación de las columnas y la Figura 1 muestra el modelo resultante, obtenido con la herramienta ERD de pgAdmin.

**Tabla 1.** Clasificación dimensional de las columnas del dataset.

| Tipo | Columnas | Criterio |
| :--- | :--- | :--- |
| Dimensión fecha | visit_date | Cuándo ocurrió la visita |
| Dimensión ciudad | city | Dónde ocurrió la visita |
| Dimensión especialidad | specialty | Especialidad médica |
| Dimensión diagnóstico | diagnosis_group | Grupo de diagnóstico |
| Dimensión seguro | insurance_type | Tipo de seguro |
| Dimensión departamento | hospital_department | Departamento hospitalario |
| Dimensión procedimiento | procedure_type | Tipo de procedimiento |
| Dimensión paciente (perfil) | patient_gender, patient_age | Género y grupo de edad (0-17, 18-39, 40-59, 60+) |
| Dimensiones degeneradas | visit_id, patient_id, doctor_id, outcome | Identifican la visita y no requieren tabla propia |
| Tabla de hechos visitas | is_emergency, length_of_stay_days, cost_medicine, cost_procedure, total_cost | Valores numéricos agregables |

Decisiones de diseño adicionales:

- **Claves sustitutas:** las dimensiones, salvo la fecha, usan claves `SERIAL` generadas por PostgreSQL, de modo que Pentaho solo envía el texto de cada atributo.
- **Dimensión fecha:** se generó como calendario completo de 2023 (365 días) con clave en formato `AAAAMMDD`, y no solo con las fechas presentes en el CSV.
- **Ciudad:** se modeló como el lugar donde ocurrió la visita, ya que la ciudad del paciente resultó inconsistente.
- **Costos:** `is_emergency` vale 0 o 1, por lo que su suma equivale al número de emergencias.

<img src="figuras/captura_01.png" alt="ERD del modelo estrella en pgAdmin">

**Figura 1.** Modelo estrella: tabla de hechos fact_visits y ocho dimensiones (ERD de pgAdmin).

**Tabla 2.** Tablas del modelo y su contenido.

| Tabla | Tipo | Contenido | Filas |
| :--- | :--- | :--- | :--- |
| `fact_visits` | Hechos | Una fila por visita; medidas de costo, estancia y emergencia | 100 |
| `dim_date` | Dimensión | Calendario completo de 2023 | 365 |
| `dim_city` | Dimensión | Ciudad de la visita | 5 |
| `dim_specialty` | Dimensión | Especialidad médica | 6 |
| `dim_diagnosis` | Dimensión | Grupo de diagnóstico | 7 |
| `dim_insurance` | Dimensión | Tipo de seguro | 4 |
| `dim_department` | Dimensión | Departamento hospitalario | 5 |
| `dim_procedure` | Dimensión | Tipo de procedimiento | 5 |
| `dim_patient` | Dimensión | Perfil de paciente (género y grupo de edad) | 7 |
| `mv_cubo_salud` | Vista materializada | Cubo pre-agregado para las consultas MOLAP | 89 |

## 4.2. Creación de la base de datos y del modelo (DDL)
Se creó la base de datos `SaludDW` en PostgreSQL desde pgAdmin 4, con propietario `postgres` (Figura 2). Se ejecutó el script DDL (`sql/01_ddl_tablas.sql`), que crea la tabla de staging `stg_salud`, las ocho dimensiones y la tabla de hechos (Figura 3). Las dimensiones se crean antes que la tabla de hechos, porque esta contiene claves foráneas que las referencian. En el árbol de pgAdmin se comprobó la creación de las 10 tablas (Figura 4).

La dimensión fecha se cargó con SQL (`sql/02_carga_dim_date.sql`), por tratarse de un calendario y no de datos del CSV. Se generaron los 365 días de 2023 con `generate_series` (Figura 5).

<img src="figuras/captura_02.png" alt="Creación de la base de datos SaludDW">

**Figura 2.** Creación de la base de datos SaludDW en pgAdmin 4.

<img src="figuras/captura_03.png" alt="Script DDL ejecutado">

**Figura 3.** Ejecución del script DDL del modelo.

<img src="figuras/captura_04.png" alt="Árbol con las 10 tablas">

**Figura 4.** Las 10 tablas creadas en el esquema public.

<img src="figuras/captura_05.png" alt="Carga de dim_date">

**Figura 5.** Carga de dim_date: 365 registros.

## 4.3. ETL 1: carga del staging (t01_carga_staging)
Se creó en Spoon la transformación `t01_carga_staging` y se configuró la conexión `PG_SaludDW` (PostgreSQL, acceso nativo JDBC, host `localhost`, puerto 5432, base `SaludDW`), cuya prueba resultó exitosa (Figura 6).

El paso *CSV file input* lee `salud.csv` con delimitador coma, delimitador de texto `"`, codificación UTF-8 y encabezado activado (Figura 7). En una primera configuración el encabezado no estaba activado y los campos se detectaron como `Field_000`, `Field_001`...; se activó la opción *Header row present* y se obtuvieron de nuevo los campos. Los tipos se ajustaron así: `Integer` para los identificadores, la edad, el indicador de emergencia y los días de estancia; `Date` con formato `yyyy-MM-dd` para `visit_date`; `Number` para los tres costos; y `String` para el resto (Figura 8). La vista previa mostró las 100 filas (Figura 9).

El paso *Table output* escribe en `stg_salud` con confirmación cada 1000 filas y la opción *Truncate table* activada, para poder repetir la carga sin duplicar datos (Figura 10). El flujo quedó formado por dos pasos conectados (Figura 11). La ejecución terminó sin errores: el paso de entrada procesó 101 líneas (100 registros más la fila de encabezado, que el propio log indica como omitida) y el de salida escribió 100 filas, con E=0 (Figura 12).

La validación en pgAdmin confirmó 100 filas, 100 visitas distintas y un costo total de 99128.05, valor que coincide con el del archivo original y confirma que los decimales se leyeron correctamente (Figura 13).

<img src="figuras/captura_06.png" alt="Conexión PG_SaludDW en Pentaho">

**Figura 6.** Conexión PG_SaludDW y prueba de conexión exitosa.

<img src="figuras/captura_07.png" alt="CSV file input, configuración general">

**Figura 7.** Paso CSV file input: archivo, delimitador, encabezado y codificación.

<img src="figuras/captura_08.png" alt="CSV file input, campos">

**Figura 8.** Paso CSV file input: campos con sus tipos y formatos.

<img src="figuras/captura_09.png" alt="Vista previa del CSV">

**Figura 9.** Vista previa de los datos leídos (100 filas).

<img src="figuras/captura_10.png" alt="Table output hacia stg_salud">

**Figura 10.** Paso Table output hacia stg_salud.

<img src="figuras/captura_11.png" alt="Flujo de t01">

**Figura 11.** Flujo de la transformación t01_carga_staging.

<img src="figuras/captura_12.png" alt="Ejecución de t01">

**Figura 12.** Resultado de la ejecución de t01 (100 filas escritas, E=0).

<img src="figuras/captura_13.png" alt="Validación del staging">

**Figura 13.** Validación de stg_salud: 100 filas, 100 visitas y costo total 99128.05.

## 4.4. ETL 2: carga de las dimensiones (t02_dimensiones)
La transformación `t02_dimensiones` contiene siete flujos independientes, cada uno formado por un paso *Table input* y un paso *Table output*. No hay conexiones entre los flujos porque ninguna dimensión depende de otra. Seis dimensiones (ciudad, especialidad, diagnóstico, seguro, departamento y procedimiento) se obtuvieron con una consulta `SELECT DISTINCT` sobre `stg_salud` (Figura 14), cuya vista previa muestra los valores únicos (Figura 15). El *Table output* inserta en la dimensión correspondiente, sin truncar (Figura 16): el flujo trae una columna con el mismo nombre que la de la dimensión y las claves sustitutas las genera PostgreSQL mediante columnas `SERIAL`.

La dimensión `dim_patient` se deriva del género y de la edad. El grupo de edad se calcula con una expresión `CASE` en la consulta de entrada (Figura 17):

```sql
SELECT DISTINCT
       patient_gender AS gender,
       CASE WHEN patient_age < 18 THEN '0-17'
            WHEN patient_age < 40 THEN '18-39'
            WHEN patient_age < 60 THEN '40-59'
            ELSE '60+' END AS age_group
FROM stg_salud
ORDER BY gender, age_group
```

El resultado son 7 combinaciones y no 8, porque no existe en los datos el grupo masculino de 0 a 17 años (Figura 18). La misma expresión se reutiliza en la transformación de hechos, para que el perfil de cada visita coincida exactamente con una fila de la dimensión.

La transformación se ejecutó sin errores (E=0) (Figura 19). En pgAdmin se comprobó que las dimensiones contienen 5, 6, 7, 4, 5, 5 y 7 filas (Figura 20), y que `dim_patient` tiene claves de 1 a 7 (Figura 21).

<img src="figuras/captura_14.png" alt="Table input de dim_city">

**Figura 14.** Paso Table input de la dimensión ciudad.

<img src="figuras/captura_15.png" alt="Vista previa de Input city">

**Figura 15.** Vista previa: 5 ciudades.

<img src="figuras/captura_16.png" alt="Table output de dim_city">

**Figura 16.** Paso Table output hacia dim_city.

<img src="figuras/captura_17.png" alt="Table input de dim_patient">

**Figura 17.** Paso Table input de dim_patient con el cálculo del grupo de edad.

<img src="figuras/captura_18.png" alt="Vista previa de Input patient">

**Figura 18.** Vista previa del perfil de paciente: 7 combinaciones.

<img src="figuras/captura_19.png" alt="Flujo y ejecución de t02">

**Figura 19.** Flujo de la transformación t02_dimensiones y resultado de su ejecución.

<img src="figuras/captura_20.png" alt="Conteo de dimensiones">

**Figura 20.** Número de filas de cada dimensión cargada.

<img src="figuras/captura_21.png" alt="Contenido de dim_patient">

**Figura 21.** Contenido de dim_patient.

## 4.5. ETL 3: carga de la tabla de hechos (t03_hechos)
La transformación `t03_hechos` carga `fact_visits`. Cada visita llega con textos (ciudad, especialidad, etc.) que deben reemplazarse por la clave sustituta de su dimensión. El flujo es:

`Table input → 7 × Database lookup → Select values → Table output`

El paso *Table input* lee `stg_salud` y calcula en la misma consulta la clave de fecha (`to_char(visit_date, 'YYYYMMDD')::INT`, que coincide con la clave de `dim_date`) y el grupo de edad (Figura 22). Siete pasos *Database lookup* buscan, en este orden, la clave de ciudad, especialidad, diagnóstico, seguro, departamento, procedimiento y perfil de paciente. Cada uno compara el campo de texto del flujo con el atributo de la dimensión y devuelve la clave de tipo `Integer` (Figura 23). `Lookup patient` utiliza dos claves de búsqueda (género y grupo de edad). Los lookups se configuraron sin la opción de descartar filas ante un fallo: si una clave no se encuentra, queda nula y PostgreSQL rechaza la inserción por la restricción `NOT NULL`, de modo que el error es visible y no se pierden filas en silencio. También se activó *Fail on multiple results*.

El paso *Select values* elimina los ocho campos de texto, que ya no se necesitan y no existen como columnas de `fact_visits` (Figura 24). Quedan 17 campos: las 7 claves sustitutas y los atributos y medidas propios de la tabla de hechos. El *Table output* carga `fact_visits` con *Truncate table* activado (Figura 25). En la ejecución cada lookup procesó las 100 filas y la tabla de hechos recibió 100 filas, con E=0 (Figura 26).

**Incidencia durante la carga.** En las primeras ejecuciones la carga fue rechazada con el error `el valor nulo en la columna «city_key» viola la restricción not-null`. Al revisar el log se observó que cada *Database lookup* procesaba solo entre 14 y 15 de las 100 filas, y que el `INSERT` incluía una única clave sustituta. La causa fue que los lookups estaban conectados en paralelo y no en serie: Pentaho repartía las filas entre ellos, y cada fila pasaba por un solo lookup. Además, la configuración de algunos pasos tenía el comparador y el campo de búsqueda mal asignados y no definía el valor a devolver. Se corrigió la configuración y se reconectaron los pasos en cadena, cada uno recibiendo la salida del anterior. Gracias a las restricciones `NOT NULL` el error se detectó sin dejar datos parciales en `fact_visits`.

<img src="figuras/captura_22.png" alt="Table input de t03">

**Figura 22.** Paso Table input de t03_hechos: clave de fecha y grupo de edad.

<img src="figuras/captura_23.png" alt="Lookup city">

**Figura 23.** Paso Database lookup de la ciudad.

<img src="figuras/captura_24.png" alt="Select values">

**Figura 24.** Paso Select values: campos de texto eliminados.

<img src="figuras/captura_25.png" alt="Table output de fact_visits">

**Figura 25.** Paso Table output hacia fact_visits.

<img src="figuras/captura_26.png" alt="Flujo y ejecución de t03">

**Figura 26.** Flujo de la transformación t03_hechos y resultado de su ejecución.

## 4.6. Verificación de la carga
Se comprobó la tabla de hechos con tres consultas (`sql/03_validacion_etl.sql`):

- Los totales de `fact_visits`: 100 visitas, costo total 99128.05, costo de medicinas 4405.20, costo de procedimientos 94722.85, 39 emergencias y 162 días de estancia (Figura 27).
- Los totales por ciudad, que suman las 100 visitas (Figura 28).
- La unión de la tabla de hechos con las ocho dimensiones a la vez, que devolvió 100 visitas, lo que confirma que ninguna quedó sin su dimensión (Figura 29).

<img src="figuras/captura_27.png" alt="Totales de fact_visits">

**Figura 27.** Totales de la tabla de hechos.

<img src="figuras/captura_28.png" alt="Totales por ciudad">

**Figura 28.** Visitas, costo total y emergencias por ciudad.

<img src="figuras/captura_29.png" alt="Unión de las ocho dimensiones">

**Figura 29.** Visitas con todas las dimensiones: 100.

## 4.7. Vista materializada (cubo MOLAP)
El cubo se implementó como una vista materializada, que almacena el resultado de la consulta y no solo su definición. A diferencia de una vista normal, no se recalcula en cada uso, y a diferencia de una tabla, se mantiene a partir de la consulta que la define.

Decisiones de diseño:

- Contiene el texto de las dimensiones y no las claves, por lo que las consultas no requieren `JOIN`.
- Su grano es mes, ciudad, especialidad, diagnóstico, seguro y género, que son las dimensiones que necesitan las tres preguntas.
- Almacena tres medidas aditivas: número de visitas, número de emergencias y costo total. **No almacena el promedio**, porque un promedio no es aditivo (el promedio de promedios no es el promedio real); este se calcula en la consulta como suma de costos entre suma de visitas.
- Un índice único sobre el grano comprueba que no haya filas repetidas y permite refrescarla de forma concurrente.

```sql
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
```

La vista se creó junto con su índice único (Figura 30). Su verificación arrojó 89 filas con 100 visitas, 39 emergencias y un costo total de 99128.05 (Figura 31), valores que coinciden con los de la tabla de hechos. Contiene 3 meses, 5 ciudades, 6 especialidades, 7 diagnósticos, 4 seguros y 2 géneros (Figura 32), y el catálogo del sistema confirma que está poblada (Figura 33). Como una vista materializada es una copia estática de los datos, debe actualizarse con `REFRESH MATERIALIZED VIEW` después de cada recarga de la tabla de hechos (Figura 34).

<img src="figuras/captura_30.png" alt="Creación de la vista materializada">

**Figura 30.** Creación de la vista materializada mv_cubo_salud y de su índice único.

<img src="figuras/captura_31.png" alt="Verificación del cubo">

**Figura 31.** Verificación del cubo: 89 filas, 100 visitas, 39 emergencias y 99128.05.

<img src="figuras/captura_32.png" alt="Dimensiones del cubo">

**Figura 32.** Valores distintos de cada dimensión en el cubo.

<img src="figuras/captura_33.png" alt="Vista poblada">

**Figura 33.** Consulta a pg_matviews: la vista está poblada.

<img src="figuras/captura_34.png" alt="REFRESH de la vista">

**Figura 34.** Actualización de la vista con REFRESH MATERIALIZED VIEW.

## 4.8. Consultas MOLAP
Las tres preguntas se resolvieron leyendo únicamente `mv_cubo_salud`, sin uniones. Como el grano de la vista es más fino que el de cada pregunta, cada consulta vuelve a agrupar con `SUM`, algo válido porque las medidas son aditivas.

**Pregunta 1. ¿Cuál es el costo total de atención por especialidad, ciudad y mes?** (Figura 35)

La consulta toma del cubo las tres dimensiones de la pregunta: `specialty`, `city` y `year_month`. Luego agrupa por ellas, de modo que el diagnóstico, el seguro y el género quedan consolidados (*roll-up*). `SUM(costo_total)` suma los costos ya agregados en la vista, lo cual es válido porque el costo es una medida aditiva. El `ORDER BY` presenta los resultados en orden cronológico y, dentro de cada mes, por especialidad y ciudad.

```sql
SELECT specialty        AS especialidad,
       city             AS ciudad,
       year_month       AS mes,
       SUM(costo_total) AS costo_total
FROM mv_cubo_salud
GROUP BY specialty, city, year_month
ORDER BY year_month, specialty, city;
```

El resultado son 48 combinaciones, cuya suma coincide con el costo total de la tabla de hechos (99128.05). Los costos más altos corresponden a Traumatología en febrero de 2023: Ambato (16001.00), Quito (11140.00) y Cuenca (9820.00), seguidos de Oncología en Loja en enero (8920.00).


<img src="figuras/captura_35.png" alt="Resultado de la pregunta 1">

**Figura 35.** Resultado de la pregunta 1: costo total por especialidad, ciudad y mes (48 filas).



**Pregunta 2. ¿Qué ciudad o ciudades tuvieron el mayor número de emergencias por mes y género?** (Figura 36)

La función `RANK()` ordena las ciudades dentro de cada mes y género, y conserva todas las que empatan en el primer lugar; por eso no se usó `LIMIT 1`. La condición `HAVING > 0` evita nombrar ganadora a una ciudad sin emergencias.

```sql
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
```

El resultado son 7 filas: en enero de 2023 lideran Guayaquil (mujeres, 3 emergencias) y Loja (hombres, 3); en febrero, Ambato y Quito empatan en mujeres (3 cada una) y Quito lidera en hombres (5); y en marzo lideran Quito (mujeres, 1) y Ambato (hombres, 1).

<img src="figuras/captura_36.png" alt="Resultado de la pregunta 2">

**Figura 36.** Resultado de la pregunta 2: ciudad con más emergencias por mes y género.

**Pregunta 3. Por diagnóstico y tipo de seguro, ¿cuál es el costo promedio por visita y en qué ciudad o ciudades es más alto?** (Figura 37)

La consulta combina dos cálculos: el promedio real por diagnóstico y seguro (suma de costos entre suma de visitas) y el promedio por ciudad, ordenado con `RANK()`. El resultado son 24 filas para 23 combinaciones de diagnóstico y seguro: la combinación Embarazo / Privado aparece dos veces porque Ambato y Loja empatan con 218.00.


```sql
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
```
El resultado ilustra por qué el promedio no se almacena en el cubo. Para Covid-19 con seguro público, el promedio por visita es 500.25 (6 visitas), pero la ciudad más alta marca 1580.50 (una única visita, en Cuenca). Promediar los promedios de las ciudades daría un valor distinto e incorrecto. Los promedios más altos por diagnóstico y seguro corresponden a Cáncer con seguro privado (2393.75), Cáncer con seguro mixto (2315.00) y Fractura con seguro público (2329.44) y privado (2216.68).

<img src="figuras/captura_37.png" alt="Resultado de la pregunta 3, filas 1 a 12">

**Figura 37.** Resultado de la pregunta 3: primeras 12 de 24 filas.


# 5. Validación y evidencias

## 5.1. Tabla de evidencias por actividad
La Tabla 3 resume las actividades realizadas, la herramienta empleada, las figuras que las respaldan y su estado.

**Tabla 3.** Evidencias por actividad.

| Actividad | Herramienta | Evidencia | Estado |
| :--- | :--- | :--- | :--- |
| Diseño del modelo estrella | pgAdmin 4 (ERD) | Figura 1, Tablas 1 y 2 | Completado |
| Creación de la base de datos y DDL | pgAdmin 4 | Figuras 2 a 5 | Completado sin errores |
| ETL 1: carga del staging | Pentaho y pgAdmin 4 | Figuras 6 a 13 | Completado (100 filas) |
| ETL 2: carga de dimensiones | Pentaho y pgAdmin 4 | Figuras 14 a 21 | Completado sin errores |
| ETL 3: carga de la tabla de hechos | Pentaho | Figuras 22 a 26 | Completado (100 filas); incidencia resuelta |
| Verificación de la carga | pgAdmin 4 | Figuras 27 a 29 | Totales coincidentes |
| Vista materializada (cubo MOLAP) | pgAdmin 4 | Figuras 30 a 34 | Completado (89 filas) |
| Consultas MOLAP (3 preguntas) | pgAdmin 4 | Figuras 35 a 37 | Resultados validados |

## 5.2. Criterios de calidad
La validación consistió en contrastar los resultados obtenidos con valores de control calculados de forma independiente a partir del archivo `salud.csv` (Tabla 4). Todos los controles coincidieron.

**Tabla 4.** Controles de calidad del modelo.

| Control | Valor esperado | Resultado | Evidencia |
| :--- | :--- | :--- | :--- |
| Días en `dim_date` | 365 | Coincide | Figura 5 |
| Filas escritas en `stg_salud` por t01 | 100 (E=0) | Coincide | Figura 12 |
| Filas, visitas y costo total en `stg_salud` | 100, 100 y 99128.05 | Coincide | Figura 13 |
| Filas de las dimensiones (ciudad, especialidad, diagnóstico, seguro, departamento, procedimiento, paciente) | 5, 6, 7, 4, 5, 5 y 7 | Coincide | Figura 20 |
| Filas procesadas por cada lookup y escritas en `fact_visits` | 100 (E=0) | Coincide | Figura 26 |
| Visitas, costo total, medicinas, procedimientos, emergencias y días de estancia | 100, 99128.05, 4405.20, 94722.85, 39 y 162 | Coincide | Figura 27 |
| Visitas con las 8 dimensiones | 100 | Coincide | Figura 29 |
| Filas, visitas, emergencias y costo del cubo | 89, 100, 39 y 99128.05 | Coincide | Figura 31 |
| Valores distintos del cubo (meses, ciudades, especialidades, diagnósticos, seguros, géneros) | 3, 5, 6, 7, 4 y 2 | Coincide | Figura 32 |
| Pregunta 1: filas | 48 | Coincide | Figura 35 |
| Pregunta 2: filas | 7 | Coincide | Figura 36 |
| Pregunta 3: filas | 24 | Coincide | Figura 37 |

Observaciones sobre la calidad de los datos y los resultados:

- **Identificadores no confiables:** `patient_id` y `doctor_id` presentan atributos contradictorios, por lo que se modelaron como dimensiones degeneradas y no como dimensiones.
- **Muestra pequeña:** con 100 visitas repartidas en 23 combinaciones de diagnóstico y seguro, en 16 de las 24 filas de la pregunta 3 la ciudad con el promedio más alto se basa en una sola visita. Los resultados son correctos, pero no son estadísticamente sólidos.
- **Alcance del cubo:** con tan pocos datos, el cubo (89 filas) casi no reduce el volumen respecto de la tabla de hechos (100 filas). La ventaja de la pre-agregación se aprecia con volúmenes mayores.
- **Actualización:** la vista materializada es una copia estática, por lo que el orden del proceso es t01, t02, t03 y luego `REFRESH MATERIALIZED VIEW`.

# 6. Conclusiones
- Analizar el dataset antes de modelar permitió detectar que `patient_id` y `doctor_id` no son confiables como claves de dimensión. Conservarlos como dimensiones degeneradas y modelar la especialidad y el perfil de paciente como dimensiones evitó registros contradictorios en el modelo.
- El proceso ETL en Pentaho se organizó en tres transformaciones (staging, dimensiones y hechos), cargadas en ese orden porque la tabla de hechos necesita las claves sustitutas de las dimensiones. Las restricciones `NOT NULL` y las claves foráneas permitieron detectar de inmediato el error de conexión de los lookups, sin dejar datos parciales en la tabla de hechos.
- La vista materializada funciona como cubo MOLAP: guarda medidas aditivas pre-agregadas y el texto de las dimensiones, de modo que las tres preguntas se respondieron sin ninguna unión. El promedio no se almacena, sino que se calcula como suma de costos entre suma de visitas, porque un promedio no es aditivo.
- Las funciones de ventana, y en particular `RANK()`, permitieron responder "ciudad o ciudades" conservando los empates, algo que `LIMIT 1` habría ocultado.
- Los totales coinciden en todas las etapas (99128.05 de costo y 39 emergencias en el staging, la tabla de hechos y el cubo), lo que confirma que el proceso no pierde ni duplica datos.
- Una vista materializada es una copia estática: requiere `REFRESH MATERIALIZED VIEW` tras cada carga. Esta es la contrapartida de su rapidez de consulta.

# 7. Referencias bibliográficas
[1] PostgreSQL Global Development Group, «PostgreSQL 18 documentation». [En línea]. Disponible en: [https://www.postgresql.org/docs/18/](https://www.postgresql.org/docs/18/).

[2] Hitachi Vantara, «Pentaho Data Integration documentation». [En línea]. Disponible en: [https://docs.hitachivantara.com/](https://docs.hitachivantara.com/).

[3] Martínez, D, «Tarea MOLAP», Business Intelligence, Escuela Politécnica Nacional, Facultad de Ingeniería de Sistemas, 2026.

[4] R. Kimball y M. Ross, *The Data Warehouse Toolkit: The Definitive Guide to Dimensional Modeling*, 3.ª ed. Hoboken, NJ: Wiley, 2013.

# 8. Declaración de uso de la IA
Para la elaboración de este informe, se declara un uso de Inteligencia Artificial (LLM) del 20%, utilizado como asistente de guía paso a paso, redacción y estructuración del documento. El porcentaje restante corresponde a la ejecución de los scripts en PostgreSQL, la construcción de las transformaciones en Pentaho Data Integration, la validación de resultados y la captura de evidencias.