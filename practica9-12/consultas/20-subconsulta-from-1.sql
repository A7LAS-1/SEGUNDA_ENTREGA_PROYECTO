-- Consulta 20: ¿Cuál es el promedio de coberturas contratadas por póliza (requiere tabla derivada en FROM)?
SELECT ROUND(AVG(resumen.total_coberturas), 2) AS promedio_coberturas_por_poliza
FROM (
    SELECT "NUM_POLIZA", COUNT(*) AS total_coberturas
    FROM "POLIZA_COBERTURA"
    GROUP BY "NUM_POLIZA"
) AS resumen;
