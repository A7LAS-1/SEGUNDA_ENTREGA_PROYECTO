# Ejercicio 3.1. Consultas sobre el proyecto propio (`practica9-12/consultas.md`)

Base de datos: **`seguros_db`** (PostgreSQL 16). Todos los scripts individuales se encuentran en [`practica9-12/consultas/`](consultas/).

> **Nota sobre reuniones internas vs. externas:** En la **Consulta 12 (`LEFT JOIN` de `TALLER` con `REPARA`)**, una reunión interna (`INNER JOIN`) perdería la fila del taller `TALL880303DEF` (*MotoServicio Especializado*), que no tiene reparaciones asignadas; la reunión externa la conserva con conteo `0`. De forma análoga, en las **Consultas 5, 7 y 25**, el `LEFT JOIN` conserva vehículos sin reparaciones o pólizas sin movimientos, mientras que un `INNER JOIN` los descartaría.

---

## Proyección, duplicados y orden

### 1. ¿Qué ciudades distintas están registradas en el catálogo de códigos postales?

- **Archivo:** [`consultas/01-proyeccion-distinct.sql`](consultas/01-proyeccion-distinct.sql)
- **Sentencia:**
```sql
SELECT DISTINCT ciudad
FROM "CODIGO_POSTAL"
ORDER BY ciudad;
```
- **Resultado (`seguros_db`):**
```text
ciudad    
--------------
 Cache
 Franklin
 Gregg
 Hillsborough
(4 rows)
```
- **Comprobación:** En CODIGO_POSTAL hay 5 filas pero 'Cache' aparece dos veces (84319 y 84321), por lo que DISTINCT devuelve exactamente 4 ciudades.

### 2. ¿Cuál es el listado de vehículos ordenado por tipo ascendente, año descendente y matrícula ascendente?

- **Archivo:** [`consultas/02-proyeccion-order-multi.sql`](consultas/02-proyeccion-order-multi.sql)
- **Sentencia:**
```sql
SELECT "MATRICULA", tipo_vehiculo, modelo, anio
FROM "VEHICULO"
ORDER BY tipo_vehiculo ASC, anio DESC, "MATRICULA" ASC;
```
- **Resultado (`seguros_db`):**
```text
MATRICULA | tipo_vehiculo | modelo  | anio 
-----------+---------------+---------+------
 VWX-34-56 | AUTOMOVIL     | Elantra | 2019
 ABC-12-34 | AUTOMOVIL     | Corolla | 2018
 DEF-90-12 | AUTOMOVIL     | Focus   | 2018
 MNO-12-34 | AUTOMOVIL     | Sentra  | 2016
 STU-90-12 | AUTOMOVIL     | Jetta   | 2015
 XYZ-56-78 | AUTOMOVIL     | Civic   | 2007
 PQR-56-78 | AUTOMOVIL     | Mazda3  | 2005
 GHI-34-56 | AUTOMOVIL     | Cruze   | 2004
 YZA-78-90 | MOTOCICLETA   | CBR500R | 2020
 JKL-78-90 | MOTOCICLETA   | YZF-R3  | 2016
(10 rows)
```
- **Comprobación:** VEHICULO tiene 10 filas (8 AUTOMOVIL y 2 MOTOCICLETA); aparecen primero los 8 automóviles del 2019 al 2004 y luego las 2 motocicletas (2020, 2016).

## Condiciones

### 3. ¿Qué accidentes ocurrieron en alguna localidad de Texas?

- **Archivo:** [`consultas/03-condiciones-like.sql`](consultas/03-condiciones-like.sql)
- **Sentencia:**
```sql
SELECT "ID_ACCIDENTE", fecha, lugar
FROM "ACCIDENTE"
WHERE lugar LIKE '%Texas%'
ORDER BY "ID_ACCIDENTE";
```
- **Resultado (`seguros_db`):**
```text
ID_ACCIDENTE |        fecha        |    lugar     
--------------+---------------------+--------------
            7 | 2020-02-12 09:00:00 | Gregg, Texas
            8 | 2020-02-12 09:00:00 | Rusk, Texas
            9 | 2020-02-12 09:00:00 | Rusk, Texas
           10 | 2020-02-12 09:00:00 | Gregg, Texas
(4 rows)
```
- **Comprobación:** En ACCIDENTE (10 filas), solo los IDs 7, 8, 9 y 10 tienen 'Texas' en la columna lugar (Gregg, Texas y Rusk, Texas).

### 4. ¿Qué vehículos de los modelos Corolla, Focus o CBR500R son del periodo 2015 a 2020?

- **Archivo:** [`consultas/04-condiciones-between-in.sql`](consultas/04-condiciones-between-in.sql)
- **Sentencia:**
```sql
SELECT "MATRICULA", modelo, anio
FROM "VEHICULO"
WHERE anio BETWEEN 2015 AND 2020
  AND modelo IN ('Corolla', 'Focus', 'CBR500R')
ORDER BY "MATRICULA";
```
- **Resultado (`seguros_db`):**
```text
MATRICULA | modelo  | anio 
-----------+---------+------
 ABC-12-34 | Corolla | 2018
 DEF-90-12 | Focus   | 2018
 YZA-78-90 | CBR500R | 2020
(3 rows)
```
- **Comprobación:** De los 10 vehículos, los tres modelos indicados (ABC-12-34 2018, DEF-90-12 2018 y YZA-78-90 2020) caen dentro del rango 2015–2020.

### 5. ¿Qué vehículos no tienen ninguna reparación asociada al evaluarlos con IS NULL y COALESCE?

- **Archivo:** [`consultas/05-condiciones-null.sql`](consultas/05-condiciones-null.sql)
- **Sentencia:**
```sql
SELECT v."MATRICULA", v.modelo, COALESCE(r."FOLIO_REPARACION", 'SIN_REPARACION') AS estado_reparacion
FROM "VEHICULO" v
LEFT JOIN "REPARA" r ON v."MATRICULA" = r."MATRICULA"
WHERE r."MATRICULA" IS NULL
ORDER BY v."MATRICULA";
```
- **Resultado (`seguros_db`):**
```text
MATRICULA | modelo  | estado_reparacion 
-----------+---------+-------------------
 MNO-12-34 | Sentra  | SIN_REPARACION
 PQR-56-78 | Mazda3  | SIN_REPARACION
 STU-90-12 | Jetta   | SIN_REPARACION
 VWX-34-56 | Elantra | SIN_REPARACION
 YZA-78-90 | CBR500R | SIN_REPARACION
(5 rows)
```
- **Comprobación:** REPARA cubre 5 matrículas (ABC-12-34, XYZ-56-78, DEF-90-12, GHI-34-56, JKL-78-90), por lo que las 5 restantes producen NULL en el LEFT JOIN y son filtradas con IS NULL.

## Funciones agregadas

### 6. ¿Cuántas coberturas existen y cuál es la suma, promedio, mínimo y máximo de su suma asegurada máxima?

- **Archivo:** [`consultas/06-agregadas-resumen.sql`](consultas/06-agregadas-resumen.sql)
- **Sentencia:**
```sql
SELECT
    COUNT(*) AS total_coberturas,
    SUM(suma_asegurada_max) AS suma_total,
    ROUND(AVG(suma_asegurada_max), 2) AS promedio,
    MIN(suma_asegurada_max) AS minimo,
    MAX(suma_asegurada_max) AS maximo
FROM "COBERTURA";
```
- **Resultado (`seguros_db`):**
```text
total_coberturas | suma_total | promedio  |  minimo   |  maximo   
------------------+------------+-----------+-----------+-----------
                3 |  850000.00 | 283333.33 | 100000.00 | 500000.00
(1 row)
```
- **Comprobación:** Con los 3 valores de COBERTURA (250000, 500000, 100000) la suma es 850000, el promedio 283333.33, el mínimo 100000 y el máximo 500000.

### 7. ¿Cómo se comportan COUNT(*), COUNT(col), SUM y AVG ante los NULL generados por un LEFT JOIN de talleres sin reparaciones?

- **Archivo:** [`consultas/07-agregadas-nulos.sql`](consultas/07-agregadas-nulos.sql)
- **Sentencia:**
```sql
SELECT
    COUNT(*) AS filas_totales_join,
    COUNT(r."FOLIO_REPARACION") AS reparaciones_no_nulas,
    SUM(rep.costo_estimado) AS costo_total,
    ROUND(AVG(rep.costo_estimado), 2) AS costo_promedio_sin_nulos
FROM "TALLER" t
LEFT JOIN "REPARA" r ON t."RFC_TALLER" = r."RFC_TALLER"
LEFT JOIN "REPARACION" rep ON r."FOLIO_REPARACION" = rep."FOLIO_REPARACION";
```
- **Resultado (`seguros_db`):**
```text
filas_totales_join | reparaciones_no_nulas | costo_total | costo_promedio_sin_nulos 
--------------------+-----------------------+-------------+--------------------------
                 11 |                    10 |   120000.00 |                 12000.00
(1 row)
```
- **Comprobación:** Hay 10 filas en REPARA (todas REP-001 de 12000) más 1 fila con NULL del taller TALL880303DEF: COUNT(*) da 11, pero COUNT(col), SUM y AVG ignoran el NULL y dan 10, 120000 y 12000.

## Agrupación

### 8. ¿Qué pólizas tienen contratadas más de una cobertura?

- **Archivo:** [`consultas/08-agrupacion-having-1.sql`](consultas/08-agrupacion-having-1.sql)
- **Sentencia:**
```sql
SELECT "NUM_POLIZA", COUNT(*) AS total_coberturas
FROM "POLIZA_COBERTURA"
GROUP BY "NUM_POLIZA"
HAVING COUNT(*) > 1
ORDER BY "NUM_POLIZA";
```
- **Resultado (`seguros_db`):**
```text
NUM_POLIZA  | total_coberturas 
--------------+------------------
 POL-2020-001 |                3
(1 row)
```
- **Comprobación:** En POLIZA_COBERTURA, POL-2020-001 tiene 3 filas y las demás pólizas (002 a 005) solo tienen 1.

### 9. ¿Qué años tienen al menos dos vehículos de tipo AUTOMOVIL registrados (diferencia entre WHERE y HAVING)?

- **Archivo:** [`consultas/09-agrupacion-having-where.sql`](consultas/09-agrupacion-having-where.sql)
- **Sentencia:**
```sql
SELECT anio, COUNT(*) AS cantidad_autos
FROM "VEHICULO"
WHERE tipo_vehiculo = 'AUTOMOVIL'
GROUP BY anio
HAVING COUNT(*) >= 2
ORDER BY anio;
```
- **Resultado (`seguros_db`):**
```text
anio | cantidad_autos 
------+----------------
 2018 |              2
(1 row)
```
- **Comprobación:** WHERE filtra primero las 8 filas de tipo AUTOMOVIL y HAVING filtra los grupos con >=2 autos, quedando solo 2018 (ABC-12-34 y DEF-90-12).

### 10. ¿Qué pólizas acumulan un monto total pagado en reclamaciones de al menos 30,000?

- **Archivo:** [`consultas/10-agrupacion-having-3.sql`](consultas/10-agrupacion-having-3.sql)
- **Sentencia:**
```sql
SELECT "NUM_POLIZA", COUNT(*) AS num_pagos, SUM(monto) AS monto_total
FROM "PAGO_RECLAMACION"
GROUP BY "NUM_POLIZA"
HAVING SUM(monto) >= 30000
ORDER BY "NUM_POLIZA";
```
- **Resultado (`seguros_db`):**
```text
NUM_POLIZA  | num_pagos | monto_total 
--------------+-----------+-------------
 POL-2020-001 |         2 |    30000.00
 POL-2020-002 |         2 |    30000.00
 POL-2020-003 |         2 |    30000.00
 POL-2020-004 |         2 |    30000.00
 POL-2020-005 |         2 |    30000.00
(5 rows)
```
- **Comprobación:** Cada una de las 5 pólizas tiene exactamente 2 pagos de 15000.00 en PAGO_RECLAMACION, sumando 30000.00 cada una.

## Reunión

### 11. ¿Qué póliza corresponde a cada cliente registrado (reunión interna)?

- **Archivo:** [`consultas/11-reunion-interna.sql`](consultas/11-reunion-interna.sql)
- **Sentencia:**
```sql
SELECT c."ID_CLIENTE", c.nombre, p."NUM_POLIZA", p.prima_total
FROM "CLIENTE" c
INNER JOIN "POLIZA" p ON c."ID_CLIENTE" = p."ID_CLIENTE"
ORDER BY c."ID_CLIENTE";
```
- **Resultado (`seguros_db`):**
```text
ID_CLIENTE |       nombre        |  NUM_POLIZA  | prima_total 
------------+---------------------+--------------+-------------
          1 | Juan Pérez          | POL-2020-001 |    12500.00
          2 | María Rodríguez     | POL-2020-002 |    12500.00
          3 | Ernesto García      | POL-2020-003 |    12500.00
          4 | Patricia López      | POL-2020-004 |    12500.00
          5 | Guillermo Hernández | POL-2020-005 |    12500.00
(5 rows)
```
- **Comprobación:** Los 5 clientes tienen exactamente 1 póliza asociada, por lo que INNER JOIN devuelve las 5 parejas cliente-póliza.

### 12. ¿Cuántas reparaciones atiende cada taller, incluyendo los talleres sin reparaciones (reunión externa LEFT JOIN)?

- **Archivo:** [`consultas/12-reunion-externa.sql`](consultas/12-reunion-externa.sql)
- **Sentencia:**
```sql
SELECT t."RFC_TALLER", t.nombre, COUNT(r."MATRICULA") AS total_reparaciones
FROM "TALLER" t
LEFT JOIN "REPARA" r ON t."RFC_TALLER" = r."RFC_TALLER"
GROUP BY t."RFC_TALLER", t.nombre
ORDER BY total_reparaciones DESC, t."RFC_TALLER";
```
- **Resultado (`seguros_db`):**
```text
RFC_TALLER   |           nombre           | total_reparaciones 
---------------+----------------------------+--------------------
 TALL900101ABC | Taller Mecánico El Águila  |                  5
 TALL950202XYZ | Servicio Automotriz Rápido |                  5
 TALL880303DEF | MotoServicio Especializado |                  0
(3 rows)
```
- **Comprobación:** TALL880303DEF no tiene filas en REPARA; un INNER JOIN lo perdería, mientras que LEFT JOIN lo conserva con total_reparaciones = 0.

### 13. ¿Qué pares de vehículos distintos fueron fabricados en el mismo año (reunión de una tabla consigo misma)?

- **Archivo:** [`consultas/13-reunion-self-join.sql`](consultas/13-reunion-self-join.sql)
- **Sentencia:**
```sql
SELECT v1."MATRICULA" AS vehiculo_1, v2."MATRICULA" AS vehiculo_2, v1.anio
FROM "VEHICULO" v1
INNER JOIN "VEHICULO" v2
    ON v1.anio = v2.anio
   AND v1."MATRICULA" < v2."MATRICULA"
ORDER BY v1.anio, v1."MATRICULA";
```
- **Resultado (`seguros_db`):**
```text
vehiculo_1 | vehiculo_2 | anio 
------------+------------+------
 JKL-78-90  | MNO-12-34  | 2016
 ABC-12-34  | DEF-90-12  | 2018
(2 rows)
```
- **Comprobación:** En VEHICULO solo el año 2018 se repite (ABC-12-34 y DEF-90-12), generando exactamente 1 par sin duplicados simétricos.

### 14. ¿Qué cliente, póliza, estado de reclamación y lugar de accidente corresponden a cada siniestro (reunión de 4 tablas)?

- **Archivo:** [`consultas/14-reunion-tres-tablas.sql`](consultas/14-reunion-tres-tablas.sql)
- **Sentencia:**
```sql
SELECT c.nombre, p."NUM_POLIZA", r."NUM_DE_PAGO", r.estado, a.lugar
FROM "CLIENTE" c
INNER JOIN "POLIZA" p ON c."ID_CLIENTE" = p."ID_CLIENTE"
INNER JOIN "RECLAMACION" r ON p."NUM_POLIZA" = r."NUM_POLIZA"
INNER JOIN "ACCIDENTE" a ON r."ID_ACCIDENTE" = a."ID_ACCIDENTE"
ORDER BY a."ID_ACCIDENTE";
```
- **Resultado (`seguros_db`):**
```text
nombre        |  NUM_POLIZA  | NUM_DE_PAGO |  estado  |         lugar         
---------------------+--------------+-------------+----------+-----------------------
 María Rodríguez     | POL-2020-002 | PAGO-001    | APROBADA | Cache, Utah
 Ernesto García      | POL-2020-003 | PAGO-002    | APROBADA | Cache, Utah
 Patricia López      | POL-2020-004 | PAGO-003    | APROBADA | UNKNOWN, UNKNOWN
 Guillermo Hernández | POL-2020-005 | PAGO-004    | APROBADA | Hillsborough, Florida
 Juan Pérez          | POL-2020-001 | PAGO-005    | APROBADA | Franklin, Maine
 María Rodríguez     | POL-2020-002 | PAGO-006    | APROBADA | Franklin, Maine
 Ernesto García      | POL-2020-003 | PAGO-007    | APROBADA | Gregg, Texas
 Patricia López      | POL-2020-004 | PAGO-008    | APROBADA | Rusk, Texas
 Guillermo Hernández | POL-2020-005 | PAGO-009    | APROBADA | Rusk, Texas
 Juan Pérez          | POL-2020-001 | PAGO-010    | APROBADA | Gregg, Texas
(10 rows)
```
- **Comprobación:** Cada una de las 10 reclamaciones se enlaza 1 a 1 con un accidente, una póliza y su cliente, devolviendo las 10 filas completas.

## Operaciones de conjuntos

### 15. ¿Qué matrículas pertenecen al conjunto de automóviles o al conjunto de motocicletas (UNION)?

- **Archivo:** [`consultas/15-conjuntos-union.sql`](consultas/15-conjuntos-union.sql)
- **Sentencia:**
```sql
SELECT "MATRICULA", 'AUTOMOVIL' AS subtipo FROM "AUTOMOVIL"
UNION
SELECT "MATRICULA", 'MOTOCICLETA' AS subtipo FROM "MOTOCICLETA"
ORDER BY "MATRICULA";
```
- **Resultado (`seguros_db`):**
```text
MATRICULA |   subtipo   
-----------+-------------
 ABC-12-34 | AUTOMOVIL
 DEF-90-12 | AUTOMOVIL
 GHI-34-56 | AUTOMOVIL
 JKL-78-90 | MOTOCICLETA
 MNO-12-34 | AUTOMOVIL
 PQR-56-78 | AUTOMOVIL
 STU-90-12 | AUTOMOVIL
 VWX-34-56 | AUTOMOVIL
 XYZ-56-78 | AUTOMOVIL
 YZA-78-90 | MOTOCICLETA
(10 rows)
```
- **Comprobación:** AUTOMOVIL tiene 8 matrículas y MOTOCICLETA 2 disjuntas; la unión devuelve las 10 matrículas de VEHICULO.

### 16. ¿Qué matrículas de vehículos registrados nunca han ingresado a reparación (EXCEPT)?

- **Archivo:** [`consultas/16-conjuntos-except.sql`](consultas/16-conjuntos-except.sql)
- **Sentencia:**
```sql
SELECT "MATRICULA" FROM "VEHICULO"
EXCEPT
SELECT "MATRICULA" FROM "REPARA"
ORDER BY "MATRICULA";
```
- **Resultado (`seguros_db`):**
```text
MATRICULA 
-----------
 MNO-12-34
 PQR-56-78
 STU-90-12
 VWX-34-56
 YZA-78-90
(5 rows)
```
- **Comprobación:** De las 10 matrículas en VEHICULO, 5 aparecen en REPARA; EXCEPT devuelve exactamente las 5 restantes.

## Subconsultas en WHERE

### 17. ¿Qué coberturas tienen una suma asegurada máxima superior al promedio del catálogo (subconsulta de una fila)?

- **Archivo:** [`consultas/17-subconsulta-where-escalar.sql`](consultas/17-subconsulta-where-escalar.sql)
- **Sentencia:**
```sql
SELECT "ID_COBERTURA", descripcion, suma_asegurada_max
FROM "COBERTURA"
WHERE suma_asegurada_max > (
    SELECT AVG(suma_asegurada_max)
    FROM "COBERTURA"
)
ORDER BY "ID_COBERTURA";
```
- **Resultado (`seguros_db`):**
```text
ID_COBERTURA |      descripcion      | suma_asegurada_max 
--------------+-----------------------+--------------------
            2 | Responsabilidad Civil |          500000.00
(1 row)
```
- **Comprobación:** El promedio de (250000, 500000, 100000) es 283333.33, por lo que solo 'Responsabilidad Civil' (500000) supera el promedio.

### 18. ¿Qué clientes tienen registrado al menos un número telefónico que inicia con '56' (subconsulta de varias filas con IN)?

- **Archivo:** [`consultas/18-subconsulta-where-in.sql`](consultas/18-subconsulta-where-in.sql)
- **Sentencia:**
```sql
SELECT "ID_CLIENTE", nombre
FROM "CLIENTE"
WHERE "ID_CLIENTE" IN (
    SELECT "ID_CLIENTE"
    FROM "CLIENTE_TELEFONO"
    WHERE telefono LIKE '56%'
)
ORDER BY "ID_CLIENTE";
```
- **Resultado (`seguros_db`):**
```text
ID_CLIENTE |     nombre      
------------+-----------------
          1 | Juan Pérez
          2 | María Rodríguez
          3 | Ernesto García
(3 rows)
```
- **Comprobación:** En CLIENTE_TELEFONO solo los clientes 1, 2 y 3 tienen un segundo teléfono con prefijo '56' (5600000001..3).

### 19. ¿Qué vehículos tienen un año estrictamente mayor que todos los automóviles registrados (subconsulta con ALL)?

- **Archivo:** [`consultas/19-subconsulta-where-all.sql`](consultas/19-subconsulta-where-all.sql)
- **Sentencia:**
```sql
SELECT "MATRICULA", tipo_vehiculo, modelo, anio
FROM "VEHICULO"
WHERE anio > ALL (
    SELECT anio
    FROM "VEHICULO"
    WHERE tipo_vehiculo = 'AUTOMOVIL'
)
ORDER BY "MATRICULA";
```
- **Resultado (`seguros_db`):**
```text
MATRICULA | tipo_vehiculo | modelo  | anio 
-----------+---------------+---------+------
 YZA-78-90 | MOTOCICLETA   | CBR500R | 2020
(1 row)
```
- **Comprobación:** El automóvil más reciente es 2019 (VWX-34-56), por lo que solo la motocicleta YZA-78-90 (2020) es mayor que todos.

## Subconsultas en FROM

### 20. ¿Cuál es el promedio de coberturas contratadas por póliza (requiere tabla derivada en FROM)?

- **Archivo:** [`consultas/20-subconsulta-from-1.sql`](consultas/20-subconsulta-from-1.sql)
- **Sentencia:**
```sql
SELECT ROUND(AVG(resumen.total_coberturas), 2) AS promedio_coberturas_por_poliza
FROM (
    SELECT "NUM_POLIZA", COUNT(*) AS total_coberturas
    FROM "POLIZA_COBERTURA"
    GROUP BY "NUM_POLIZA"
) AS resumen;
```
- **Resultado (`seguros_db`):**
```text
promedio_coberturas_por_poliza 
--------------------------------
                           1.40
(1 row)
```
- **Comprobación:** Las 5 pólizas tienen (3, 1, 1, 1, 1) coberturas; su suma es 7 y 7/5 = 1.40, imposible en una sola consulta sin tabla derivada o CTE.

### 21. ¿Qué clientes han generado pagos de reclamación superiores al doble de su prima total?

- **Archivo:** [`consultas/21-subconsulta-from-2.sql`](consultas/21-subconsulta-from-2.sql)
- **Sentencia:**
```sql
SELECT c."ID_CLIENTE", c.nombre, p."NUM_POLIZA", p.prima_total, pagos.total_pagado
FROM "CLIENTE" c
INNER JOIN "POLIZA" p ON c."ID_CLIENTE" = p."ID_CLIENTE"
INNER JOIN (
    SELECT "NUM_POLIZA", SUM(monto) AS total_pagado
    FROM "PAGO_RECLAMACION"
    GROUP BY "NUM_POLIZA"
) AS pagos ON p."NUM_POLIZA" = pagos."NUM_POLIZA"
WHERE pagos.total_pagado > 2 * p.prima_total
ORDER BY c."ID_CLIENTE";
```
- **Resultado (`seguros_db`):**
```text
ID_CLIENTE |       nombre        |  NUM_POLIZA  | prima_total | total_pagado 
------------+---------------------+--------------+-------------+--------------
          1 | Juan Pérez          | POL-2020-001 |    12500.00 |     30000.00
          2 | María Rodríguez     | POL-2020-002 |    12500.00 |     30000.00
          3 | Ernesto García      | POL-2020-003 |    12500.00 |     30000.00
          4 | Patricia López      | POL-2020-004 |    12500.00 |     30000.00
          5 | Guillermo Hernández | POL-2020-005 |    12500.00 |     30000.00
(5 rows)
```
- **Comprobación:** Cada póliza tiene prima_total = 12500 (doble = 25000) y pagos acumulados = 30000 en PAGO_RECLAMACION, por lo que las 5 cumplen.

## Subconsultas correlacionadas

### 22. ¿Qué clientes tienen más de un número telefónico distinto registrado (EXISTS correlacionado)?

- **Archivo:** [`consultas/22-correlacionada-exists.sql`](consultas/22-correlacionada-exists.sql)
- **Sentencia:**
```sql
SELECT c."ID_CLIENTE", c.nombre
FROM "CLIENTE" c
WHERE EXISTS (
    SELECT 1
    FROM "CLIENTE_TELEFONO" t1
    JOIN "CLIENTE_TELEFONO" t2
      ON t1."ID_CLIENTE" = t2."ID_CLIENTE"
     AND t1.telefono <> t2.telefono
    WHERE t1."ID_CLIENTE" = c."ID_CLIENTE"
)
ORDER BY c."ID_CLIENTE";
```
- **Resultado (`seguros_db`):**
```text
ID_CLIENTE |     nombre      
------------+-----------------
          1 | Juan Pérez
          2 | María Rodríguez
          3 | Ernesto García
(3 rows)
```
- **Comprobación:** En CLIENTE_TELEFONO los clientes 1, 2 y 3 tienen 2 teléfonos y los clientes 4 y 5 solo 1.

### 23. ¿Qué talleres no tienen ninguna reparación registrada (NOT EXISTS correlacionado)?

- **Archivo:** [`consultas/23-correlacionada-not-exists.sql`](consultas/23-correlacionada-not-exists.sql)
- **Sentencia:**
```sql
SELECT t."RFC_TALLER", t.nombre
FROM "TALLER" t
WHERE NOT EXISTS (
    SELECT 1
    FROM "REPARA" r
    WHERE r."RFC_TALLER" = t."RFC_TALLER"
)
ORDER BY t."RFC_TALLER";
```
- **Resultado (`seguros_db`):**
```text
RFC_TALLER   |           nombre           
---------------+----------------------------
 TALL880303DEF | MotoServicio Especializado
(1 row)
```
- **Comprobación:** REPARA solo referencia a TALL900101ABC y TALL950202XYZ, dejando fuera únicamente a TALL880303DEF.

### 24. ¿Qué pólizas cuentan con todas las coberturas del catálogo (doble NOT EXISTS para «todos»)?

- **Archivo:** [`consultas/24-correlacionada-todos.sql`](consultas/24-correlacionada-todos.sql)
- **Sentencia:**
```sql
SELECT p."NUM_POLIZA"
FROM "POLIZA" p
WHERE NOT EXISTS (
    SELECT 1
    FROM "COBERTURA" c
    WHERE NOT EXISTS (
        SELECT 1
        FROM "POLIZA_COBERTURA" pc
        WHERE pc."NUM_POLIZA" = p."NUM_POLIZA"
          AND pc."ID_COBERTURA" = c."ID_COBERTURA"
    )
)
ORDER BY p."NUM_POLIZA";
```
- **Resultado (`seguros_db`):**
```text
NUM_POLIZA  
--------------
 POL-2020-001
(1 row)
```
- **Comprobación:** Solo POL-2020-001 posee las 3 coberturas (1, 2 y 3) existentes en COBERTURA.

## Consultas analíticas

### 25. ¿Cuál es el resumen de coberturas y monto pagado por cliente usando expresiones WITH (CTE)?

- **Archivo:** [`consultas/25-analitica-with.sql`](consultas/25-analitica-with.sql)
- **Sentencia:**
```sql
WITH coberturas_poliza AS (
    SELECT "NUM_POLIZA", COUNT(*) AS num_coberturas
    FROM "POLIZA_COBERTURA"
    GROUP BY "NUM_POLIZA"
),
pagos_poliza AS (
    SELECT "NUM_POLIZA", COUNT(*) AS num_pagos, SUM(monto) AS monto_total
    FROM "PAGO_RECLAMACION"
    GROUP BY "NUM_POLIZA"
)
SELECT c.nombre, p."NUM_POLIZA", cp.num_coberturas, pp.num_pagos, pp.monto_total
FROM "CLIENTE" c
JOIN "POLIZA" p ON c."ID_CLIENTE" = p."ID_CLIENTE"
LEFT JOIN coberturas_poliza cp ON p."NUM_POLIZA" = cp."NUM_POLIZA"
LEFT JOIN pagos_poliza pp ON p."NUM_POLIZA" = pp."NUM_POLIZA"
ORDER BY cp.num_coberturas DESC, p."NUM_POLIZA";
```
- **Resultado (`seguros_db`):**
```text
nombre        |  NUM_POLIZA  | num_coberturas | num_pagos | monto_total 
---------------------+--------------+----------------+-----------+-------------
 Juan Pérez          | POL-2020-001 |              3 |         2 |    30000.00
 María Rodríguez     | POL-2020-002 |              1 |         2 |    30000.00
 Ernesto García      | POL-2020-003 |              1 |         2 |    30000.00
 Patricia López      | POL-2020-004 |              1 |         2 |    30000.00
 Guillermo Hernández | POL-2020-005 |              1 |         2 |    30000.00
(5 rows)
```
- **Comprobación:** La suma de num_coberturas da 7 y la de num_pagos da 10 (150,000.00 total), coincidiendo exactamente con las tablas base.

### 26. ¿Cómo se clasifican los vehículos del más reciente al más antiguo dentro de cada tipo usando RANK()?

- **Archivo:** [`consultas/26-analitica-ventana-1.sql`](consultas/26-analitica-ventana-1.sql)
- **Sentencia:**
```sql
SELECT
    tipo_vehiculo,
    "MATRICULA",
    modelo,
    anio,
    RANK() OVER (PARTITION BY tipo_vehiculo ORDER BY anio DESC) AS rango_reciente
FROM "VEHICULO"
ORDER BY tipo_vehiculo, rango_reciente, "MATRICULA";
```
- **Resultado (`seguros_db`):**
```text
tipo_vehiculo | MATRICULA | modelo  | anio | rango_reciente 
---------------+-----------+---------+------+----------------
 AUTOMOVIL     | VWX-34-56 | Elantra | 2019 |              1
 AUTOMOVIL     | ABC-12-34 | Corolla | 2018 |              2
 AUTOMOVIL     | DEF-90-12 | Focus   | 2018 |              2
 AUTOMOVIL     | MNO-12-34 | Sentra  | 2016 |              4
 AUTOMOVIL     | STU-90-12 | Jetta   | 2015 |              5
 AUTOMOVIL     | XYZ-56-78 | Civic   | 2007 |              6
 AUTOMOVIL     | PQR-56-78 | Mazda3  | 2005 |              7
 AUTOMOVIL     | GHI-34-56 | Cruze   | 2004 |              8
 MOTOCICLETA   | YZA-78-90 | CBR500R | 2020 |              1
 MOTOCICLETA   | JKL-78-90 | YZF-R3  | 2016 |              2
(10 rows)
```
- **Comprobación:** En AUTOMOVIL (8 filas) el 2019 es rango 1 y los dos de 2018 empatan en rango 2; en MOTOCICLETA (2 filas) 2020 es rango 1 y 2016 rango 2.

### 27. ¿Cuál es el acumulado progresivo de pagos de reclamaciones ordenados por identificador de pago usando SUM() OVER?

- **Archivo:** [`consultas/27-analitica-ventana-2.sql`](consultas/27-analitica-ventana-2.sql)
- **Sentencia:**
```sql
SELECT
    "ID_PAGO_REC",
    "NUM_POLIZA",
    monto,
    SUM(monto) OVER (ORDER BY "ID_PAGO_REC") AS monto_acumulado
FROM "PAGO_RECLAMACION"
ORDER BY "ID_PAGO_REC";
```
- **Resultado (`seguros_db`):**
```text
ID_PAGO_REC |  NUM_POLIZA  |  monto   | monto_acumulado 
-------------+--------------+----------+-----------------
           1 | POL-2020-002 | 15000.00 |        15000.00
           2 | POL-2020-003 | 15000.00 |        30000.00
           3 | POL-2020-004 | 15000.00 |        45000.00
           4 | POL-2020-005 | 15000.00 |        60000.00
           5 | POL-2020-001 | 15000.00 |        75000.00
           6 | POL-2020-002 | 15000.00 |        90000.00
           7 | POL-2020-003 | 15000.00 |       105000.00
           8 | POL-2020-004 | 15000.00 |       120000.00
           9 | POL-2020-005 | 15000.00 |       135000.00
          10 | POL-2020-001 | 15000.00 |       150000.00
(10 rows)
```
- **Comprobación:** Los 10 pagos son de 15000.00 cada uno, por lo que el acumulado avanza en incrementos de 15000 hasta llegar a 150000.00.
