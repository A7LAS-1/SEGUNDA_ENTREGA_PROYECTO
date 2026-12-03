-- Consulta 3: ¿Qué accidentes ocurrieron en alguna localidad de Texas?
SELECT "ID_ACCIDENTE", fecha, lugar
FROM "ACCIDENTE"
WHERE lugar LIKE '%Texas%'
ORDER BY "ID_ACCIDENTE";
