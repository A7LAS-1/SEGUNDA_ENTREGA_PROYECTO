-- Consulta 10: ¿Qué pólizas acumulan un monto total pagado en reclamaciones de al menos 30,000?
SELECT "NUM_POLIZA", COUNT(*) AS num_pagos, SUM(monto) AS monto_total
FROM "PAGO_RECLAMACION"
GROUP BY "NUM_POLIZA"
HAVING SUM(monto) >= 30000
ORDER BY "NUM_POLIZA";
