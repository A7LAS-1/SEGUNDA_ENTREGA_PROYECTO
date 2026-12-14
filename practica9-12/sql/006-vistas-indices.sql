-- =============================================================================
-- 006-vistas-indices.sql
-- Vistas e índices permanentes del dominio Sistema de Seguros de Auto
-- =============================================================================

CREATE OR REPLACE VIEW vw_resumen_polizas_clientes AS
SELECT
    c."ID_CLIENTE",
    c."nombre" AS cliente,
    c."rfc",
    cp."ciudad",
    p."NUM_POLIZA",
    p."fecha_inicio",
    p."fecha_fin",
    p."prima_total",
    COUNT(pc."ID_COBERTURA") AS total_coberturas
FROM "CLIENTE" c
JOIN "CODIGO_POSTAL" cp ON c."codigo_postal" = cp."codigo_postal"
JOIN "POLIZA" p ON c."ID_CLIENTE" = p."ID_CLIENTE"
LEFT JOIN "POLIZA_COBERTURA" pc ON p."NUM_POLIZA" = pc."NUM_POLIZA"
GROUP BY
    c."ID_CLIENTE",
    c."nombre",
    c."rfc",
    cp."ciudad",
    p."NUM_POLIZA",
    p."fecha_inicio",
    p."fecha_fin",
    p."prima_total";

CREATE OR REPLACE VIEW vw_siniestros_reclamaciones AS
SELECT
    a."ID_ACCIDENTE",
    a."fecha" AS fecha_accidente,
    a."lugar",
    r."NUM_POLIZA",
    r."NUM_DE_PAGO",
    r."estado",
    COALESCE(pag."monto_acumulado_pagos", 0.00) AS monto_acumulado_pagos,
    COALESCE(pag."cantidad_pagos", 0::BIGINT) AS cantidad_pagos,
    COALESCE(STRING_AGG(DISTINCT v."MATRICULA", ', '), 'SIN VEHICULO') AS matriculas_vehiculos,
    COALESCE(STRING_AGG(DISTINCT v."tipo_vehiculo"::text, ', '), 'SIN TIPO') AS tipos_vehiculos
FROM "ACCIDENTE" a
JOIN "RECLAMACION" r ON a."ID_ACCIDENTE" = r."ID_ACCIDENTE"
LEFT JOIN (
    SELECT
        pr."ID_ACCIDENTE",
        pr."NUM_POLIZA",
        pr."NUM_DE_PAGO",
        SUM(pr."monto") AS monto_acumulado_pagos,
        COUNT(pr."ID_PAGO_REC") AS cantidad_pagos
    FROM "PAGO_RECLAMACION" pr
    GROUP BY
        pr."ID_ACCIDENTE",
        pr."NUM_POLIZA",
        pr."NUM_DE_PAGO"
) pag
    ON r."ID_ACCIDENTE" = pag."ID_ACCIDENTE"
   AND r."NUM_POLIZA" = pag."NUM_POLIZA"
   AND r."NUM_DE_PAGO" = pag."NUM_DE_PAGO"
LEFT JOIN "VEHICULO_ACCIDENTE" va ON a."ID_ACCIDENTE" = va."ID_ACCIDENTE"
LEFT JOIN "VEHICULO" v ON va."MATRICULA" = v."MATRICULA"
GROUP BY
    a."ID_ACCIDENTE",
    a."fecha",
    a."lugar",
    r."NUM_POLIZA",
    r."NUM_DE_PAGO",
    r."estado",
    pag."monto_acumulado_pagos",
    pag."cantidad_pagos";

CREATE INDEX IF NOT EXISTS idx_poliza_id_cliente
    ON "POLIZA" ("ID_CLIENTE");

CREATE INDEX IF NOT EXISTS idx_reclamacion_estado
    ON "RECLAMACION" ("estado");

CREATE INDEX IF NOT EXISTS idx_pago_reclamacion_fecha
    ON "PAGO_RECLAMACION" ("fecha_pago");
