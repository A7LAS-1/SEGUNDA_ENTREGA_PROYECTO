-- Consulta 23: ¿Qué talleres no tienen ninguna reparación registrada (NOT EXISTS correlacionado)?
SELECT t."RFC_TALLER", t.nombre
FROM "TALLER" t
WHERE NOT EXISTS (
    SELECT 1
    FROM "REPARA" r
    WHERE r."RFC_TALLER" = t."RFC_TALLER"
)
ORDER BY t."RFC_TALLER";
