-- Consulta 26: ¿Cómo se clasifican los vehículos del más reciente al más antiguo dentro de cada tipo usando RANK()?
SELECT
    tipo_vehiculo,
    "MATRICULA",
    modelo,
    anio,
    RANK() OVER (PARTITION BY tipo_vehiculo ORDER BY anio DESC) AS rango_reciente
FROM "VEHICULO"
ORDER BY tipo_vehiculo, rango_reciente, "MATRICULA";
