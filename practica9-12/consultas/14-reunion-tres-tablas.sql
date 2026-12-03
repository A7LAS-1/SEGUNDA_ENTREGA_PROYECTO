-- Consulta 14: ¿Qué cliente, póliza, estado de reclamación y lugar de accidente corresponden a cada siniestro (reunión de 4 tablas)?
SELECT c.nombre, p."NUM_POLIZA", r."NUM_DE_PAGO", r.estado, a.lugar
FROM "CLIENTE" c
INNER JOIN "POLIZA" p ON c."ID_CLIENTE" = p."ID_CLIENTE"
INNER JOIN "RECLAMACION" r ON p."NUM_POLIZA" = r."NUM_POLIZA"
INNER JOIN "ACCIDENTE" a ON r."ID_ACCIDENTE" = a."ID_ACCIDENTE"
ORDER BY a."ID_ACCIDENTE";
