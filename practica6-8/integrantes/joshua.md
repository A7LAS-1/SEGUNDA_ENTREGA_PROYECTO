# Trabajo Individual — Prácticas 6, 7 y 8 (Normalización y Álgebra Relacional)

**Integrante:** Ávalos Hernandez Joshua Jasiel  
**Unidad de Aprendizaje:** Bases de Datos (Grupo 3CV2)  
**Institución:** Escuela Superior de Cómputo (ESCOM) — IPN  
**Profesor:** Gabriel Hurtado Avilés  
**Proyecto:** Sistema de Seguros de Auto (BCNF)  

---

## 1. Explicación Individual de una Descomposición de la Parte 1 (BCNF)

### Descomposición de `VEHICULO` hacia el catálogo `CATALOGO_MODELO` ($\text{modelo} \rightarrow \text{marca}$)

En el esquema original de la Práctica 4, la relación $\text{VEHICULO}(\text{MATRICULA}, \text{tipo\_vehiculo}, \text{marca}, \text{modelo}, \text{anio})$ cumplía con la Primera Forma Normal (valores atómicos en cada atributo) y con la Segunda Forma Normal (su llave primaria $\text{MATRICULA}$ es simple, por lo que no existían dependencias parciales). Sin embargo, violaba la Tercera Forma Normal (3FN) y la Forma Normal de Boyce-Codd (BCNF) debido a la dependencia funcional transitiva:

$$\text{MATRICULA} \rightarrow \text{modelo} \quad \text{y} \quad \text{modelo} \rightarrow \text{marca}$$

En el mercado automotriz, cada modelo pertenece a una única marca fabricante (por ejemplo, *Corolla* siempre corresponde a *Toyota* y *Jetta* a *Volkswagen*). Mantener ambos atributos dentro de la misma tabla provocaba redundancia innecesaria y anomalías de actualización: si diez clientes aseguraban un *Sentra*, la cadena *Nissan* se duplicaba diez veces, y corregir el nombre de una marca exigía modificar múltiples tuplas con el riesgo de dejar datos inconsistentes.

Para eliminar esta anomalía mediante la migración `004-normalizacion.sql`, descompuse la tabla original en dos relaciones en BCNF:

1. **`CATALOGO_MODELO(modelo PK, marca)`**, donde `modelo` es llave primaria y superllave.
2. **`VEHICULO(MATRICULA PK, tipo_vehiculo, modelo FK, anio)`**, donde `modelo` referencia al catálogo con acción `ON DELETE RESTRICT ON UPDATE CASCADE`.

Dado que el atributo común entre ambas relaciones es $\text{modelo}$ y este es llave primaria de $\text{CATALOGO\_MODELO}$, la reunión natural ($\text{VEHICULO} \bowtie \text{CATALOGO\_MODELO}$) reconstruye exactamente las tuplas originales sin pérdida de información y preserva todas las dependencias funcionales.

---

## 2. Tres Consultas Nuevas en Álgebra Relacional

### Consulta Individual 01 — Selección ($\sigma$) y Proyección ($\pi$): Reparaciones mayores a \$2,000.00 MXN

1. **Pregunta de negocio:** ¿Qué folio de reparación, descripción y costo estimado tienen los servicios de mantenimiento cuyo costo supera los \$2,000.00 MXN?
2. **Notación formal en Álgebra Relacional:**

$$\pi_{\text{FOLIO\_REPARACION}, \text{descripcion}, \text{costo\_estimado}}\left(\sigma_{\text{costo\_estimado} > 2000}(\text{REPARACION})\right)$$

3. **Sintaxis ejecutada en RelaX:**
   ```text
   π FOLIO_REPARACION, descripcion, costo_estimado (σ costo_estimado > 2000 (REPARACION))
   ```
4. **Evidencia en RelaX (árbol de operadores y tabla de resultados):**
   ![Captura RelaX Joshua 01](../evidencias/joshua01.png)
5. **Consulta SQL equivalente (PostgreSQL 16):**
   ```sql
   SELECT DISTINCT "FOLIO_REPARACION", "descripcion", "costo_estimado"
   FROM "REPARACION"
   WHERE "costo_estimado" > 2000.00;
   ```

---

### Consulta Individual 02 — Reunión Externa Izquierda ($\bowtie_{\text{izq}}$): Reclamaciones y sus abonos registrados

1. **Pregunta de negocio:** ¿Qué reclamaciones registradas en el sistema cuentan con pagos emitidos y cuáles aún no tienen ningún abono registrado en `PAGO_RECLAMACION`?
2. **Notación formal en Álgebra Relacional:**

$$\pi_{\text{ID\_ACCIDENTE}, \text{NUM\_POLIZA}, \text{NUM\_DE\_PAGO}, \text{estado}, \text{ID\_PAGO\_REC}, \text{monto}}\left(\text{RECLAMACION} \bowtie_{\text{izq}} \text{PAGO\_RECLAMACION}\right)$$

3. **Sintaxis ejecutada en RelaX:**
   ```text
   π ID_ACCIDENTE, NUM_POLIZA, NUM_DE_PAGO, estado, ID_PAGO_REC, monto (RECLAMACION ⟕ PAGO_RECLAMACION)
   ```
4. **Evidencia en RelaX (árbol de operadores y tabla de resultados):**
   ![Captura RelaX Joshua 02](../evidencias/joshua02.png)
5. **Consulta SQL equivalente (PostgreSQL 16):**
   ```sql
   SELECT DISTINCT r."ID_ACCIDENTE", r."NUM_POLIZA", r."NUM_DE_PAGO", r."estado",
                   pr."ID_PAGO_REC", pr."monto"
   FROM "RECLAMACION" r
   LEFT JOIN "PAGO_RECLAMACION" pr
     ON r."ID_ACCIDENTE" = pr."ID_ACCIDENTE"
    AND r."NUM_POLIZA" = pr."NUM_POLIZA"
    AND r."NUM_DE_PAGO" = pr."NUM_DE_PAGO";
   ```

---

### Consulta Individual 03 — División ($\div$): Vehículos involucrados en todos los accidentes

1. **Pregunta de negocio:** ¿Qué vehículos (`MATRICULA`) han estado involucrados en **todos** los accidentes registrados en la tabla `ACCIDENTE`?
2. **Notación formal en Álgebra Relacional:**

$$\pi_{\text{MATRICULA}, \text{ID\_ACCIDENTE}}(\text{VEHICULO\_ACCIDENTE}) \div \pi_{\text{ID\_ACCIDENTE}}(\text{ACCIDENTE})$$

3. **Sintaxis ejecutada en RelaX:**
   ```text
   π MATRICULA, ID_ACCIDENTE (VEHICULO_ACCIDENTE) ÷ π ID_ACCIDENTE (ACCIDENTE)
   ```
4. **Evidencia en RelaX (árbol de operadores y tabla de resultados):**
   ![Captura RelaX Joshua 03](../evidencias/joshua03.png)
5. **Consulta SQL equivalente (PostgreSQL 16):**
   ```sql
   SELECT DISTINCT va."MATRICULA"
   FROM "VEHICULO_ACCIDENTE" va
   WHERE NOT EXISTS (
       SELECT a."ID_ACCIDENTE"
       FROM "ACCIDENTE" a
       WHERE NOT EXISTS (
           SELECT 1
           FROM "VEHICULO_ACCIDENTE" va2
           WHERE va2."MATRICULA" = va."MATRICULA"
             AND va2."ID_ACCIDENTE" = a."ID_ACCIDENTE"
       )
   );
   ```

---

**Firma del Integrante:**  
*Ávalos Hernandez Joshua Jasiel* — Grupo 3CV2, ESCOM - IPN.