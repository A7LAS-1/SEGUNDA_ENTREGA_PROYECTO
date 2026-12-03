# Apartados 4.2, 4.3 y 4.4 — Disparadores, Procedimientos Almacenados y Permisos

Scripts SQL ejecutables:
* Vistas e índices: [sql/006-vistas-indices.sql](sql/006-vistas-indices.sql)
* Disparadores (4.2): [sql/007-disparadores.sql](sql/007-disparadores.sql)
* Procedimientos y permisos (4.3 y 4.4): [sql/008-procedimientos-permisos.sql](sql/008-procedimientos-permisos.sql)
* Batería de pruebas automatizadas: [sql/009-pruebas-parte4.sql](sql/009-pruebas-parte4.sql)

---

## Ejercicio 4.2. Disparadores del proyecto propio (`seguros_db`)

### 1. Disparador `BEFORE`: Validación de pagos sobre reclamaciones (`trg_validar_pago_reclamacion`)
* **Regla del dominio:** No se permite registrar ni modificar un pago en `"PAGO_RECLAMACION"` con monto `<= 0` o asociado a una `"RECLAMACION"` cuyo estado sea `'RECHAZADA'` o `'CANCELADA'`.
* **Nivel:** `BEFORE INSERT OR UPDATE ON "PAGO_RECLAMACION" FOR EACH ROW`. Es por fila porque requiere inspeccionar `NEW."monto"` y la llave compuesta `(NEW."ID_ACCIDENTE", NEW."NUM_POLIZA", NEW."NUM_DE_PAGO")` de cada tupla entrante.
* **Prueba en que actúa:** Al intentar insertar un pago de `500.00` para una reclamación en estado `'RECHAZADA'`, PostgreSQL aborta la operación con:
  `Regla de negocio violada: no se permiten pagos para la reclamación (1, POL-2020-001, PAGO-TEST-RECH) porque su estado es RECHAZADA.`
* **Prueba en que NO actúa:** Al insertar un pago con monto positivo (`2500.00`) para una reclamación en estado `'APROBADA'`, la función retorna `NEW` y el registro se inserta normalmente.
* **Impacto ante carga masiva (100,000 activaciones):** Al ejecutarse `FOR EACH ROW`, realiza 100,000 búsquedas puntuales por llave primaria sobre `"RECLAMACION"` (`O(log N)` por fila). En una carga ETL masiva previamente validada, multiplicaría la latencia de inserción; para cargas históricas masivas convendría deshabilitar temporalmente el disparador (`ALTER TABLE ... DISABLE TRIGGER`) y validar por lote.

### 2. Disparador `AFTER` de auditoría: Bitácora de pólizas (`trg_auditoria_poliza`)
* **Regla del dominio:** Toda operación de escritura (`INSERT`, `UPDATE`, `DELETE`) sobre `"POLIZA"` debe quedar registrada en `"AUDITORIA_POLIZA"` indicando tabla, operación, clave del registro, usuario de base de datos (`CURRENT_USER`), marca de tiempo (`CURRENT_TIMESTAMP`) y valores antes/después en `JSONB`.
* **Nivel:** `AFTER INSERT OR UPDATE OR DELETE ON "POLIZA" FOR EACH ROW`. Es por fila porque necesita capturar `OLD` y `NEW` de cada póliza modificada.
* **Prueba en que actúa:** Al ejecutar `UPDATE "POLIZA" SET "prima_total" = "prima_total" + 100.00 WHERE "NUM_POLIZA" = 'POL-2020-001';`, se inserta exactamente 1 fila en `"AUDITORIA_POLIZA"` con `operacion = 'UPDATE'`, `datos_anteriores` y `datos_nuevos`.
* **Prueba en que NO actúa:** Al ejecutar `UPDATE "POLIZA" SET "prima_total" = 9999.00 WHERE "NUM_POLIZA" = 'POL-NO-EXISTE';` (0 filas afectadas), el disparador `FOR EACH ROW` no se activa y el conteo en `"AUDITORIA_POLIZA"` permanece sin cambios.
* **Impacto ante carga masiva (100,000 activaciones):** Duplicaría las escrituras (100,000 inserciones adicionales con serialización `to_jsonb(OLD)`/`to_jsonb(NEW)`), incrementando el volumen de WAL, E/S en disco y mantenimiento de índices en `"AUDITORIA_POLIZA"`.

### 3. Disparador de dato derivado: `total_pagado` en `"RECLAMACION"` (`trg_actualizar_total_pagado`)
* **Regla del dominio:** Mantener sincronizada la columna derivada `"RECLAMACION"."total_pagado"` (`NUMERIC(12,2)`) ante inserciones, eliminaciones o actualizaciones en `"PAGO_RECLAMACION"`.
* **Justificación de almacenamiento vs. cálculo al vuelo:** Consultar el monto acumulado pagado por reclamación es una operación frecuente en paneles de seguimiento, auditoría financiera y validación de topes de cobertura. Calcular `SUM(monto)` al vuelo obligaría a escanear y agrupar `"PAGO_RECLAMACION"` en cada consulta; almacenarlo en `"RECLAMACION"` permite lecturas `O(1)` por llave primaria.
* **Nivel:** `AFTER INSERT OR DELETE OR UPDATE OF "monto", "ID_ACCIDENTE", "NUM_POLIZA", "NUM_DE_PAGO" ON "PAGO_RECLAMACION" FOR EACH ROW`. Es por fila para recalcular únicamente la reclamación afectada (`OLD` y/o `NEW`).
* **Prueba en que actúa:** Al insertar un pago de `2500.00` sobre `(1, 'POL-2020-002', 'PAGO-001')`, el campo `total_pagado` de esa reclamación pasa de `15000.00` a `17500.00`.
* **Prueba en que NO actúa:** Un `UPDATE` sobre `"PAGO_RECLAMACION"` que solo modifique `fecha_pago` (sin tocar `monto` ni la llave foránea) no dispara `trg_actualizar_total_pagado` gracias a la cláusula `UPDATE OF`.
* **Impacto ante carga masiva (100,000 activaciones):** Cada inserción en `"PAGO_RECLAMACION"` dispara un `UPDATE` en `"RECLAMACION"`, generando contención de bloqueos de fila (*row lock contention*) si múltiples pagos corresponden a la misma reclamación, además de *dead tuples* que requerirán trabajo adicional de `autovacuum`.

---

## Ejercicio 4.3. Procedimientos almacenados

### 1. `sp_registrar_siniestro_reclamacion`
* **Parámetros:** `p_num_poliza`, `p_matricula`, `p_fecha_accidente`, `p_lugar`, `p_descripcion`, `p_num_de_pago`, `p_estado` (por defecto `'PENDIENTE'`).
* **Tablas involucradas:** `"POLIZA"`, `"VEHICULO"`, `"ACCIDENTE"`, `"VEHICULO_ACCIDENTE"` y `"RECLAMACION"`.
* **Validaciones y rollback:** Valida que la fecha del accidente no sea futura, que el estado pertenezca al catálogo permitido, que la póliza exista y esté vigente en la fecha del accidente, y que el vehículo exista. Si cualquier validación falla, `RAISE EXCEPTION` revierte automáticamente todas las inserciones.
* **Prueba rechazada (conteos antes/después):**
  * Llamada: `CALL sp_registrar_siniestro_reclamacion('POL-INEXISTENTE', 'ABC-12-34', '2020-06-01 12:00:00', ...)`
  * Resultado: `Validación fallida: la póliza POL-INEXISTENTE no existe.`
  * Conteos (`ACCIDENTE`, `VEHICULO_ACCIDENTE`, `RECLAMACION`): idénticos antes y después (rollback completo).
* **Prueba exitosa (conteos antes/después):**
  * Llamada: `CALL sp_registrar_siniestro_reclamacion('POL-2020-001', 'ABC-12-34', '2020-06-01 12:00:00', 'Av. Reforma 100', 'Colisión menor de prueba', 'PAGO-TEST-OK', 'APROBADA')`
  * Resultado: se incrementa en `+1` el conteo de `"ACCIDENTE"`, `"VEHICULO_ACCIDENTE"` y `"RECLAMACION"`.

### 2. `sp_registrar_pago_reclamacion`
* **Parámetros:** `p_id_accidente`, `p_num_poliza`, `p_num_de_pago`, `p_monto`.
* **Tablas involucradas:** `"RECLAMACION"` y `"PAGO_RECLAMACION"`.
* **Validaciones y seguridad:** Valida `p_monto > 0`, existencia de la reclamación y que su estado no sea `'RECHAZADA'` ni `'CANCELADA'`. Declarado con `SECURITY DEFINER` y `SET search_path = public, pg_temp`.
* **Prueba exitosa y rechazada:** Verificadas en [sql/009-pruebas-parte4.sql](sql/009-pruebas-parte4.sql) con conteo en `"PAGO_RECLAMACION"` antes (`N`) y después (`N + 1`).

### Portabilidad (PostgreSQL PL/pgSQL vs. MySQL/MariaDB)
Si se migrara a **MySQL / MariaDB**, sería necesario reescribir:
1. **Delimitadores y bloque:** Usar `DELIMITER //` y `BEGIN ... END //`.
2. **Parámetros:** Declarar explícitamente dirección `IN` (ej. `IN p_monto DECIMAL(12,2)`).
3. **Excepciones y rollback:** Reemplazar `RAISE EXCEPTION` por `SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = '...'` y declarar `DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;` junto con `START TRANSACTION; ... COMMIT;`.
4. **Identidad:** Reemplazar `RETURNING "ID_ACCIDENTE" INTO v_id_accidente` por `SET v_id_accidente = LAST_INSERT_ID();`.
5. **Seguridad:** Reemplazar `SECURITY DEFINER SET search_path = public, pg_temp` por `SQL SECURITY DEFINER`.

---

## Ejercicio 4.4. Permisos sobre procedimientos

1. **Revocación de escritura directa y concesión de `EXECUTE`:**
   ```sql
   REVOKE INSERT, UPDATE, DELETE ON "PAGO_RECLAMACION" FROM app_seguros;
   GRANT EXECUTE ON PROCEDURE sp_registrar_pago_reclamacion(INT, VARCHAR, VARCHAR, NUMERIC) TO app_seguros;
   ```
2. **`SECURITY DEFINER`:** `sp_registrar_pago_reclamacion` se define con `SECURITY DEFINER`, de modo que al ser invocado por `app_seguros` se ejecuta con los privilegios de su propietario (`postgres`), permitiéndole insertar en `"PAGO_RECLAMACION"` y activar la actualización de `"RECLAMACION"."total_pagado"` sin otorgar escritura directa a `app_seguros`.
3. **Demostración ejecutada en `009-pruebas-parte4.sql` (bajo `SET LOCAL ROLE app_seguros`):**
   * `INSERT INTO "PAGO_RECLAMACION" ...` -> `ERROR: permission denied for table PAGO_RECLAMACION` (capturado como `insufficient_privilege`).
   * `CALL sp_registrar_pago_reclamacion(v_id_acc_test, 'POL-2020-001', 'PAGO-TEST-OK', 1250.00);` -> Éxito (`+1` registro en `"PAGO_RECLAMACION"`).
4. **Matriz de permisos actualizada:** Ver [../practica4/permisos.md](../practica4/permisos.md).
