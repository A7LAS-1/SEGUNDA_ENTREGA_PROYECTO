-- Consulta 18: ¿Qué clientes tienen registrado al menos un número telefónico que inicia con '56' (subconsulta de varias filas con IN)?
SELECT "ID_CLIENTE", nombre
FROM "CLIENTE"
WHERE "ID_CLIENTE" IN (
    SELECT "ID_CLIENTE"
    FROM "CLIENTE_TELEFONO"
    WHERE telefono LIKE '56%'
)
ORDER BY "ID_CLIENTE";
