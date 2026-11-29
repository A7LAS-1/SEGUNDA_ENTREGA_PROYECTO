# Trabajo Individual — Prácticas 6, 7 y 8 (Normalización y Álgebra Relacional)

**Integrante:** Bravo Mina Liam Valapai  
**Unidad de Aprendizaje:** Bases de Datos (Grupo 3CV2)  
**Institución:** Escuela Superior de Cómputo (ESCOM) — IPN  
**Profesor:** Gabriel Hurtado Avilés  
**Proyecto:** Sistema de Seguros de Auto (BCNF)  

---

## 1. Explicación Individual de una Descomposición de la Parte 1 (BCNF)

### Descomposición de `CLIENTE` hacia el catálogo `CODIGO_POSTAL` ($\text{codigo\_postal} \rightarrow \text{ciudad}$)

En el esquema inicial de la Práctica 3, la relación $\text{CLIENTE}(\text{ID\_CLIENTE}, \text{rfc}, \text{nombre}, \text{codigo\_postal}, \text{ciudad}, \text{calle}, \text{numero\_exterior}, \text{colonia})$ tenía como llave candidata principal a $\text{ID\_CLIENTE}$ (además de $\text{rfc}$ como llave alterna). Sin embargo, entre sus atributos no primos existía la dependencia funcional transitiva:

$$\text{codigo\_postal} \rightarrow \text{ciudad}$$

Esta dependencia violaba tanto la Tercera Forma Normal (3FN) como la Forma Normal de Boyce-Codd (BCNF), debido a que el determinante $\text{codigo\_postal}$ no es una superllave de $\text{CLIENTE}$. En la operación real de la aseguradora, mantener ambos atributos juntos ocasionaba tres anomalías:

1. **Anomalía de inserción:** Impedía dar de alta un código postal autorizado y su ciudad antes de registrar al primer cliente en esa zona.
2. **Anomalía de actualización:** Obligaba a modificar múltiples filas si se corregía el nombre oficial de una ciudad o municipio, arriesgando inconsistencias parciales.
3. **Anomalía de borrado:** Al eliminar al único cliente registrado en un código postal determinado, se perdía la referencia geográfica entre dicho código y su ciudad.

Para corregir el diseño se descompuso la tabla en dos esquemas en BCNF: $\text{CODIGO\_POSTAL}(\text{codigo\_postal PK}, \text{ciudad})$ y $\text{CLIENTE}(\text{ID\_CLIENTE PK}, \text{rfc}, \text{nombre}, \text{codigo\_postal FK}, \text{calle}, \text{numero\_exterior}, \text{colonia})$, enlazados mediante llave foránea con acción referencial `ON DELETE RESTRICT ON UPDATE CASCADE`.

---

## 2. Tres Consultas Nuevas en Álgebra Relacional

### Consulta Individual 01 — Agrupación ($\gamma$) y Reunión Natural ($\bowtie$): Ingresos a reparación por taller

1. **Pregunta de negocio:** ¿Cuántos ingresos de vehículos a reparación ha atendido cada taller registrado en el catálogo?
2. **Notación formal en Álgebra Relacional:**

$$\gamma_{\text{RFC\_TALLER}, \text{nombre}; \text{COUNT}(\text{FOLIO\_REPARACION}) \rightarrow \text{total\_reparaciones}}(\text{TALLER} \bowtie \text{REPARA})$$

3. **Sintaxis ejecutada en RelaX:**
   ```text
   γ RFC_TALLER, nombre; count(FOLIO_REPARACION)→total_reparaciones (TALLER ⋈ REPARA)
   ```
4. **Evidencia en RelaX (árbol de operadores y tabla de resultados):**
   ![Captura RelaX Liam 01](../evidencias/liam01.png)
5. **Consulta SQL equivalente (PostgreSQL 16):**
   ```sql
   SELECT t."RFC_TALLER", t."nombre", COUNT(r."FOLIO_REPARACION") AS total_reparaciones
   FROM "TALLER" t
   JOIN "REPARA" r ON t."RFC_TALLER" = r."RFC_TALLER"
   GROUP BY t."RFC_TALLER", t."nombre";
   ```

---

### Consulta Individual 02 — Reunión Externa Izquierda ($\bowtie_{\text{izq}}$): Clientes y sus teléfonos de contacto

1. **Pregunta de negocio:** ¿Qué clientes están registrados en la aseguradora junto con sus números telefónicos asociados, conservando a quienes aún no tienen teléfono capturado?
2. **Notación formal en Álgebra Relacional:**

$$\pi_{\text{ID\_CLIENTE}, \text{nombre}, \text{telefono}}\left(\text{CLIENTE} \bowtie_{\text{izq}} \text{CLIENTE\_TELEFONO}\right)$$

3. **Sintaxis ejecutada en RelaX:**
   ```text
   π ID_CLIENTE, nombre, telefono (CLIENTE ⟕ CLIENTE_TELEFONO)
   ```
4. **Evidencia en RelaX (árbol de operadores y tabla de resultados):**
   ![Captura RelaX Liam 02](../evidencias/liam02.png)
5. **Consulta SQL equivalente (PostgreSQL 16):**
   ```sql
   SELECT DISTINCT c."ID_CLIENTE", c."nombre", ct."telefono"
   FROM "CLIENTE" c
   LEFT JOIN "CLIENTE_TELEFONO" ct ON c."ID_CLIENTE" = ct."ID_CLIENTE";
   ```

---

### Consulta Individual 03 — División ($\div$): Pólizas con reclamaciones en todos los accidentes

1. **Pregunta de negocio:** ¿Qué números de póliza (`NUM_POLIZA`) han registrado reclamaciones en **todos** los accidentes almacenados en la base de datos?
2. **Notación formal en Álgebra Relacional:**

$$\pi_{\text{NUM\_POLIZA}, \text{ID\_ACCIDENTE}}(\text{RECLAMACION}) \div \pi_{\text{ID\_ACCIDENTE}}(\text{ACCIDENTE})$$

3. **Sintaxis ejecutada en RelaX:**
   ```text
   π NUM_POLIZA, ID_ACCIDENTE (RECLAMACION) ÷ π ID_ACCIDENTE (ACCIDENTE)
   ```
4. **Evidencia en RelaX (árbol de operadores y tabla de resultados):**
   ![Captura RelaX Liam 03](../evidencias/liam03.png)
5. **Consulta SQL equivalente (PostgreSQL 16):**
   ```sql
   SELECT DISTINCT r."NUM_POLIZA"
   FROM "RECLAMACION" r
   WHERE NOT EXISTS (
       SELECT a."ID_ACCIDENTE"
       FROM "ACCIDENTE" a
       WHERE NOT EXISTS (
           SELECT 1
           FROM "RECLAMACION" r2
           WHERE r2."NUM_POLIZA" = r."NUM_POLIZA"
             AND r2."ID_ACCIDENTE" = a."ID_ACCIDENTE"
       )
   );
   ```

---

**Firma del Integrante:**  
*Bravo Mina Liam Valapai* — Grupo 3CV2, ESCOM - IPN.