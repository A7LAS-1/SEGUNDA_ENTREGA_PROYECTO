-- Consulta 5: ¿Qué vehículos no tienen ninguna reparación asociada al evaluarlos con IS NULL y COALESCE?
SELECT v."MATRICULA", v.modelo, COALESCE(r."FOLIO_REPARACION", 'SIN_REPARACION') AS estado_reparacion
FROM "VEHICULO" v
LEFT JOIN "REPARA" r ON v."MATRICULA" = r."MATRICULA"
WHERE r."MATRICULA" IS NULL
ORDER BY v."MATRICULA";
