-- =============================================================================
-- 007-disparadores.sql
-- Ejercicio 4.2: Disparadores del proyecto propio (seguros_db)
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Disparador BEFORE: Validación de pagos sobre reclamaciones
-- Regla de dominio: No se pueden registrar ni modificar pagos con monto <= 0
-- ni sobre reclamaciones cuyo estado sea RECHAZADA o CANCELADA.
-- Nivel: FOR EACH ROW (inspecciona cada fila entrante en PAGO_RECLAMACION).
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_validar_pago_reclamacion()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado VARCHAR(30);
BEGIN
    IF NEW."monto" IS NULL OR NEW."monto" <= 0 THEN
        RAISE EXCEPTION 'Regla de negocio violada: el monto del pago debe ser mayor a 0.00 (recibido: %).', NEW."monto";
    END IF;

    SELECT r."estado"
      INTO v_estado
      FROM "RECLAMACION" r
     WHERE r."ID_ACCIDENTE" = NEW."ID_ACCIDENTE"
       AND r."NUM_POLIZA" = NEW."NUM_POLIZA"
       AND r."NUM_DE_PAGO" = NEW."NUM_DE_PAGO";

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Regla de negocio violada: la reclamación (%, %, %) no existe.',
            NEW."ID_ACCIDENTE", NEW."NUM_POLIZA", NEW."NUM_DE_PAGO";
    END IF;

    IF v_estado IN ('RECHAZADA', 'CANCELADA') THEN
        RAISE EXCEPTION 'Regla de negocio violada: no se permiten pagos para la reclamación (%, %, %) porque su estado es %.',
            NEW."ID_ACCIDENTE", NEW."NUM_POLIZA", NEW."NUM_DE_PAGO", v_estado;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validar_pago_reclamacion ON "PAGO_RECLAMACION";
CREATE TRIGGER trg_validar_pago_reclamacion
BEFORE INSERT OR UPDATE ON "PAGO_RECLAMACION"
FOR EACH ROW
EXECUTE FUNCTION fn_validar_pago_reclamacion();


-- -----------------------------------------------------------------------------
-- 2. Disparador AFTER de auditoría sobre POLIZA
-- Regla de dominio: Toda inserción, actualización o eliminación de pólizas debe
-- quedar registrada con usuario, marca de tiempo y valores antes/después.
-- Nivel: FOR EACH ROW (requiere OLD y NEW por cada tupla modificada).
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS "AUDITORIA_POLIZA" (
    id_auditoria BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    tabla_afectada VARCHAR(60) NOT NULL,
    operacion VARCHAR(10) NOT NULL,
    clave_registro VARCHAR(100) NOT NULL,
    usuario_bd NAME NOT NULL DEFAULT CURRENT_USER,
    fecha_hora TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    datos_anteriores JSONB,
    datos_nuevos JSONB
);

CREATE OR REPLACE FUNCTION fn_auditoria_poliza()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO "AUDITORIA_POLIZA" (
            tabla_afectada, operacion, clave_registro, usuario_bd, fecha_hora, datos_anteriores, datos_nuevos
        ) VALUES (
            TG_TABLE_NAME, TG_OP, NEW."NUM_POLIZA", CURRENT_USER, CURRENT_TIMESTAMP, NULL, to_jsonb(NEW)
        );
        RETURN NEW;
    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO "AUDITORIA_POLIZA" (
            tabla_afectada, operacion, clave_registro, usuario_bd, fecha_hora, datos_anteriores, datos_nuevos
        ) VALUES (
            TG_TABLE_NAME, TG_OP, NEW."NUM_POLIZA", CURRENT_USER, CURRENT_TIMESTAMP, to_jsonb(OLD), to_jsonb(NEW)
        );
        RETURN NEW;
    ELSIF TG_OP = 'DELETE' THEN
        INSERT INTO "AUDITORIA_POLIZA" (
            tabla_afectada, operacion, clave_registro, usuario_bd, fecha_hora, datos_anteriores, datos_nuevos
        ) VALUES (
            TG_TABLE_NAME, TG_OP, OLD."NUM_POLIZA", CURRENT_USER, CURRENT_TIMESTAMP, to_jsonb(OLD), NULL
        );
        RETURN OLD;
    END IF;
    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_auditoria_poliza ON "POLIZA";
CREATE TRIGGER trg_auditoria_poliza
AFTER INSERT OR UPDATE OR DELETE ON "POLIZA"
FOR EACH ROW
EXECUTE FUNCTION fn_auditoria_poliza();


-- -----------------------------------------------------------------------------
-- 3. Disparador de dato derivado: total_pagado en RECLAMACION
-- Regla de dominio: Mantener sincronizado el monto acumulado pagado por cada
-- reclamación ante altas, bajas o cambios de monto/referencia en PAGO_RECLAMACION.
-- Nivel: FOR EACH ROW (recalcula únicamente la(s) reclamación(es) afectada(s)).
-- -----------------------------------------------------------------------------
ALTER TABLE "RECLAMACION"
    ADD COLUMN IF NOT EXISTS "total_pagado" NUMERIC(12,2) NOT NULL DEFAULT 0.00;

-- Inicialización consistente con los pagos existentes
UPDATE "RECLAMACION" r
   SET "total_pagado" = COALESCE((
       SELECT SUM(p."monto")
         FROM "PAGO_RECLAMACION" p
        WHERE p."ID_ACCIDENTE" = r."ID_ACCIDENTE"
          AND p."NUM_POLIZA" = r."NUM_POLIZA"
          AND p."NUM_DE_PAGO" = r."NUM_DE_PAGO"
   ), 0.00);

CREATE OR REPLACE FUNCTION fn_actualizar_total_pagado()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        UPDATE "RECLAMACION" r
           SET "total_pagado" = COALESCE((
               SELECT SUM(p."monto")
                 FROM "PAGO_RECLAMACION" p
                WHERE p."ID_ACCIDENTE" = OLD."ID_ACCIDENTE"
                  AND p."NUM_POLIZA" = OLD."NUM_POLIZA"
                  AND p."NUM_DE_PAGO" = OLD."NUM_DE_PAGO"
           ), 0.00)
         WHERE r."ID_ACCIDENTE" = OLD."ID_ACCIDENTE"
           AND r."NUM_POLIZA" = OLD."NUM_POLIZA"
           AND r."NUM_DE_PAGO" = OLD."NUM_DE_PAGO";
    END IF;

    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        UPDATE "RECLAMACION" r
           SET "total_pagado" = COALESCE((
               SELECT SUM(p."monto")
                 FROM "PAGO_RECLAMACION" p
                WHERE p."ID_ACCIDENTE" = NEW."ID_ACCIDENTE"
                  AND p."NUM_POLIZA" = NEW."NUM_POLIZA"
                  AND p."NUM_DE_PAGO" = NEW."NUM_DE_PAGO"
           ), 0.00)
         WHERE r."ID_ACCIDENTE" = NEW."ID_ACCIDENTE"
           AND r."NUM_POLIZA" = NEW."NUM_POLIZA"
           AND r."NUM_DE_PAGO" = NEW."NUM_DE_PAGO";
    END IF;

    RETURN COALESCE(NEW, OLD);
END;
$$;

DROP TRIGGER IF EXISTS trg_actualizar_total_pagado ON "PAGO_RECLAMACION";
CREATE TRIGGER trg_actualizar_total_pagado
AFTER INSERT OR DELETE OR UPDATE OF "monto", "ID_ACCIDENTE", "NUM_POLIZA", "NUM_DE_PAGO" ON "PAGO_RECLAMACION"
FOR EACH ROW
EXECUTE FUNCTION fn_actualizar_total_pagado();


-- -----------------------------------------------------------------------------
-- 4. Disparador BEFORE: Integridad de subtipos disjuntos de vehículo
-- Regla de dominio: Una fila en AUTOMOVIL debe corresponder a un VEHICULO con
-- tipo_vehiculo = 'AUTOMOVIL' y no existir en MOTOCICLETA, y viceversa.
-- Nivel: FOR EACH ROW (valida cada inserción o actualización en las tablas subtipo).
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_validar_subtipo_vehiculo()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_subtipo_esperado TEXT := TG_ARGV[0];
    v_tipo_vehiculo TEXT;
BEGIN
    SELECT v."tipo_vehiculo"::text
      INTO v_tipo_vehiculo
      FROM "VEHICULO" v
     WHERE v."MATRICULA" = NEW."MATRICULA";

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Regla de negocio violada: el vehículo % no existe en VEHICULO.', NEW."MATRICULA";
    END IF;

    IF v_tipo_vehiculo <> v_subtipo_esperado THEN
        RAISE EXCEPTION 'Regla de negocio violada: el vehículo % tiene tipo_vehiculo = %, no puede registrarse en %.',
            NEW."MATRICULA", v_tipo_vehiculo, v_subtipo_esperado;
    END IF;

    IF v_subtipo_esperado = 'AUTOMOVIL' THEN
        IF EXISTS (SELECT 1 FROM "MOTOCICLETA" m WHERE m."MATRICULA" = NEW."MATRICULA") THEN
            RAISE EXCEPTION 'Regla de negocio violada: el vehículo % ya existe en MOTOCICLETA y no puede registrarse en AUTOMOVIL.',
                NEW."MATRICULA";
        END IF;
    ELSIF v_subtipo_esperado = 'MOTOCICLETA' THEN
        IF EXISTS (SELECT 1 FROM "AUTOMOVIL" a WHERE a."MATRICULA" = NEW."MATRICULA") THEN
            RAISE EXCEPTION 'Regla de negocio violada: el vehículo % ya existe en AUTOMOVIL y no puede registrarse en MOTOCICLETA.',
                NEW."MATRICULA";
        END IF;
    ELSE
        RAISE EXCEPTION 'Configuración inválida de disparador: subtipo esperado no reconocido (%).', v_subtipo_esperado;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validar_subtipo_automovil ON "AUTOMOVIL";
CREATE TRIGGER trg_validar_subtipo_automovil
BEFORE INSERT OR UPDATE ON "AUTOMOVIL"
FOR EACH ROW
EXECUTE FUNCTION fn_validar_subtipo_vehiculo('AUTOMOVIL');

DROP TRIGGER IF EXISTS trg_validar_subtipo_motocicleta ON "MOTOCICLETA";
CREATE TRIGGER trg_validar_subtipo_motocicleta
BEFORE INSERT OR UPDATE ON "MOTOCICLETA"
FOR EACH ROW
EXECUTE FUNCTION fn_validar_subtipo_vehiculo('MOTOCICLETA');
