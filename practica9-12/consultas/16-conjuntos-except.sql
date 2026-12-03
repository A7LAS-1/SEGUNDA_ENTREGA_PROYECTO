-- Consulta 16: ¿Qué matrículas de vehículos registrados nunca han ingresado a reparación (EXCEPT)?
SELECT "MATRICULA" FROM "VEHICULO"
EXCEPT
SELECT "MATRICULA" FROM "REPARA"
ORDER BY "MATRICULA";
