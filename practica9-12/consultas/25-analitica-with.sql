-- Consulta 25: ¿Cuál es el resumen de coberturas y monto pagado por cliente usando expresiones WITH (CTE)?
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
