-- =============================================================================
-- 010-universidad-triggers.sql
-- Ejercicio 4.1: Sincronización de grupos.inscritos en universidad_avanzada
-- =============================================================================

\c universidad_avanzada

-- 1. Recálculo inicial de grupos.inscritos con el conteo real de inscripciones
UPDATE grupos g
   SET inscritos = (
       SELECT COUNT(*)
         FROM inscripciones i
        WHERE i.id_grupo = g.id_grupo
   );

-- 2. Función disparadora para mantener grupos.inscritos al día ante INSERT, UPDATE y DELETE
CREATE OR REPLACE FUNCTION fn_sincronizar_grupos_inscritos()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE grupos
           SET inscritos = inscritos + 1
         WHERE id_grupo = NEW.id_grupo;
        RETURN NEW;

    ELSIF TG_OP = 'DELETE' THEN
        UPDATE grupos
           SET inscritos = inscritos - 1
         WHERE id_grupo = OLD.id_grupo;
        RETURN OLD;

    ELSIF TG_OP = 'UPDATE' THEN
        IF OLD.id_grupo IS DISTINCT FROM NEW.id_grupo THEN
            UPDATE grupos
               SET inscritos = inscritos - 1
             WHERE id_grupo = OLD.id_grupo;

            UPDATE grupos
               SET inscritos = inscritos + 1
             WHERE id_grupo = NEW.id_grupo;
        END IF;
        RETURN NEW;
    END IF;

    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_sincronizar_grupos_inscritos ON inscripciones;
CREATE TRIGGER trg_sincronizar_grupos_inscritos
AFTER INSERT OR DELETE OR UPDATE OF id_grupo ON inscripciones
FOR EACH ROW
EXECUTE FUNCTION fn_sincronizar_grupos_inscritos();

-- 3. Verificación automatizada de alta, cambio de grupo, baja y borrado de estudiante
DO $$
DECLARE
    v_descuadrados INT;
    v_id_insc INT;
BEGIN
    -- Comprobación inicial
    SELECT COUNT(*) INTO v_descuadrados
      FROM grupos g
     WHERE g.inscritos <> (SELECT COUNT(*) FROM inscripciones i WHERE i.id_grupo = g.id_grupo);
    IF v_descuadrados <> 0 THEN
        RAISE EXCEPTION 'FALLO 4.1.0: Existen % grupos descuadrados tras recálculo inicial.', v_descuadrados;
    END IF;

    -- a) Alta de inscripción (estudiante 2024-002 en grupo 2)
    INSERT INTO inscripciones (matricula_estudiante, id_grupo, fecha_inscripcion, estado)
    VALUES ('2024-002', 2, CURRENT_DATE, 'Inscrito')
    RETURNING id_inscripcion INTO v_id_insc;

    SELECT COUNT(*) INTO v_descuadrados
      FROM grupos g
     WHERE g.inscritos <> (SELECT COUNT(*) FROM inscripciones i WHERE i.id_grupo = g.id_grupo);
    IF v_descuadrados <> 0 THEN
        RAISE EXCEPTION 'FALLO 4.1.1a: Descuadre tras INSERT en inscripciones.';
    END IF;

    -- b) Cambio de grupo (mover inscripción del grupo 2 al grupo 4)
    UPDATE inscripciones SET id_grupo = 4 WHERE id_inscripcion = v_id_insc;

    SELECT COUNT(*) INTO v_descuadrados
      FROM grupos g
     WHERE g.inscritos <> (SELECT COUNT(*) FROM inscripciones i WHERE i.id_grupo = g.id_grupo);
    IF v_descuadrados <> 0 THEN
        RAISE EXCEPTION 'FALLO 4.1.1b: Descuadre tras UPDATE de id_grupo.';
    END IF;

    -- c) Baja directa de inscripción
    DELETE FROM inscripciones WHERE id_inscripcion = v_id_insc;

    SELECT COUNT(*) INTO v_descuadrados
      FROM grupos g
     WHERE g.inscritos <> (SELECT COUNT(*) FROM inscripciones i WHERE i.id_grupo = g.id_grupo);
    IF v_descuadrados <> 0 THEN
        RAISE EXCEPTION 'FALLO 4.1.1c: Descuadre tras DELETE en inscripciones.';
    END IF;

    -- d) Experimento d de Práctica 5.1: borrar estudiante '2022-001' (inscrito en grupos 7, 8 y 17)
    -- En PostgreSQL 16, ON DELETE CASCADE sí dispara los triggers AFTER DELETE FOR EACH ROW de inscripciones.
    -- Nota de portabilidad: En MySQL/MariaDB, los borrados en cascada por FK no activan triggers;
    -- allí se resolvería agregando un trigger BEFORE DELETE ON estudiantes que decremente grupos.inscritos
    -- de los grupos donde estaba inscrito OLD.matricula antes de que InnoDB ejecute la cascada.
    DELETE FROM estudiantes WHERE matricula = '2022-001';

    SELECT COUNT(*) INTO v_descuadrados
      FROM grupos g
     WHERE g.inscritos <> (SELECT COUNT(*) FROM inscripciones i WHERE i.id_grupo = g.id_grupo);
    IF v_descuadrados <> 0 THEN
        RAISE EXCEPTION 'FALLO 4.1.3: Descuadre tras eliminar estudiante 2022-001 (% grupos).', v_descuadrados;
    END IF;

    RAISE NOTICE 'OK 4.1: Todos los grupos quedaron perfectamente cuadrados tras INSERT, UPDATE, DELETE y borrado en cascada de estudiante.';
END;
$$;