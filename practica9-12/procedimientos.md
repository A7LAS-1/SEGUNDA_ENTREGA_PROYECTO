# Ejercicios 4.3 y 4.4. Procedimientos Almacenados y Control de Permisos (`seguros_db`)

Implementación versionada en [`sql/008-procedimientos-permisos.sql`](sql/008-procedimientos-permisos.sql) y verificada en [`sql/009-pruebas-parte4.sql`](sql/009-pruebas-parte4.sql).

---

## 1. Procedimientos Almacenados Implementados (Ejercicio 4.3)

### 1.1. `sp_registrar_siniestro_reclamacion` (Transacción multi-tabla con validación y rollback)
* **Parámetros:** `p_num_poliza`, `p_matricula`, `p_fecha_accidente`, `p_lugar`, `p_descripcion`, `p_num_de_pago`, `p_estado` (por defecto `'PENDIENTE'`).
* **Tablas involucradas:** Consulta `"POLIZA"` y `"VEHICULO"`, e inserta de forma atómica en `"ACCIDENTE"`, `"VEHICULO_ACCIDENTE"` y `"RECLAMACION"`.
* **Validaciones de negocio:**
  1. Fecha del accidente no nula y no futura (`<= CURRENT_TIMESTAMP`).
  2. Estado válido dentro del catálogo (`PENDIENTE`, `APROBADA`, `PAGADA`, `RECHAZADA`, `CANCELADA`).
  3. Existencia de la póliza y verificación de vigencia (`p_fecha_accidente BETWEEN fecha_inicio AND fecha_fin`).
  4. Existencia del vehículo por matrícula.
* **Comportamiento ante fallo (Atomicidad):** En PostgreSQL, si cualquiera de las validaciones o inserciones lanza `RAISE EXCEPTION`, toda la sentencia `CALL` se revierte automáticamente, garantizando que nunca quede un accidente huérfano sin vehículo ni reclamación asociada.

#### Evidencia de ejecución (`009-pruebas-parte4.sql`)
* **Llamada rechazada (póliza inexistente `'POL-INEXISTENTE'`):**
  * **Conteos antes:** `ACCIDENTE = 10`, `VEHICULO_ACCIDENTE = 10`, `RECLAMACION = 10`.
  * **Mensaje devuelto:** `Validación fallida: la póliza POL-INEXISTENTE no existe.`
  * **Conteos después:** `ACCIDENTE = 10`, `VEHICULO_ACCIDENTE = 10`, `RECLAMACION = 10` (base intacta tras rollback).
* **Llamada exitosa (`'POL-2020-001'`, `'ABC-12-34'`, `'PAGO-TEST-OK'`):**
  * **Conteos antes:** `ACCIDENTE = 10`, `VEHICULO_ACCIDENTE = 10`, `RECLAMACION = 10`.
  * **Conteos después:** `ACCIDENTE = 11`, `VEHICULO_ACCIDENTE = 11`, `RECLAMACION = 11`.

---

### 1.2. `sp_registrar_pago_reclamacion` (Encapsulamiento con `SECURITY DEFINER`)
* **Parámetros:** `p_id_accidente`, `p_num_poliza`, `p_num_de_pago`, `p_monto`.
* **Tablas involucradas:** Valida contra `"RECLAMACION"` e inserta en `"PAGO_RECLAMACION"` (activando además `trg_validar_pago_reclamacion` y `trg_actualizar_total_pagado`).
* **Seguridad (`SECURITY DEFINER`):** Se ejecuta con los privilegios del propietario del procedimiento (`admin_seguros`) fijando `SET search_path = public, pg_temp` para evitar secuestro de esquema (*search_path hijacking*).

---

## 2. Portabilidad de Procedimientos (PostgreSQL PL/pgSQL vs. MySQL 8.x / MariaDB)

El estándar SQL/PSM no es implementado de forma uniforme entre motores, por lo que migrar estos procedimientos a **MySQL / MariaDB** requiere reescribir los siguientes elementos:

| Elemento | PostgreSQL (`PL/pgSQL`) | MySQL / MariaDB |
| :--- | :--- | :--- |
| **Delimitador y cuerpo** | `AS $$ DECLARE ... BEGIN ... END; $$;` | `DELIMITER // CREATE PROCEDURE ... BEGIN ... END //` |
| **Excepciones de usuario** | `RAISE EXCEPTION 'mensaje %', var;` | `SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'mensaje';` |
| **Captura de ID generado** | `INSERT INTO ... RETURNING "ID_ACCIDENTE" INTO v_id;` | `INSERT INTO ...; SET v_id = LAST_INSERT_ID();` |
| **Control transaccional** | Atomicidad implícita en cada `CALL` | `DECLARE EXIT HANDLER FOR SQLEXCEPTION ROLLBACK;` + `START TRANSACTION; ... COMMIT;` |
| **Contexto de seguridad** | `SECURITY DEFINER SET search_path = public, pg_temp` | `SQL SECURITY DEFINER` (sin `search_path` por esquema) |

---

# Ejercicios 4.3 y 4.4. Procedimientos Almacenados y Control de Permisos (`seguros_db`)

Implementación versionada en [`sql/008-procedimientos-permisos.sql`](sql/008-procedimientos-permisos.sql) y verificada en [`sql/009-pruebas-parte4.sql`](sql/009-pruebas-parte4.sql).

---

## 1. Procedimientos Almacenados Implementados (Ejercicio 4.3)

### 1.1. `sp_registrar_siniestro_reclamacion` (Transacción multi-tabla con validación y rollback)
* **Parámetros:** `p_num_poliza`, `p_matricula`, `p_fecha_accidente`, `p_lugar`, `p_descripcion`, `p_num_de_pago`, `p_estado` (por defecto `'PENDIENTE'`).
* **Tablas involucradas:** Consulta `"POLIZA"` y `"VEHICULO"`, e inserta de forma atómica en `"ACCIDENTE"`, `"VEHICULO_ACCIDENTE"` y `"RECLAMACION"`.
* **Validaciones de negocio:**
  1. Fecha del accidente no nula y no futura (`<= CURRENT_TIMESTAMP`).
  2. Estado válido dentro del catálogo (`PENDIENTE`, `APROBADA`, `PAGADA`, `RECHAZADA`, `CANCELADA`).
  3. Existencia de la póliza y verificación de vigencia (`p_fecha_accidente BETWEEN fecha_inicio AND fecha_fin`).
  4. Existencia del vehículo por matrícula.
* **Comportamiento ante fallo (Atomicidad):** En PostgreSQL, si cualquiera de las validaciones o inserciones lanza `RAISE EXCEPTION`, toda la sentencia `CALL` se revierte automáticamente, garantizando que nunca quede un accidente huérfano sin vehículo ni reclamación asociada.

#### Evidencia de ejecución (`009-pruebas-parte4.sql`)
* **Llamada rechazada (póliza inexistente `'POL-INEXISTENTE'`):**
  * **Conteos antes:** `ACCIDENTE = 10`, `VEHICULO_ACCIDENTE = 10`, `RECLAMACION = 10`.
  * **Mensaje devuelto:** `Validación fallida: la póliza POL-INEXISTENTE no existe.`
  * **Conteos después:** `ACCIDENTE = 10`, `VEHICULO_ACCIDENTE = 10`, `RECLAMACION = 10` (base intacta tras rollback).
* **Llamada exitosa (`'POL-2020-001'`, `'ABC-12-34'`, `'PAGO-TEST-OK'`):**
  * **Conteos antes:** `ACCIDENTE = 10`, `VEHICULO_ACCIDENTE = 10`, `RECLAMACION = 10`.
  * **Conteos después:** `ACCIDENTE = 11`, `VEHICULO_ACCIDENTE = 11`, `RECLAMACION = 11`.

---

### 1.2. `sp_registrar_pago_reclamacion` (Encapsulamiento con `SECURITY DEFINER`)
* **Parámetros:** `p_id_accidente`, `p_num_poliza`, `p_num_de_pago`, `p_monto`.
* **Tablas involucradas:** Valida contra `"RECLAMACION"` e inserta en `"PAGO_RECLAMACION"` (activando además `trg_validar_pago_reclamacion` y `trg_actualizar_total_pagado`).
* **Seguridad (`SECURITY DEFINER`):** Se ejecuta con los privilegios del propietario del procedimiento (`admin_seguros`) fijando `SET search_path = public, pg_temp` para evitar secuestro de esquema (*search_path hijacking*).

---

## 2. Portabilidad de Procedimientos (PostgreSQL PL/pgSQL vs. MySQL 8.x / MariaDB)

El estándar SQL/PSM no es implementado de forma uniforme entre motores, por lo que migrar estos procedimientos a **MySQL / MariaDB** requiere reescribir los siguientes elementos:

| Elemento | PostgreSQL (`PL/pgSQL`) | MySQL / MariaDB |
| :--- | :--- | :--- |
| **Delimitador y cuerpo** | `AS $$ DECLARE ... BEGIN ... END; $$;` | `DELIMITER // CREATE PROCEDURE ... BEGIN ... END //` |
| **Excepciones de usuario** | `RAISE EXCEPTION 'mensaje %', var;` | `SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'mensaje';` |
| **Captura de ID generado** | `INSERT INTO ... RETURNING "ID_ACCIDENTE" INTO v_id;` | `INSERT INTO ...; SET v_id = LAST_INSERT_ID();` |
| **Control transaccional** | Atomicidad implícita en cada `CALL` | `DECLARE EXIT HANDLER FOR SQLEXCEPTION ROLLBACK;` + `START TRANSACTION; ... COMMIT;` |
| **Contexto de seguridad** | `SECURITY DEFINER SET search_path = public, pg_temp` | `SQL SECURITY DEFINER` (sin `search_path` por esquema) |

---

## 3. Permisos sobre Procedimientos y Matriz Actualizada (Ejercicio 4.4)

En `008-procedimientos-permisos.sql` se aplicó el principio de encapsulamiento de escritura:

1. Se revocó la escritura directa del rol de aplicación sobre `"PAGO_RECLAMACION"`:

```sql
REVOKE INSERT, UPDATE, DELETE ON "PAGO_RECLAMACION" FROM app_seguros;
```

2. Se otorgó permiso de ejecución sobre los procedimientos almacenados:

```sql
GRANT EXECUTE ON PROCEDURE sp_registrar_pago_reclamacion(INT, VARCHAR, VARCHAR, NUMERIC) TO app_seguros;
GRANT EXECUTE ON PROCEDURE sp_registrar_siniestro_reclamacion(VARCHAR, VARCHAR, TIMESTAMP, VARCHAR, TEXT, VARCHAR, VARCHAR) TO app_seguros;
```

### Prueba de Aislamiento de Permisos (`009-pruebas-parte4.sql`)
* **Intento de `INSERT` directo como `app_seguros`:**

```text
ERROR: permission denied for table PAGO_RECLAMACION
```

* **Invocación vía `CALL sp_registrar_pago_reclamacion(...)` como `app_seguros`:** Ejecución exitosa (`PAGO_RECLAMACION` pasa de 10 a 11 filas) gracias a `SECURITY DEFINER`.

### Matriz de Permisos Actualizada (Práctica 4 $\rightarrow$ Prácticas 9–12)

| Objeto (Tabla / Vista / Rutina) | `admin_seguros` | `app_seguros` | `consulta_seguros` |
| :--- | :--- | :--- | :--- |
| `CLIENTE`, `CLIENTE_TELEFONO`, `CODIGO_POSTAL` | ALL | SELECT, INSERT, UPDATE, DELETE | SELECT |
| `POLIZA`, `POLIZA_COBERTURA`, `COBERTURA` | ALL | SELECT, INSERT, UPDATE, DELETE | SELECT |
| `VEHICULO`, `CATALOGO_MODELO`, `AUTOMOVIL`, `MOTOCICLETA` | ALL | SELECT, INSERT, UPDATE, DELETE | SELECT |
| `ACCIDENTE`, `VEHICULO_ACCIDENTE`, `TALLER`, `REPARACION`, `REPARA` | ALL | SELECT, INSERT, UPDATE, DELETE | SELECT |
| `RECLAMACION` | ALL | SELECT, INSERT, UPDATE | SELECT |
| **`PAGO_RECLAMACION` (Tabla directa)** | **ALL** | **SELECT *(INSERT/UPDATE/DELETE revocados)*** | **SELECT** |
| **`AUDITORIA_POLIZA` (Bitácora de auditoría)** | **ALL** | **— *(Sin acceso directo)*** | **SELECT** |
| `vw_resumen_polizas_clientes`, `vw_siniestros_reclamaciones` | ALL | SELECT | SELECT |
| **`sp_registrar_siniestro_reclamacion(...)`** | **EXECUTE** | **EXECUTE** | **—** |
| **`sp_registrar_pago_reclamacion(...)`** | **EXECUTE** | **EXECUTE** | **—** |

---

### Archivo 3: `practica9-12/portabilidad.md`

```markdown
# Ejercicio 2.3. Portabilidad del Esquema y Consultas a un Segundo Gestor

* **Gestor principal:** PostgreSQL 16 (`seguros_db`).
* **Segundo gestor evaluado:** MySQL 8.4 / MariaDB 11 (usando modo `ANSI_QUOTES` para preservar identificadores entre comillas dobles `"TABLA"`).

---

## 1. Cambios Requeridos en el DDL al Migrar el Esquema

| Elemento en PostgreSQL | Adaptación en MySQL / MariaDB | Clasificación |
| :--- | :--- | :--- |
| `CREATE DOMAIN codigo_postal_tipo AS VARCHAR(5) CHECK (...)` | MySQL **no soporta `CREATE DOMAIN`**. Se reemplaza por `VARCHAR(5)` en `"CODIGO_POSTAL"` y `"CLIENTE"` más `CHECK (codigo_postal REGEXP '^[0-9]{5}$')`. | Estándar SQL (`DOMAIN` es ANSI SQL-92, no implementado en MySQL). |
| `"ID_ACCIDENTE" INT GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY` | `"ID_ACCIDENTE" INT AUTO_INCREMENT PRIMARY KEY` | `GENERATED ... AS IDENTITY` es ANSI SQL:2003; `AUTO_INCREMENT` es extensión de MySQL. |
| `DEFERRABLE INITIALLY IMMEDIATE` en `FOREIGN KEY` | Eliminado de las cláusulas `ADD FOREIGN KEY`. | `DEFERRABLE` es estándar SQL, pero InnoDB en MySQL no soporta restricciones diferibles. |
| `TIMESTAMPTZ` (en auditoría y pagos) | `TIMESTAMP` (almacenado en UTC en MySQL). | Tipo con zona horaria explícita es extensión/variante de PostgreSQL. |
| `JSONB` y `to_jsonb(NEW)` | `JSON` y `JSON_OBJECT(...)` | `JSONB` binario y `to_jsonb()` son extensiones propias de PostgreSQL. |

---

## 2. Portabilidad de 5 Consultas del Proyecto

Se ejecutaron las consultas **01, 08, 12, 16 y 24** de `practica9-12/consultas/` en ambos gestores:

1. **Consulta 01 (`SELECT DISTINCT ciudad FROM "CODIGO_POSTAL" ORDER BY ciudad;`):**
   * *Cambios:* Ninguno (con `SET sql_mode = 'ANSI_QUOTES'`).
   * *Estándar:* 100% ANSI SQL.
   * *Resultados:* Coinciden exactamente (**4 filas**: `Cache`, `Franklin`, `Gregg`, `Hillsborough`).

2. **Consulta 08 (`GROUP BY "NUM_POLIZA" HAVING COUNT(*) > 1`):**
   * *Cambios:* Ninguno.
   * *Estándar:* 100% ANSI SQL.
   * *Resultados:* Coinciden exactamente (**1 fila**: `POL-2020-001` con conteo `3`).

3. **Consulta 12 (`LEFT JOIN` de `"TALLER"` con `"REPARA"`):**
   * *Cambios:* Ninguno.
   * *Estándar:* 100% ANSI SQL.
   * *Resultados:* Coinciden exactamente (**3 filas**, conservando `TALL880303DEF` con `0`).

4. **Consulta 16 (`EXCEPT` entre `"VEHICULO"` y `"REPARA"`):**
   * *Cambios:* En MySQL < 8.0.31 `EXCEPT` no existía y debía reescribirse con `LEFT JOIN ... WHERE r."MATRICULA" IS NULL` o `NOT IN`. En MySQL 8.0.31+ y MariaDB 10.3+ `EXCEPT` ya es soportado directamente.
   * *Estándar:* `EXCEPT` pertenece al estándar ANSI SQL-92.
   * *Resultados:* Coinciden exactamente (**5 filas**: `MNO-12-34`, `PQR-56-78`, `STU-90-12`, `VWX-34-56`, `YZA-78-90`).

5. **Consulta 24 (División relacional con doble `NOT EXISTS`):**
   * *Cambios:* Ninguno.
   * *Estándar:* 100% ANSI SQL.
   * *Resultados:* Coinciden exactamente (**1 fila**: `POL-2020-001`).

---

## 3. Advertencia de Trampas Silenciosas Detectadas

* **Operador `||` (Concatenación vs. `OR` lógico):** En PostgreSQL, `'Póliza: ' || "NUM_POLIZA"` concatena cadenas conforme al estándar SQL. En MySQL/MariaDB (sin `PIPES_AS_CONCAT`), `||` se evalúa como `OR` lógico y devuelve `0` sin lanzar error de sintaxis. Para portabilidad estricta se debe emplear `CONCAT('Póliza: ', "NUM_POLIZA")`.
* **Sensibilidad a mayúsculas en nombres de tabla (`lower_case_table_names`):** En Linux, MySQL distingue `"POLIZA"` de `"poliza"` a nivel de sistema de archivos, mientras que en Windows/macOS las pliega a minúsculas; en PostgreSQL siempre se respetan las mayúsculas si van entre comillas dobles.
