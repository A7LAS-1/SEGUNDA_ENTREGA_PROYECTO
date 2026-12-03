-- Consulta 21: ¿Qué clientes han generado pagos de reclamación superiores al doble de su prima total?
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
