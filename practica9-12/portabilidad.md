# Parte 2. Reconstrucción, Vistas, Portabilidad y Transacciones por Lotes (`practica9-12/portabilidad.md`)

Base de datos de referencia: **`seguros_db`** (PostgreSQL 16 Alpine) | Script complementario: [`sql/006-vistas-indices.sql`](sql/006-vistas-indices.sql).

---

## 2.1. Reconstrucción reproducible de la base de datos

Para garantizar que cualquier integrante del equipo o entorno de integración continua pueda levantar `seguros_db` desde cero sin depender de estados previos, la reconstrucción sigue una secuencia determinista automatizada en [`scripts/run_all.sh`](scripts/run_all.sh) y orquestada mediante [`compose.yaml`](compose.yaml):

1. **Recreación limpia de la instancia:** Se elimina y vuelve a crear `seguros_db` (`DROP DATABASE IF EXISTS seguros_db WITH (FORCE); CREATE DATABASE seguros_db;`).
2. **Esquema base y restricciones (Prácticas 4–5):** Se aplican `SQL/esquema.sql`, `practica4/migraciones/001-dominios.sql`, `practica5/sql/002-referencias.sql`, `practica4/migraciones/003-permisos.sql` y la carga inicial `practica4/datos/datos_prueba.sql`.
3. **Normalización BCNF (Prácticas 6–8):** Se ejecutan `practica6-8/migraciones/004-normalizacion.sql` y `practica6-8/migraciones/005-datos-relaciones.sql`.
4. **Objetos avanzados y seguridad (Prácticas 9–12):** Se crean vistas e índices (`sql/006-vistas-indices.sql`), disparadores (`sql/007-disparadores.sql`) y procedimientos almacenados con control de roles (`sql/008-procedimientos-permisos.sql`).
5. **Validación automatizada:** Se ejecutan las 27 consultas de negocio (`consultas/01-*.sql` a `27-*.sql`) y la batería de aserciones de disparadores, transacciones y permisos (`sql/009-pruebas-parte4.sql`).

### Caso real de portabilidad entre sistemas operativos (Windows CRLF vs. Linux LF)

Durante las pruebas locales en Windows con Docker Desktop, el contenedor `runner` (basado en `postgres:16-alpine` con intérprete POSIX `sh`) falló al iniciar con el error:

```text
/workspace/practica9-12/scripts/run_all.sh: set: line 2: illegal option -
```

* **Causa raíz:** Al editar o clonar archivos en Windows sin normalización de finales de línea, `run_all.sh` se guardó con secuencias **CRLF (`\r\n`)**. El intérprete `sh` de Alpine interpreta el carácter `\r` al final de `set -eu` como un modificador inválido.
* **Solución aplicada:** Conversión explícita del script a formato **LF (`\n`)** con codificación UTF-8 sin BOM, asegurando ejecución idéntica tanto en estaciones de trabajo Windows como en runners Ubuntu de GitHub Actions (`.github/workflows/ci-practica9-12.yml`).

---

## 2.2. Vistas e índices permanentes (`sql/006-vistas-indices.sql`)

Para simplificar consultas recurrentes de consulta operativa y acelerar los filtros más frecuentes del esquema BCNF, se definieron los siguientes objetos permanentes:

### Vistas creadas

* **`vw_resumen_polizas_clientes`:** Consolida la información del cliente (`"CLIENTE"`), su ciudad normalizada (`"CODIGO_POSTAL"`), los datos de vigencia y prima de cada póliza (`"POLIZA"`) y el conteo de coberturas contratadas (`LEFT JOIN` con `"POLIZA_COBERTURA"`), evitando repetir cuatro reuniones en reportes administrativos.
* **`vw_siniestros_reclamaciones`:** Integra cada accidente (`"ACCIDENTE"`) con sus reclamaciones asociadas (`"RECLAMACION"`) y calcula el monto total pagado (`COALESCE(SUM(pr."monto"), 0.00)`) junto con la cantidad de exhibiciones liquidadas (`"PAGO_RECLAMACION"`).

### Índices B-Tree creados

* **`idx_poliza_id_cliente` sobre `"POLIZA" ("ID_CLIENTE")`:** Acelera las reuniones y búsquedas de pólizas por cliente (consultas de cobertura y validación de clientes sin póliza).
* **`idx_reclamacion_estado` sobre `"RECLAMACION" ("estado")`:** Optimiza el filtrado por estado del trámite (`'APROBADA'`, `'PENDIENTE'`, `'RECHAZADA'`).
* **`idx_pago_reclamacion_fecha` sobre `"PAGO_RECLAMACION" ("fecha_pago")`:** Mejora el rendimiento de cortes contables y consultas ordenadas por rango de fechas de pago.

---

## 2.3. Portabilidad SQL entre motores (PostgreSQL 16 vs. MySQL 8 / MariaDB)

Aunque el proyecto sigue el estándar ANSI SQL en sus consultas principales, existen diferencias de dialecto que deben adaptarse si se migra `seguros_db` de PostgreSQL 16 hacia MySQL 8.0 o MariaDB:

| Característica | PostgreSQL 16 (implementación actual) | MySQL 8.0 / MariaDB (equivalente) | Estrategia de portabilidad |
| :--- | :--- | :--- | :--- |
| **Delimitación de identificadores** | Comillas dobles (`"CLIENTE"."ID_CLIENTE"`) para respetar mayúsculas. | Comillas invertidas (`` `CLIENTE`.`ID_CLIENTE` ``) por defecto; comillas dobles solo con `ANSI_QUOTES`. | Definir nombres en minúsculas sin comillas o activar `SET sql_mode = 'ANSI_QUOTES'`. |
| **Índices idempotentes** | Soporta `CREATE INDEX IF NOT EXISTS ...` de forma nativa. | MariaDB lo soporta, pero MySQL 8.0 lanza error de sintaxis con `IF NOT EXISTS` en `CREATE INDEX`. | En MySQL 8.0, consultar `information_schema.statistics` antes de crear el índice o usar scripts de migración versionados. |
| **Claves autoincrementales** | `SERIAL` o `GENERATED ALWAYS AS IDENTITY`. | `INT AUTO_INCREMENT PRIMARY KEY`. | Encapsular la definición de llaves subrogadas en scripts DDL específicos por motor. |
| **Concatenación de texto** | Operador estándar `||` (`nombre || ' - ' || rfc`). | Por defecto `||` equivale a `OR` lógico; requiere `CONCAT(nombre, ' - ', rfc)`. | Usar la función estándar `CONCAT(...)` en consultas multiplataforma. |
| **Procedimientos y excepciones** | Lenguaje `PL/pgSQL` con bloques `BEGIN ... EXCEPTION WHEN ... THEN RAISE EXCEPTION`. | Lenguaje `SQL/PSM` con `DECLARE EXIT HANDLER FOR SQLEXCEPTION` y `SIGNAL SQLSTATE '45000'`. | Mantener la lógica transaccional encapsulada en procedimientos almacenados para aislar a la aplicación del dialecto. |

---

## 2.4. Transacciones por lotes y control de atomicidad

En operaciones masivas o de múltiples pasos —como registrar un accidente junto con su reclamación inicial (`sp_registrar_siniestro_reclamacion`) o aplicar un lote de pagos de indemnización—, la base de datos exige **atomicidad** (propiedad **A** de ACID): o se confirman todas las escrituras del lote, o se revierte por completo cualquier cambio intermedio.

### Ejemplo de transacción por lotes con puntos de guardado (`SAVEPOINT`)

```sql
BEGIN;

-- 1. Inserción del primer pago del lote (dispara trg_actualizar_total_pagado)
INSERT INTO "PAGO_RECLAMACION" ("ID_ACCIDENTE", "NUM_POLIZA", "NUM_DE_PAGO", "fecha_pago", "monto")
VALUES (1, 'POL-2020-001', 1, CURRENT_DATE, 2500.00);

SAVEPOINT sp_pago_1;

-- 2. Si el segundo movimiento del lote viola una regla de negocio o integridad,
--    se puede revertir parcialmente hasta sp_pago_1 o cancelar todo el lote con ROLLBACK.
INSERT INTO "PAGO_RECLAMACION" ("ID_ACCIDENTE", "NUM_POLIZA", "NUM_DE_PAGO", "fecha_pago", "monto")
VALUES (1, 'POL-2020-001', 1, CURRENT_DATE, 1800.00);

-- Ante fallo de validación en el lote completo:
ROLLBACK;
-- Si todas las validaciones pasan:
-- COMMIT;
```

### Garantías ante fallos y concurrencia

* **Consistencia de datos derivados:** Dado que `"PAGO_RECLAMACION"` dispara `trg_actualizar_total_pagado` en cada fila insertada, un `ROLLBACK` del lote revierte simultáneamente tanto los registros en `"PAGO_RECLAMACION"` como el incremento acumulado en `"RECLAMACION"."total_pagado"`.
* **Aislamiento (`READ COMMITTED`):** Bajo el nivel de aislamiento predeterminado de PostgreSQL, ninguna otra sesión concurrente puede leer los pagos parciales ni los totales actualizados de un lote en curso sino hasta que se ejecuta `COMMIT`, evitando lecturas sucias (*dirty reads*).