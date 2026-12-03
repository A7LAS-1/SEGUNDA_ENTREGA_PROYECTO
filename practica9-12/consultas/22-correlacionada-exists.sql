-- Consulta 22: ¿Qué clientes tienen más de un número telefónico distinto registrado (EXISTS correlacionado)?
SELECT c."ID_CLIENTE", c.nombre
FROM "CLIENTE" c
WHERE EXISTS (
    SELECT 1
    FROM "CLIENTE_TELEFONO" t1
    JOIN "CLIENTE_TELEFONO" t2
      ON t1."ID_CLIENTE" = t2."ID_CLIENTE"
     AND t1.telefono <> t2.telefono
    WHERE t1."ID_CLIENTE" = c."ID_CLIENTE"
)
ORDER BY c."ID_CLIENTE";
