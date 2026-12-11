# Trabajo Individual — Liam Valapai Bravo Mina

Prácticas 9, 10, 11 y 12 | Bases de Datos (ESCOM-IPN) | Proyecto: `seguros_db`

---

## 1. Consultas Individuales

### Consulta 1: ¿Qué clientes registrados no tienen ninguna póliza asociada actualmente? *(Subconsulta correlacionada con `NOT EXISTS`)*

* **Expresión en Cálculo Relacional de Tuplas (TRC):**

$$\{ c.\text{ID\_CLIENTE}, c.\text{nombre} \mid \text{CLIENTE}(c) \land \neg \exists p \, (\text{POLIZA}(p) \land p.\text{ID\_CLIENTE} = c.\text{ID\_CLIENTE}) \}$$

* **Sentencia SQL:**

```sql
SELECT c."ID_CLIENTE", c.nombre
FROM "CLIENTE" c
WHERE NOT EXISTS (
    SELECT 1
    FROM "POLIZA" p
    WHERE p."ID_CLIENTE" = c."ID_CLIENTE"
)
ORDER BY c."ID_CLIENTE";
```

* **Resultado en `seguros_db`:**

```text
 ID_CLIENTE | nombre 
------------+--------
(0 rows)
```

*(Nota: Devuelve 0 filas porque los 5 clientes registrados en `seguros_db` cuentan actualmente con al menos una póliza asociada en `"POLIZA"`).*

---

### Consulta 2: ¿Qué vehículos registrados son de tipo `'AUTOMOVIL'` y de año posterior a 2018?

* **Expresión en Álgebra Relacional:**

$$\pi_{\text{MATRICULA}, \text{modelo}, \text{anio}}\left(\sigma_{\text{tipo\_vehiculo} = \text{'AUTOMOVIL'} \land \text{anio} > 2018}(\text{VEHICULO})\right)$$

* **Equivalente SQL:**

```sql
SELECT "MATRICULA", modelo, anio
FROM "VEHICULO"
WHERE tipo_vehiculo = 'AUTOMOVIL' AND anio > 2018
ORDER BY "MATRICULA";
```

* **Resultado en `seguros_db`:**

```text
 MATRICULA | modelo  | anio 
-----------+---------+------
 VWX-34-56 | Elantra | 2019
(1 row)
```

---

### Consulta 3: ¿Qué talleres han participado en al menos una reparación?

* **Expresión en Álgebra Relacional:**

$$\pi_{\text{RFC\_TALLER}, \text{nombre}}\left(\text{TALLER} \bowtie \text{REPARA}\right)$$

* **Equivalente SQL:**

```sql
SELECT DISTINCT t."RFC_TALLER", t.nombre
FROM "TALLER" t
INNER JOIN "REPARA" r ON t."RFC_TALLER" = r."RFC_TALLER"
ORDER BY t."RFC_TALLER";
```

* **Resultado en `seguros_db`:**

```text
  RFC_TALLER   |           nombre            
---------------+-----------------------------
 TALL900101ABC | Taller Mecánico El Águila
 TALL950202XYZ | Servicio Automotriz Rápido
(2 rows)
```

---

## 2. Explicación de un disparador del equipo (`trg_actualizar_total_pagado`)

El disparador **`trg_actualizar_total_pagado`** se ejecuta después (`AFTER`) de insertar, eliminar o actualizar columnas clave (`monto`, `ID_ACCIDENTE`, `NUM_POLIZA`, `NUM_DE_PAGO`) en cada fila (`FOR EACH ROW`) de la tabla `"PAGO_RECLAMACION"`, con el objetivo de mantener sincronizado automáticamente el campo derivado `"RECLAMACION"."total_pagado"`.

Una restricción declarativa como `CHECK`, `UNIQUE` o una clave foránea no sirve para este caso porque dichas restricciones únicamente validan condiciones estáticas sobre una fila o integridad referencial entre tablas, pero no pueden recalcular ni modificar valores acumulados en otra tabla cuando ocurren cambios en los pagos. Además, mantener el total acumulado en `"RECLAMACION"` evita escanear y agrupar `"PAGO_RECLAMACION"` con `SUM(monto)` cada vez que se consulta el estado financiero de una reclamación.