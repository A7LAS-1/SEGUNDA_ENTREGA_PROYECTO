-- Consulta 8: ¿Qué pólizas tienen contratadas más de una cobertura?
SELECT "NUM_POLIZA", COUNT(*) AS total_coberturas
FROM "POLIZA_COBERTURA"
GROUP BY "NUM_POLIZA"
HAVING COUNT(*) > 1
ORDER BY "NUM_POLIZA";
