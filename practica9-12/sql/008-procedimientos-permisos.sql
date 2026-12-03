-- =============================================================================
-- 008-procedimientos-permisos.sql
-- Ejercicios 4.3 y 4.4: Procedimientos almacenados, SECURITY DEFINER y permisos
-- =============================================================================

-- Sincronizar secuencias IDENTITY tras la carga de datos semilla con IDs explícitos
SELECT setval(
    pg_get_serial_sequence('"ACCIDENTE"', 'ID_ACCIDENTE'),
    COALESCE((SELECT MAX("ID_ACCIDENTE") FROM "ACCIDENTE"), 1)
);
SELECT setval(
    pg_get_serial_sequence('"COBERTURA"', 'ID_COBERTURA'),
    COALESCE((SELECT MAX("ID_COBERTURA") FROM "COBERTURA"), 1)
);

-- -----------------------------------------------------------------------------
-- Procedimiento 1 (4.3): Registro integral de siniestro y reclamación
-- Involucra: POLIZA, VEHICULO, ACCIDENTE, VEHICULO_ACCIDENTE, RECLAMACION.
-- Si alguna validación falla, PostgreSQL revierte toda la operación (rollback).
-- -----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_registrar_siniestro_reclamacion(
    p_num_poliza VARCHAR,
    p_matricula VARCHAR,
    p_fecha_accidente TIMESTAMP,
    p_lugar VARCHAR,
    p_descripcion TEXT,
    p_num_de_pago VARCHAR,
    p_estado VARCHAR DEFAULT 'PENDIENTE'
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_fecha_inicio TIMESTAMP;
    v_fecha_fin TIMESTAMP;
    v_id_accidente INT;
BEGIN
    IF p_fecha_accidente IS NULL OR p_fecha_accidente > CURRENT_TIMESTAMP THEN
        RAISE EXCEPTION 'Validación fallida: la fecha del accidente (%) no puede ser nula ni futura.', p_fecha_accidente;
    END IF;

    IF p_estado NOT IN ('PENDIENTE', 'APROBADA', 'PAGADA', 'RECHAZADA', 'CANCELADA') THEN
        RAISE EXCEPTION 'Validación fallida: estado de reclamación inválido (%).', p_estado;
    END IF;

    SELECT p."fecha_inicio", p."fecha_fin"
      INTO v_fecha_inicio, v_fecha_fin
      FROM "POLIZA" p
     WHERE p."NUM_POLIZA" = p_num_poliza;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Validación fallida: la póliza % no existe.', p_num_poliza;
    END IF;

    IF p_fecha_accidente < v_fecha_inicio OR p_fecha_accidente > v_fecha_fin THEN
        RAISE EXCEPTION 'Validación fallida: la póliza % no estaba vigente en la fecha del accidente (%). Vigencia: % a %.',
            p_num_poliza, p_fecha_accidente, v_fecha_inicio, v_fecha_fin;
    END IF;

    PERFORM 1 FROM "VEHICULO" v WHERE v."MATRICULA" = p_matricula;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Validación fallida: el vehículo con matrícula % no existe.', p_matricula;
    END IF;

    INSERT INTO "ACCIDENTE" ("fecha", "lugar", "descripcion_hechos")
    VALUES (p_fecha_accidente, p_lugar, p_descripcion)
    RETURNING "ID_ACCIDENTE" INTO v_id_accidente;

    INSERT INTO "VEHICULO_ACCIDENTE" ("MATRICULA", "ID_ACCIDENTE")
    VALUES (p_matricula, v_id_accidente);

    INSERT INTO "RECLAMACION" ("ID_ACCIDENTE", "NUM_POLIZA", "NUM_DE_PAGO", "estado")
    VALUES (v_id_accidente, p_num_poliza, p_num_de_pago, p_estado);
END;
$$;


-- -----------------------------------------------------------------------------
-- Procedimiento 2 (4.3 y 4.4): Registro controlado de pagos de reclamación
-- Declarado con SECURITY DEFINER para ejecutarse con los privilegios de su
-- propietario cuando es invocado por app_seguros (sin permiso directo en tabla).
-- -----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_registrar_pago_reclamacion(
    p_id_accidente INT,
    p_num_poliza VARCHAR,
    p_num_de_pago VARCHAR,
    p_monto NUMERIC
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_estado VARCHAR(30);
BEGIN
    IF p_monto IS NULL OR p_monto <= 0 THEN
        RAISE EXCEPTION 'Validación fallida: el monto del pago debe ser mayor a cero (recibido: %).', p_monto;
    END IF;

    SELECT r."estado"
      INTO v_estado
      FROM "RECLAMACION" r
     WHERE r."ID_ACCIDENTE" = p_id_accidente
       AND r."NUM_POLIZA" = p_num_poliza
       AND r."NUM_DE_PAGO" = p_num_de_pago;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Validación fallida: no existe la reclamación (%, %, %).',
            p_id_accidente, p_num_poliza, p_num_de_pago;
    END IF;

    IF v_estado IN ('RECHAZADA', 'CANCELADA') THEN
        RAISE EXCEPTION 'Validación fallida: no se puede pagar una reclamación en estado %.', v_estado;
    END IF;

    INSERT INTO "PAGO_RECLAMACION" ("ID_ACCIDENTE", "NUM_POLIZA", "NUM_DE_PAGO", "monto", "fecha_pago")
    VALUES (p_id_accidente, p_num_poliza, p_num_de_pago, p_monto, CURRENT_TIMESTAMP);
END;
$$;


-- -----------------------------------------------------------------------------
-- Ejercicio 4.4: Permisos sobre procedimientos y revocación de escritura directa
-- -----------------------------------------------------------------------------
REVOKE INSERT, UPDATE, DELETE ON "PAGO_RECLAMACION" FROM app_seguros;

GRANT EXECUTE ON PROCEDURE sp_registrar_pago_reclamacion(INT, VARCHAR, VARCHAR, NUMERIC) TO app_seguros;
GRANT EXECUTE ON PROCEDURE sp_registrar_siniestro_reclamacion(VARCHAR, VARCHAR, TIMESTAMP, VARCHAR, TEXT, VARCHAR, VARCHAR) TO app_seguros;

GRANT ALL ON TABLE "AUDITORIA_POLIZA" TO admin_seguros;
GRANT SELECT ON TABLE "AUDITORIA_POLIZA" TO consulta_seguros;
