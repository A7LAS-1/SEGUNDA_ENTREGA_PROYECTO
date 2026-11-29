-- ============================================================================
-- Migración 005: Datos complementarios para relaciones normalizadas (BCNF)
-- Puebla CLIENTE_TELEFONO, POLIZA_COBERTURA y REPARA usando registros existentes
-- ============================================================================

BEGIN;

-- 1. Teléfonos para los clientes existentes (cumple regex ^[0-9]{7,15}$)
INSERT INTO "CLIENTE_TELEFONO" ("ID_CLIENTE", "telefono")
SELECT "ID_CLIENTE", '55' || LPAD("ID_CLIENTE"::text, 8, '0')
FROM "CLIENTE"
ON CONFLICT DO NOTHING;

INSERT INTO "CLIENTE_TELEFONO" ("ID_CLIENTE", "telefono")
SELECT "ID_CLIENTE", '56' || LPAD("ID_CLIENTE"::text, 8, '0')
FROM "CLIENTE"
LIMIT 3
ON CONFLICT DO NOTHING;

-- 2. Coberturas por póliza:
-- Asigna TODAS las coberturas a la primera póliza (garantiza resultado en División)
INSERT INTO "POLIZA_COBERTURA" ("NUM_POLIZA", "ID_COBERTURA")
SELECT p."NUM_POLIZA", c."ID_COBERTURA"
FROM (SELECT "NUM_POLIZA" FROM "POLIZA" ORDER BY "NUM_POLIZA" LIMIT 1) p
CROSS JOIN "COBERTURA" c
ON CONFLICT DO NOTHING;

-- Asigna una cobertura parcial al resto de las pólizas
INSERT INTO "POLIZA_COBERTURA" ("NUM_POLIZA", "ID_COBERTURA")
SELECT p."NUM_POLIZA", c."ID_COBERTURA"
FROM "POLIZA" p
CROSS JOIN (SELECT "ID_COBERTURA" FROM "COBERTURA" ORDER BY "ID_COBERTURA" LIMIT 1) c
ON CONFLICT DO NOTHING;

-- 3. Órdenes de reparación en taller (REPARA)
INSERT INTO "REPARA" ("MATRICULA", "RFC_TALLER", "FOLIO_REPARACION", "fecha_ingreso")
SELECT v."MATRICULA", t."RFC_TALLER", r."FOLIO_REPARACION", CURRENT_TIMESTAMP
FROM (SELECT "MATRICULA" FROM "VEHICULO" LIMIT 5) v
CROSS JOIN (SELECT "RFC_TALLER" FROM "TALLER" LIMIT 2) t
CROSS JOIN (SELECT "FOLIO_REPARACION" FROM "REPARACION" LIMIT 1) r
LIMIT 10
ON CONFLICT DO NOTHING;

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE "CODIGO_POSTAL", "CATALOGO_MODELO" TO app_seguros;
ALTER ROLE app_seguros WITH LOGIN PASSWORD 'app_password_2026';
GRANT SELECT ON ALL TABLES IN SCHEMA public TO app_seguros;
COMMIT;