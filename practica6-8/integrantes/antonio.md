# Trabajo Individual — Prácticas 6, 7 y 8 (Normalización y Álgebra Relacional)

**Integrante:** Navarro Domínguez Antonio  
**Unidad de Aprendizaje:** Bases de Datos (Grupo 3CV2)  
**Institución:** Escuela Superior de Cómputo (ESCOM) — IPN  
**Profesor:** Gabriel Hurtado Avilés  
**Proyecto:** Sistema de Seguros de Auto (BCNF)  

---

## 1. Explicación Individual de una Descomposición de la Parte 1 (BCNF)

### Verificación de Reunión sin Pérdida y Preservación de Dependencias en BCNF

Al normalizar el esquema del Sistema de Seguros de Auto hasta la Forma Normal de Boyce-Codd (BCNF), además de eliminar las dependencias transitivas ($\text{codigo\_postal} \rightarrow \text{ciudad}$ en $\text{CLIENTE}$ y $\text{modelo} \rightarrow \text{marca}$ en $\text{VEHICULO}$), es indispensable comprobar que la descomposición no destruye información ni reglas del dominio:

1. **Propiedad de reunión sin pérdida (*Lossless-Join Property*):**  
   Al dividir $\text{VEHICULO}$ en $R_1 = \text{CATALOGO\_MODELO}(\text{modelo}, \text{marca})$ y $R_2 = \text{VEHICULO}(\text{MATRICULA}, \text{tipo\_vehiculo}, \text{modelo}, \text{anio})$, la intersección de sus atributos es:
   $$R_1 \cap R_2 = \{\text{modelo}\}$$
   Como $\text{modelo}$ es llave primaria de $R_1$ ($\text{modelo} \rightarrow \text{marca}$), la intersección constituye una superllave en $R_1$. Por el teorema de descomposición binaria sin pérdida, al realizar la reunión natural $R_1 \bowtie R_2$ se reconstruyen exactamente las tuplas originales sin generar filas espurias. El mismo principio aplica entre $\text{CLIENTE}$ y $\text{CODIGO\_POSTAL}$ mediante $\text{codigo\_postal}$.

2. **Preservación de dependencias funcionales:**  
   Cada dependencia funcional de la cobertura mínima $F_c$ se verifica localmente dentro de una sola tabla sin requerir reuniones costosas en cada operación ($\text{modelo} \rightarrow \text{marca}$ se valida directamente en $\text{CATALOGO\_MODELO}$ y $\text{codigo\_postal} \rightarrow \text{ciudad}$ en $\text{CODIGO\_POSTAL}$), mientras que la integridad referencial queda asegurada mediante llaves foráneas en PostgreSQL.

---

## 2. Tres Consultas Nuevas en Álgebra Relacional

### Consulta Individual 01 — Selección ($\sigma$) y Proyección ($\pi$): Motocicletas de 250 cc o más

1. **Pregunta de negocio:** ¿Qué motocicletas aseguradas cuentan con una cilindrada igual o superior a $250\text{ cc}$ y qué tipo de manillar utilizan?
2. **Notación formal en Álgebra Relacional:**

$$\pi_{\text{MATRICULA}, \text{cilindrada\_cc}, \text{tipo\_manillar}}\left(\sigma_{\text{cilindrada\_cc} \ge 250}(\text{MOTOCICLETA})\right)$$

3. **Sintaxis ejecutada en RelaX:**
   ```text
   π MATRICULA, cilindrada_cc, tipo_manillar (σ cilindrada_cc >= 250 (MOTOCICLETA))
   ```
4. **Evidencia en RelaX (árbol de operadores y tabla de resultados):**
   ![Captura RelaX Antonio 01](../evidencias/antonio01.png)
5. **Consulta SQL equivalente (PostgreSQL 16):**
   ```sql
   SELECT DISTINCT "MATRICULA", "cilindrada_cc", "tipo_manillar"
   FROM "MOTOCICLETA"
   WHERE "cilindrada_cc" >= 250;
   ```

---

### Consulta Individual 02 — Reunión Externa Izquierda ($\bowtie_{\text{izq}}$): Vehículos y su historial de taller

1. **Pregunta de negocio:** ¿Qué vehículos asegurados (automóviles y motocicletas) han ingresado a taller y cuáles nunca han requerido reparación?
2. **Notación formal en Álgebra Relacional:**

$$\pi_{\text{MATRICULA}, \text{tipo\_vehiculo}, \text{modelo}, \text{FOLIO\_REPARACION}, \text{fecha\_ingreso}}\left(\text{VEHICULO} \bowtie_{\text{izq}} \text{REPARA}\right)$$

3. **Sintaxis ejecutada en RelaX:**
   ```text
   π MATRICULA, tipo_vehiculo, modelo, FOLIO_REPARACION, fecha_ingreso (VEHICULO ⟕ REPARA)
   ```
4. **Evidencia en RelaX (árbol de operadores y tabla de resultados):**
   ![Captura RelaX Antonio 02](../evidencias/antonio02.png)
5. **Consulta SQL equivalente (PostgreSQL 16):**
   ```sql
   SELECT DISTINCT v."MATRICULA", v."tipo_vehiculo", v."modelo", r."FOLIO_REPARACION", r."fecha_ingreso"
   FROM "VEHICULO" v
   LEFT JOIN "REPARA" r ON v."MATRICULA" = r."MATRICULA";
   ```

---

### Consulta Individual 03 — División ($\div$): Vehículos atendidos en todos los talleres

1. **Pregunta de negocio:** ¿Qué matrículas de vehículos han ingresado a reparación en **todos** los talleres dados de alta en la tabla `TALLER`?
2. **Notación formal en Álgebra Relacional:**

$$\pi_{\text{MATRICULA}, \text{RFC\_TALLER}}(\text{REPARA}) \div \pi_{\text{RFC\_TALLER}}(\text{TALLER})$$

3. **Sintaxis ejecutada en RelaX:**
   ```text
   π MATRICULA, RFC_TALLER (REPARA) ÷ π RFC_TALLER (TALLER)
   ```
4. **Evidencia en RelaX (árbol de operadores y tabla de resultados):**
   ![Captura RelaX Antonio 03](../evidencias/antonio03.png)
5. **Consulta SQL equivalente (PostgreSQL 16):**
   ```sql
   SELECT DISTINCT r."MATRICULA"
   FROM "REPARA" r
   WHERE NOT EXISTS (
       SELECT t."RFC_TALLER"
       FROM "TALLER" t
       WHERE NOT EXISTS (
           SELECT 1
           FROM "REPARA" r2
           WHERE r2."MATRICULA" = r."MATRICULA"
             AND r2."RFC_TALLER" = t."RFC_TALLER"
       )
   );
   ```

---

**Firma del Integrante:**  
*Navarro Domínguez Antonio* — Grupo 3CV2, ESCOM - IPN.