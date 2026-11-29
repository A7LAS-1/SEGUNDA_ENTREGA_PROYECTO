\pset border 2
\echo '======================================================================'
\echo 'CONSULTA 01: Automoviles modelo 2020 o mas recientes'
\echo 'Algebra: pi MATRICULA, modelo, anio (sigma tipo_vehiculo = AUTOMOVIL and anio >= 2020 (VEHICULO))'
\echo '======================================================================'
SELECT DISTINCT "MATRICULA", "modelo", "anio"
FROM "VEHICULO"
WHERE "tipo_vehiculo" = 'AUTOMOVIL' AND "anio" >= 2020;

\echo '======================================================================'
\echo 'CONSULTA 02: Polizas con prima superior a $10,000'
\echo 'Algebra: pi NUM_POLIZA, ID_CLIENTE, prima_total (sigma prima_total > 10000 (POLIZA))'
\echo '======================================================================'
SELECT DISTINCT "NUM_POLIZA", "ID_CLIENTE", "prima_total"
FROM "POLIZA"
WHERE "prima_total" > 10000.00;

\echo '======================================================================'
\echo 'CONSULTA 03: Reclamaciones aprobadas o pagadas'
\echo 'Algebra: pi ID_ACCIDENTE, NUM_POLIZA, NUM_DE_PAGO, estado (sigma estado = APROBADA or estado = PAGADA (RECLAMACION))'
\echo '======================================================================'
SELECT DISTINCT "ID_ACCIDENTE", "NUM_POLIZA", "NUM_DE_PAGO", "estado"
FROM "RECLAMACION"
WHERE "estado" IN ('APROBADA', 'PAGADA');

\echo '======================================================================'
\echo 'CONSULTA 04 (UNION): Matriculas especializadas como automovil o motocicleta'
\echo 'Algebra: pi MATRICULA (AUTOMOVIL) union pi MATRICULA (MOTOCICLETA)'
\echo '======================================================================'
SELECT "MATRICULA" FROM "AUTOMOVIL"
UNION
SELECT "MATRICULA" FROM "MOTOCICLETA";

\echo '======================================================================'
\echo 'CONSULTA 05 (DIFERENCIA): Vehiculos asegurados sin siniestros registrados'
\echo 'Algebra: pi MATRICULA (VEHICULO) - pi MATRICULA (VEHICULO_ACCIDENTE)'
\echo '======================================================================'
SELECT "MATRICULA" FROM "VEHICULO"
EXCEPT
SELECT "MATRICULA" FROM "VEHICULO_ACCIDENTE";

\echo '======================================================================'
\echo 'CONSULTA 06 (INTERSECCION): Automoviles involucrados en algun accidente'
\echo 'Algebra: pi MATRICULA (AUTOMOVIL) intersect pi MATRICULA (VEHICULO_ACCIDENTE)'
\echo '======================================================================'
SELECT "MATRICULA" FROM "AUTOMOVIL"
INTERSECT
SELECT "MATRICULA" FROM "VEHICULO_ACCIDENTE";

\echo '======================================================================'
\echo 'CONSULTA 07 (PRODUCTO CARTESIANO): Combinacion cliente x cobertura'
\echo 'Algebra: pi ID_CLIENTE, nombre, ID_COBERTURA, descripcion (CLIENTE cross join COBERTURA)'
\echo '======================================================================'
SELECT DISTINCT c."ID_CLIENTE", c."nombre", cob."ID_COBERTURA", cob."descripcion"
FROM "CLIENTE" c
CROSS JOIN "COBERTURA" cob;

\echo '======================================================================'
\echo 'CONSULTA 08 (REUNION NATURAL): Clientes con su ciudad de residencia'
\echo 'Algebra: pi ID_CLIENTE, nombre, codigo_postal, ciudad (CLIENTE join CODIGO_POSTAL)'
\echo '======================================================================'
SELECT DISTINCT "ID_CLIENTE", "nombre", "codigo_postal", "ciudad"
FROM "CLIENTE"
NATURAL JOIN "CODIGO_POSTAL";

\echo '======================================================================'
\echo 'CONSULTA 09 (REUNION THETA): Automoviles de 4 puertas'
\echo 'Algebra: pi VEHICULO.MATRICULA, modelo, anio, tipo_transmision (VEHICULO join VEHICULO.MATRICULA = AUTOMOVIL.MATRICULA and num_puertas = 4 AUTOMOVIL)'
\echo '======================================================================'
SELECT DISTINCT v."MATRICULA", v."modelo", v."anio", a."tipo_transmision"
FROM "VEHICULO" v
JOIN "AUTOMOVIL" a ON v."MATRICULA" = a."MATRICULA" AND a."num_puertas" = 4;

\echo '======================================================================'
\echo 'CONSULTA 10 (REUNION EXTERNA): Todos los clientes y sus polizas'
\echo 'Algebra: pi ID_CLIENTE, nombre, NUM_POLIZA, prima_total (CLIENTE left outer join POLIZA)'
\echo '======================================================================'
SELECT DISTINCT c."ID_CLIENTE", c."nombre", p."NUM_POLIZA", p."prima_total"
FROM "CLIENTE" c
LEFT JOIN "POLIZA" p ON c."ID_CLIENTE" = p."ID_CLIENTE";

\echo '======================================================================'
\echo 'CONSULTA 11 (AGREGACION 1): Vehiculos y anio promedio por marca'
\echo 'Algebra: gamma marca; count(MATRICULA)->total_vehiculos, avg(anio)->anio_promedio (VEHICULO join CATALOGO_MODELO)'
\echo '======================================================================'
SELECT cm."marca", COUNT(v."MATRICULA") AS total_vehiculos, ROUND(AVG(v."anio"), 2) AS anio_promedio
FROM "VEHICULO" v
JOIN "CATALOGO_MODELO" cm ON v."modelo" = cm."modelo"
GROUP BY cm."marca";

\echo '======================================================================'
\echo 'CONSULTA 12 (AGREGACION 2): Pagos y monto acumulado por poliza'
\echo 'Algebra: gamma NUM_POLIZA; count(ID_PAGO_REC)->num_pagos, sum(monto)->monto_total_pagado (PAGO_RECLAMACION)'
\echo '======================================================================'
SELECT "NUM_POLIZA", COUNT("ID_PAGO_REC") AS num_pagos, SUM("monto") AS monto_total_pagado
FROM "PAGO_RECLAMACION"
GROUP BY "NUM_POLIZA";

\echo '======================================================================'
\echo 'CONSULTA 13 (DIVISION): Polizas con TODAS las coberturas del catalogo'
\echo 'Algebra: pi NUM_POLIZA, ID_COBERTURA (POLIZA_COBERTURA) / pi ID_COBERTURA (COBERTURA)'
\echo '======================================================================'
SELECT DISTINCT p."NUM_POLIZA"
FROM "POLIZA_COBERTURA" p
WHERE NOT EXISTS (
    SELECT c."ID_COBERTURA"
    FROM "COBERTURA" c
    WHERE NOT EXISTS (
        SELECT 1
        FROM "POLIZA_COBERTURA" pc
        WHERE pc."NUM_POLIZA" = p."NUM_POLIZA"
          AND pc."ID_COBERTURA" = c."ID_COBERTURA"
    )
);