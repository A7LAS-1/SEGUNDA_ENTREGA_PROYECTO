-- Consulta 2: ¿Cuál es el listado de vehículos ordenado por tipo ascendente, año descendente y matrícula ascendente?
SELECT "MATRICULA", tipo_vehiculo, modelo, anio
FROM "VEHICULO"
ORDER BY tipo_vehiculo ASC, anio DESC, "MATRICULA" ASC;
