-- Consulta 6: ¿Cuántas coberturas existen y cuál es la suma, promedio, mínimo y máximo de su suma asegurada máxima?
SELECT
    COUNT(*) AS total_coberturas,
    SUM(suma_asegurada_max) AS suma_total,
    ROUND(AVG(suma_asegurada_max), 2) AS promedio,
    MIN(suma_asegurada_max) AS minimo,
    MAX(suma_asegurada_max) AS maximo
FROM "COBERTURA";
