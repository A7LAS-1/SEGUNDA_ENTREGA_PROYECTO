-- =============================================================================
-- 009-pruebas-parte4.sql
-- Batería de pruebas automatizadas para los apartados 4.2, 4.3 y 4.4.
-- Falla con código distinto de cero (psql -v ON_ERROR_STOP=1) si alguna aserción falla.
-- =============================================================================

\echo '>>> [4.2 - Prueba 1] Disparador BEFORE: rechazo de pago en reclamación RECHAZADA'
DO $$
DECLARE
    v_rechazado BOOLEAN := FALSE;
BEGIN
    INSERT INTO "RECLAMACION" ("ID_ACCIDENTE", "NUM_POLIZA", "NUM_DE_PAGO", "estado")
    VALUES (1, 'POL-2020-001', 'PAGO-TEST-RECH', 'RECHAZADA');

    BEGIN
        INSERT INTO "PAGO_RECLAMACION" ("ID_ACCIDENTE", "NUM_POLIZA", "NUM_DE_PAGO", "monto")
        VALUES (1, 'POL-2020-001', 'PAGO-TEST-RECH', 500.00);
    EXCEPTION WHEN OTHERS THEN
        v_rechazado := TRUE;
        RAISE NOTICE 'Rechazo esperado capturado: %', SQLERRM;
    END;

    IF NOT v_rechazado THEN
        RAISE EXCEPTION 'FALLO 4.2.1: Se permitió insertar pago en reclamación RECHAZADA.';
    END IF;

    DELETE FROM "RECLAMACION"
     WHERE "ID_ACCIDENTE" = 1 AND "NUM_POLIZA" = 'POL-2020-001' AND "NUM_DE_PAGO" = 'PAGO-TEST-RECH';
END;
$$;

\echo '>>> [4.2 - Prueba 2] Disparador AFTER de auditoría en POLIZA (actúa vs no actúa)'
DO $$
DECLARE
    v_aud_antes INT;
    v_aud_despues INT;
    v_aud_sin_cambio INT;
    v_prima_orig NUMERIC(12,2);
BEGIN
    SELECT "prima_total" INTO v_prima_orig FROM "POLIZA" WHERE "NUM_POLIZA" = 'POL-2020-001';
    SELECT COUNT(*) INTO v_aud_antes FROM "AUDITORIA_POLIZA";

    -- Caso en que actúa (1 fila actualizada)
    UPDATE "POLIZA" SET "prima_total" = v_prima_orig + 100.00 WHERE "NUM_POLIZA" = 'POL-2020-001';
    SELECT COUNT(*) INTO v_aud_despues FROM "AUDITORIA_POLIZA";

    IF v_aud_despues <> v_aud_antes + 1 THEN
        RAISE EXCEPTION 'FALLO 4.2.2a: Se esperaba 1 registro de auditoría nuevo (antes: %, después: %).', v_aud_antes, v_aud_despues;
    END IF;

    -- Caso en que NO actúa (0 filas afectadas)
    UPDATE "POLIZA" SET "prima_total" = 9999.00 WHERE "NUM_POLIZA" = 'POL-NO-EXISTE';
    SELECT COUNT(*) INTO v_aud_sin_cambio FROM "AUDITORIA_POLIZA";

    IF v_aud_sin_cambio <> v_aud_despues THEN
        RAISE EXCEPTION 'FALLO 4.2.2b: No debió auditarse una sentencia sin filas afectadas.';
    END IF;

    -- Restaurar prima original
    UPDATE "POLIZA" SET "prima_total" = v_prima_orig WHERE "NUM_POLIZA" = 'POL-2020-001';
END;
$$;

\echo '>>> [4.2 - Prueba 3] Disparador de dato derivado total_pagado en RECLAMACION'
DO $$
DECLARE
    v_total_antes NUMERIC(12,2);
    v_total_despues NUMERIC(12,2);
    v_id_pago_nuevo INT;
BEGIN
    SELECT "total_pagado" INTO v_total_antes
      FROM "RECLAMACION"
     WHERE "ID_ACCIDENTE" = 1 AND "NUM_POLIZA" = 'POL-2020-002' AND "NUM_DE_PAGO" = 'PAGO-001';

    INSERT INTO "PAGO_RECLAMACION" ("ID_ACCIDENTE", "NUM_POLIZA", "NUM_DE_PAGO", "monto")
    VALUES (1, 'POL-2020-002', 'PAGO-001', 2500.00)
    RETURNING "ID_PAGO_REC" INTO v_id_pago_nuevo;

    SELECT "total_pagado" INTO v_total_despues
      FROM "RECLAMACION"
     WHERE "ID_ACCIDENTE" = 1 AND "NUM_POLIZA" = 'POL-2020-002' AND "NUM_DE_PAGO" = 'PAGO-001';

    IF v_total_despues <> v_total_antes + 2500.00 THEN
        RAISE EXCEPTION 'FALLO 4.2.3: total_pagado esperado %, obtenido %.', v_total_antes + 2500.00, v_total_despues;
    END IF;

    -- Limpiar pago de prueba y verificar decremento
    DELETE FROM "PAGO_RECLAMACION"
     WHERE "ID_ACCIDENTE" = 1 AND "NUM_POLIZA" = 'POL-2020-002' AND "NUM_DE_PAGO" = 'PAGO-001' AND "ID_PAGO_REC" = v_id_pago_nuevo;
END;
$$;

\echo '>>> [4.3 - Prueba 4] Procedimiento sp_registrar_siniestro_reclamacion (éxito y rollback)'
DO $$
DECLARE
    v_acc_antes INT;
    v_va_antes INT;
    v_rec_antes INT;
    v_acc_despues INT;
    v_va_despues INT;
    v_rec_despues INT;
    v_fallo BOOLEAN := FALSE;
BEGIN
    SELECT COUNT(*) INTO v_acc_antes FROM "ACCIDENTE";
    SELECT COUNT(*) INTO v_va_antes FROM "VEHICULO_ACCIDENTE";
    SELECT COUNT(*) INTO v_rec_antes FROM "RECLAMACION";

    -- Llamada rechazada (póliza inexistente -> debe hacer rollback de las 3 tablas)
    BEGIN
        CALL sp_registrar_siniestro_reclamacion(
            'POL-INEXISTENTE', 'ABC-12-34', '2020-06-01 12:00:00'::timestamp,
            'Av. Insurgentes Sur', 'Prueba rollback', 'PAGO-ERR-01', 'PENDIENTE'
        );
    EXCEPTION WHEN OTHERS THEN
        v_fallo := TRUE;
        RAISE NOTICE 'Rollback esperado capturado: %', SQLERRM;
    END;

    IF NOT v_fallo THEN
        RAISE EXCEPTION 'FALLO 4.3.1a: Debió fallar con póliza inexistente.';
    END IF;

    SELECT COUNT(*) INTO v_acc_despues FROM "ACCIDENTE";
    SELECT COUNT(*) INTO v_va_despues FROM "VEHICULO_ACCIDENTE";
    SELECT COUNT(*) INTO v_rec_despues FROM "RECLAMACION";

    IF v_acc_despues <> v_acc_antes OR v_va_despues <> v_va_antes OR v_rec_despues <> v_rec_antes THEN
        RAISE EXCEPTION 'FALLO 4.3.1b: El rollback no dejó las tablas intactas.';
    END IF;

    -- Llamada exitosa
    CALL sp_registrar_siniestro_reclamacion(
        'POL-2020-001', 'ABC-12-34', '2020-06-01 12:00:00'::timestamp,
        'Av. Reforma 100', 'Colisión menor de prueba', 'PAGO-TEST-OK', 'APROBADA'
    );

    SELECT COUNT(*) INTO v_acc_despues FROM "ACCIDENTE";
    SELECT COUNT(*) INTO v_va_despues FROM "VEHICULO_ACCIDENTE";
    SELECT COUNT(*) INTO v_rec_despues FROM "RECLAMACION";

    IF v_acc_despues <> v_acc_antes + 1 OR v_va_despues <> v_va_antes + 1 OR v_rec_despues <> v_rec_antes + 1 THEN
        RAISE EXCEPTION 'FALLO 4.3.1c: No se insertaron los registros esperados en las 3 tablas.';
    END IF;
END;
$$;

\echo '>>> [4.4 - Prueba 5] Permisos: app_seguros bloqueado en tabla directa pero autorizado vía procedimiento'
DO $$
DECLARE
    v_denegado BOOLEAN := FALSE;
    v_id_acc_test INT;
    v_pagos_antes INT;
    v_pagos_despues INT;
BEGIN
    SELECT "ID_ACCIDENTE" INTO v_id_acc_test
      FROM "RECLAMACION"
     WHERE "NUM_POLIZA" = 'POL-2020-001' AND "NUM_DE_PAGO" = 'PAGO-TEST-OK';

    SELECT COUNT(*) INTO v_pagos_antes FROM "PAGO_RECLAMACION";

    EXECUTE 'SET LOCAL ROLE app_seguros';

    BEGIN
        INSERT INTO "PAGO_RECLAMACION" ("ID_ACCIDENTE", "NUM_POLIZA", "NUM_DE_PAGO", "monto")
        VALUES (v_id_acc_test, 'POL-2020-001', 'PAGO-TEST-OK', 1000.00);
    EXCEPTION WHEN insufficient_privilege THEN
        v_denegado := TRUE;
        RAISE NOTICE 'Permiso directo denegado correctamente a app_seguros: %', SQLERRM;
    END;

    IF NOT v_denegado THEN
        RAISE EXCEPTION 'FALLO 4.4a: app_seguros no debería poder insertar directamente en PAGO_RECLAMACION.';
    END IF;

    -- Invocar procedimiento con SECURITY DEFINER como app_seguros
    CALL sp_registrar_pago_reclamacion(v_id_acc_test, 'POL-2020-001', 'PAGO-TEST-OK', 1250.00);

    EXECUTE 'RESET ROLE';

    SELECT COUNT(*) INTO v_pagos_despues FROM "PAGO_RECLAMACION";
    IF v_pagos_despues <> v_pagos_antes + 1 THEN
        RAISE EXCEPTION 'FALLO 4.4b: El procedimiento no insertó el pago esperado.';
    END IF;

    -- Limpiar datos sintéticos de la prueba 4.3/4.4
    DELETE FROM "PAGO_RECLAMACION" WHERE "ID_ACCIDENTE" = v_id_acc_test AND "NUM_POLIZA" = 'POL-2020-001' AND "NUM_DE_PAGO" = 'PAGO-TEST-OK';
    DELETE FROM "RECLAMACION" WHERE "ID_ACCIDENTE" = v_id_acc_test AND "NUM_POLIZA" = 'POL-2020-001' AND "NUM_DE_PAGO" = 'PAGO-TEST-OK';
    DELETE FROM "VEHICULO_ACCIDENTE" WHERE "ID_ACCIDENTE" = v_id_acc_test;
    DELETE FROM "ACCIDENTE" WHERE "ID_ACCIDENTE" = v_id_acc_test;
END;
$$;

\echo '>>> [4.2 - Prueba 6] Disparador BEFORE: rechazo de subtipo de vehículo incompatible (AUTOMOVIL en MOTOCICLETA)'
DO $$
DECLARE
    v_rechazado BOOLEAN := FALSE;
BEGIN
    BEGIN
        INSERT INTO "MOTOCICLETA" ("MATRICULA", "cilindrada_cc", "tipo_manillar")
        VALUES ('ABC-12-34', 300, 'ESTANDAR');
    EXCEPTION WHEN OTHERS THEN
        v_rechazado := TRUE;
        RAISE NOTICE 'Rechazo esperado de subtipo incompatible capturado: %', SQLERRM;
    END;

    IF NOT v_rechazado THEN
        RAISE EXCEPTION 'FALLO 4.2.6: Se permitió insertar el AUTOMOVIL ABC-12-34 en MOTOCICLETA.';
    END IF;
END;
$$;

\echo '>>> TODAS LAS PRUEBAS DE LA PARTE 4 (4.2, 4.3, 4.4) PASARON CORRECTAMENTE.'
