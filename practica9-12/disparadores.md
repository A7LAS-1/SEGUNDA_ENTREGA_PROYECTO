# Ejercicio 4.2. Disparadores del Proyecto Propio (`seguros_db`)

Implementación versionada en [`sql/007-disparadores.sql`](sql/007-disparadores.sql) y verificada automáticamente mediante [`sql/009-pruebas-parte4.sql`](sql/009-pruebas-parte4.sql) en PostgreSQL 16.

---

## 1. Disparador `BEFORE`: Validación de Pagos sobre Reclamaciones (`trg_validar_pago_reclamacion`)

* **Objeto y evento:** `BEFORE INSERT OR UPDATE ON "PAGO_RECLAMACION"` (`FOR EACH ROW`) mediante `fn_validar_pago_reclamacion()`.
* **Regla del dominio:** Ningún pago puede registrarse ni modificarse con un monto nulo o menor/igual a `0.00`, ni asociarse a una reclamación inexistente o cuyo estado actual en `"RECLAMACION"` sea `'RECHAZADA'` o `'CANCELADA'`.
* **¿Por qué no basta una restricción declarativa (`CHECK`, `UNIQUE`, `FK`)?**
  * Una restricción `CHECK (monto > 0)` sí valida el monto dentro de la misma tabla, pero **SQL estándar y PostgreSQL no permiten subconsultas ni referencias entre tablas dentro de un `CHECK`**.
  * Una clave foránea (`FOREIGN KEY`) hacia `"RECLAMACION"` garantiza que la terna `("ID_ACCIDENTE", "NUM_POLIZA", "NUM_DE_PAGO")` exista, pero **no puede condicionar la integridad referencial al valor de una columna no clave (`estado`)** de la tabla padre. Por ello es indispensable evaluar la regla en un disparador `BEFORE`.
* **Granularidad e impacto en carga masiva (100,000 filas):**
  * Es un disparador **`FOR EACH ROW`** porque requiere inspeccionar los valores individuales de `NEW."monto"` y la clave compuesta de cada tupla entrante.
  * Ante una inserción masiva de **100,000 pagos**, la función se invocará 100,000 veces ejecutando una búsqueda puntual por clave primaria (`PK` de `"RECLAMACION"`) en cada iteración. Aunque la búsqueda usa índice primario ($O(\log n)$), el cambio de contexto SQL $\leftrightarrow$ PL/pgSQL por fila incrementa notablemente la latencia de carga; para cargas ETL masivas se recomienda validar previamente en tabla *staging* o deshabilitar temporalmente el disparador bajo control administrativo.
* **Pruebas de verificación (`009-pruebas-parte4.sql`):**
  * **Caso en que actúa (rechazo):** Al intentar insertar un pago de `500.00` sobre una reclamación con `estado = 'RECHAZADA'`, PostgreSQL aborta la sentencia con:
    ```text
    ERROR: Regla de negocio violada: no se permiten pagos para la reclamación (1, POL-2020-001, PAGO-TEST-RECH) porque su estado es RECHAZADA.
    ```
  * **Caso en que no actúa (permiso):** Cuando `estado = 'APROBADA'` y `monto = 1250.00` (caso `PAGO-TEST-OK`), la función retorna `NEW` sin error y permite la inserción.

---

## 2. Disparador `AFTER` de Auditoría: Bitácora de Cambios en Pólizas (`trg_auditoria_poliza`)

* **Objeto y evento:** `AFTER INSERT OR UPDATE OR DELETE ON "POLIZA"` (`FOR EACH ROW`) mediante `fn_auditoria_poliza()` (`SECURITY DEFINER`), escribiendo en `"AUDITORIA_POLIZA"`.
* **Regla del dominio:** Toda operación de alta, modificación o baja sobre `"POLIZA"` debe dejar un rastro inmutable con la operación (`TG_OP`), la clave `"NUM_POLIZA"`, el usuario de base de datos (`CURRENT_USER`), la marca de tiempo (`CURRENT_TIMESTAMP`) y la imagen completa antes (`to_jsonb(OLD)`) y después (`to_jsonb(NEW)`).
* **¿Por qué no basta una restricción declarativa (`CHECK`, `UNIQUE`, `FK`)?**
  * Las restricciones declarativas únicamente validan o rechazan estados de fila; **no tienen capacidad de producir efectos secundarios** (como insertar una tupla de bitácora en otra tabla ni capturar el estado previo `OLD` antes de un `UPDATE` o `DELETE`).
* **Granularidad e impacto en carga masiva (100,000 filas):**
  * Es **`FOR EACH ROW`** porque la bitácora almacena el detalle JSONB de cada póliza individual (`OLD` y `NEW`).
  * Si una carga masiva inserta o actualiza **100,000 pólizas**, se ejecutarán **100,000 `INSERT` adicionales** en `"AUDITORIA_POLIZA"` (duplicando el volumen de escritura en disco y WAL) más el costo de serialización `to_jsonb()`.
* **Pruebas de verificación (`009-pruebas-parte4.sql`):**
  * **Caso en que actúa:** `UPDATE "POLIZA" SET "prima_total" = v_prima_orig + 100.00 WHERE "NUM_POLIZA" = 'POL-2020-001'` afecta 1 fila e incrementa `COUNT(*)` de `"AUDITORIA_POLIZA"` en `+1`.
  * **Caso en que no actúa:** `UPDATE "POLIZA" SET "prima_total" = 9999.00 WHERE "NUM_POLIZA" = 'POL-NO-EXISTE'` afecta `0` filas; al ser `FOR EACH ROW`, el disparador no se dispara ni una sola vez y el conteo de auditoría permanece intacto.

---

## 3. Disparador de Dato Derivado: Acumulado `total_pagado` en Reclamaciones (`trg_actualizar_total_pagado`)

* **Objeto y evento:** `AFTER INSERT OR DELETE OR UPDATE OF "monto", "ID_ACCIDENTE", "NUM_POLIZA", "NUM_DE_PAGO" ON "PAGO_RECLAMACION"` (`FOR EACH ROW`) mediante `fn_actualizar_total_pagado()`.
* **Regla del dominio y justificación de almacenamiento:** La columna derivada `"RECLAMACION"."total_pagado"` mantiene sincronizado el monto total desembolsado por reclamación. Se materializa en lugar de calcularse al vuelo porque los tableros operativos y las validaciones de límite de suma asegurada consultan frecuentemente el saldo pagado por siniestro sin tener que agrupar millones de movimientos históricos de `"PAGO_RECLAMACION"` en cada lectura.
* **¿Por qué no basta una restricción declarativa (`CHECK`, `UNIQUE`, `FK`)?**
  * Ni `CHECK`, ni `UNIQUE`, ni `FOREIGN KEY`, ni una columna generada (`GENERATED ALWAYS AS (...) STORED`, que solo admite expresiones deterministas de la misma fila) pueden agregar valores provenientes de múltiples filas de una tabla hija (`SUM(p."monto")`).
* **Granularidad e impacto en carga masiva (100,000 filas):**
  * Es **`FOR EACH ROW`** y actualiza únicamente las reclamaciones referenciadas por `OLD` (en `UPDATE`/`DELETE`) y `NEW` (en `INSERT`/`UPDATE`).
  * Si se insertan **100,000 pagos** en lote, cada fila disparará un `SELECT SUM(...)` y un `UPDATE` sobre `"RECLAMACION"`. Si muchos pagos pertenecen a una misma reclamación, se producirá contención de bloqueos (*row-level lock contention*) sobre esa tupla padre; en escenarios de carga masiva convendría agregar por lote en un disparador `FOR EACH STATEMENT` usando `REFERENCING NEW TABLE AS nuevas_filas`.
* **Pruebas de verificación (`009-pruebas-parte4.sql`):**
  * **Caso en que actúa:** Al insertar un pago de `2500.00` en `(1, 'POL-2020-002', 'PAGO-001')`, `"total_pagado"` pasa exactamente de `15000.00` a `17500.00` (y regresa a `15000.00` al eliminarlo).
  * **Caso en que no actúa:** Como el disparador está acotado a `UPDATE OF "monto", "ID_ACCIDENTE", "NUM_POLIZA", "NUM_DE_PAGO"`, actualizar columnas descriptivas o metadatos no listados (como `"fecha_pago"`) no dispara el recálculo.