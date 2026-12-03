-- Consulta 17: ¿Qué coberturas tienen una suma asegurada máxima superior al promedio del catálogo (subconsulta de una fila)?
SELECT "ID_COBERTURA", descripcion, suma_asegurada_max
FROM "COBERTURA"
WHERE suma_asegurada_max > (
    SELECT AVG(suma_asegurada_max)
    FROM "COBERTURA"
)
ORDER BY "ID_COBERTURA";
