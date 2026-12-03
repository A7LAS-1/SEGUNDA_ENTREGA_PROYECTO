-- Consulta 24: ¿Qué pólizas cuentan con todas las coberturas del catálogo (doble NOT EXISTS para «todos»)?
SELECT p."NUM_POLIZA"
FROM "POLIZA" p
WHERE NOT EXISTS (
    SELECT 1
    FROM "COBERTURA" c
    WHERE NOT EXISTS (
        SELECT 1
        FROM "POLIZA_COBERTURA" pc
        WHERE pc."NUM_POLIZA" = p."NUM_POLIZA"
          AND pc."ID_COBERTURA" = c."ID_COBERTURA"
    )
)
ORDER BY p."NUM_POLIZA";
