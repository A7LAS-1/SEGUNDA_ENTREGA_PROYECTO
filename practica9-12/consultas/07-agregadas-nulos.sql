-- Consulta 7: ¿Cómo se comportan COUNT(*), COUNT(col), SUM y AVG ante los NULL generados por un LEFT JOIN de talleres sin reparaciones?
SELECT
    COUNT(*) AS filas_totales_join,
    COUNT(r."FOLIO_REPARACION") AS reparaciones_no_nulas,
    SUM(rep.costo_estimado) AS costo_total,
    ROUND(AVG(rep.costo_estimado), 2) AS costo_promedio_sin_nulos
FROM "TALLER" t
LEFT JOIN "REPARA" r ON t."RFC_TALLER" = r."RFC_TALLER"
LEFT JOIN "REPARACION" rep ON r."FOLIO_REPARACION" = rep."FOLIO_REPARACION";
