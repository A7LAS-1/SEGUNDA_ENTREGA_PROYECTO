-- Consulta 11: ¿Qué póliza corresponde a cada cliente registrado (reunión interna)?
SELECT c."ID_CLIENTE", c.nombre, p."NUM_POLIZA", p.prima_total
FROM "CLIENTE" c
INNER JOIN "POLIZA" p ON c."ID_CLIENTE" = p."ID_CLIENTE"
ORDER BY c."ID_CLIENTE";
