-- Consulta 4: ¿Qué vehículos de los modelos Corolla, Focus o CBR500R son del periodo 2015 a 2020?
SELECT "MATRICULA", modelo, anio
FROM "VEHICULO"
WHERE anio BETWEEN 2015 AND 2020
  AND modelo IN ('Corolla', 'Focus', 'CBR500R')
ORDER BY "MATRICULA";
