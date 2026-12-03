-- Consulta 9: ¿Qué años tienen al menos dos vehículos de tipo AUTOMOVIL registrados (diferencia entre WHERE y HAVING)?
SELECT anio, COUNT(*) AS cantidad_autos
FROM "VEHICULO"
WHERE tipo_vehiculo = 'AUTOMOVIL'
GROUP BY anio
HAVING COUNT(*) >= 2
ORDER BY anio;
