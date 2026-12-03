-- Consulta 15: ¿Qué matrículas pertenecen al conjunto de automóviles o al conjunto de motocicletas (UNION)?
SELECT "MATRICULA", 'AUTOMOVIL' AS subtipo FROM "AUTOMOVIL"
UNION
SELECT "MATRICULA", 'MOTOCICLETA' AS subtipo FROM "MOTOCICLETA"
ORDER BY "MATRICULA";
