-- Consulta 19: ¿Qué vehículos tienen un año estrictamente mayor que todos los automóviles registrados (subconsulta con ALL)?
SELECT "MATRICULA", tipo_vehiculo, modelo, anio
FROM "VEHICULO"
WHERE anio > ALL (
    SELECT anio
    FROM "VEHICULO"
    WHERE tipo_vehiculo = 'AUTOMOVIL'
)
ORDER BY "MATRICULA";
