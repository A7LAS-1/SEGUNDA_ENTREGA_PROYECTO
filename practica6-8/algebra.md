# Parte 2. Álgebra Relacional (Prácticas 7 y 8)

**Unidad de Aprendizaje:** Bases de Datos (Grupo 3CV2)  
**Institución:** Escuela Superior de Cómputo (ESCOM) — IPN  
**Profesor:** Gabriel Hurtado Avilés  
**Integrantes del Equipo:**
- Ávalos Hernandez Joshua Jasiel
- Bravo Mina Liam Valapai
- Navarro Domínguez Antonio

---

## Ejercicio 2.1. Carga de Datos Normalizados (BCNF) en RelaX

La extracción automatizada de la muestra normalizada en Forma Normal de Boyce-Codd (BCNF) se implementó en [`relax/exportar-grupo.py`](relax/exportar-grupo.py), generando el archivo versionado [`relax/grupo.txt`](relax/grupo.txt).

El script recorre las **17 tablas** del esquema en orden topológico (primero catálogos y entidades padre como `CODIGO_POSTAL`, `CATALOGO_MODELO`, `COBERTURA`, `ACCIDENTE`, `TALLER` y `REPARACION`; posteriormente entidades débiles y tablas puente filtradas mediante cláusulas `IN`), extrayendo hasta 30 tuplas por relación y garantizando **cero llaves foráneas huérfanas** al cargarse en el **Editor de Grupo** de [RelaX](https://dbis-uibk.github.io/relax/).

---

## Ejercicio 2.2. Consultas en Álgebra Relacional (Proyecto Propio: Sistema de Seguros de Auto)

### Grupo A: Selección ($\sigma$) y Proyección ($\pi$)

#### Consulta 01 — Automóviles modelo 2020 o más recientes
1. **Pregunta de negocio:** ¿Qué matrícula, modelo y año tienen los vehículos de tipo `AUTOMOVIL` fabricados a partir del año 2020?
2. **Notación formal en Álgebra Relacional:**
   $$\text{AutosRecientes} \leftarrow \sigma_{\text{tipo\_vehiculo} = \text{'AUTOMOVIL'} \wedge \text{anio} \ge 2020}(\text{VEHICULO})$$
   $$\pi_{\text{MATRICULA}, \text{modelo}, \text{anio}}(\text{AutosRecientes})$$
3. **Sintaxis ejecutada en RelaX:**
   ```text
   π MATRICULA, modelo, anio (σ tipo_vehiculo = 'AUTOMOVIL' ∧ anio >= 2020 (VEHICULO))
   ```
4. **Evidencia en RelaX (árbol de operadores y tabla de resultados):**  
   ![Consulta 01 - Selección y proyección sobre VEHICULO](evidencias/consulta01.png)
5. **Consulta SQL equivalente (PostgreSQL 16):**
   ```sql
   SELECT DISTINCT "MATRICULA", "modelo", "anio"
   FROM "VEHICULO"
   WHERE "tipo_vehiculo" = 'AUTOMOVIL'
     AND "anio" >= 2020;
   ```

---

#### Consulta 02 — Pólizas con prima superior a \$10,000.00 MXN
1. **Pregunta de negocio:** ¿Qué número de póliza, identificador de cliente titular y prima total corresponden a los contratos cuya prima supera los \$10,000.00 MXN?
2. **Notación formal en Álgebra Relacional:**
   $$\pi_{\text{NUM\_POLIZA}, \text{ID\_CLIENTE}, \text{prima\_total}}\left(\sigma_{\text{prima\_total} > 10000}(\text{POLIZA})\right)$$
3. **Sintaxis ejecutada en RelaX:**
   ```text
   π NUM_POLIZA, ID_CLIENTE, prima_total (σ prima_total > 10000 (POLIZA))
   ```
4. **Evidencia en RelaX (árbol de operadores y tabla de resultados):**  
   ![Consulta 02 - Selección y proyección sobre POLIZA](evidencias/consulta02.png)
5. **Consulta SQL equivalente (PostgreSQL 16):**
   ```sql
   SELECT DISTINCT "NUM_POLIZA", "ID_CLIENTE", "prima_total"
   FROM "POLIZA"
   WHERE "prima_total" > 10000.00;
   ```

---

#### Consulta 03 — Reclamaciones aprobadas o pagadas
1. **Pregunta de negocio:** ¿Qué accidentes, pólizas y números de pago tienen trámites de reclamación con estado `APROBADA` o `PAGADA`?
2. **Notación formal en Álgebra Relacional:**
   $$\pi_{\text{ID\_ACCIDENTE}, \text{NUM\_POLIZA}, \text{NUM\_DE\_PAGO}, \text{estado}}\left(\sigma_{\text{estado} = \text{'APROBADA'} \vee \text{estado} = \text{'PAGADA'}}(\text{RECLAMACION})\right)$$
3. **Sintaxis ejecutada en RelaX:**
   ```text
   π ID_ACCIDENTE, NUM_POLIZA, NUM_DE_PAGO, estado (σ estado = 'APROBADA' ∨ estado = 'PAGADA' (RECLAMACION))
   ```
4. **Evidencia en RelaX (árbol de operadores y tabla de resultados):**  
   ![Consulta 03 - Selección y proyección sobre RECLAMACION](evidencias/consulta03.png)
5. **Consulta SQL equivalente (PostgreSQL 16):**
   ```sql
   SELECT DISTINCT "ID_ACCIDENTE", "NUM_POLIZA", "NUM_DE_PAGO", "estado"
   FROM "RECLAMACION"
   WHERE "estado" IN ('APROBADA', 'PAGADA');
   ```

---

### Grupo B: Teoría de Conjuntos — Unión ($\cup$), Diferencia ($-$) e Intersección ($\cap$)

#### Consulta 04 — Unión ($\cup$): Matrículas especializadas como automóvil o motocicleta
1. **Pregunta de negocio:** ¿Cuáles son todas las matrículas registradas en alguna de las tablas de especialización (`AUTOMOVIL` o `MOTOCICLETA`)?
2. **Notación formal en Álgebra Relacional:**
   $$\pi_{\text{MATRICULA}}(\text{AUTOMOVIL}) \cup \pi_{\text{MATRICULA}}(\text{MOTOCICLETA})$$
3. **Sintaxis ejecutada en RelaX:**
   ```text
   π MATRICULA (AUTOMOVIL) ∪ π MATRICULA (MOTOCICLETA)
   ```
4. **Evidencia en RelaX (árbol de operadores y tabla de resultados):**  
   ![Consulta 04 - Unión de matrículas especializadas](evidencias/consulta04.png)
5. **Consulta SQL equivalente (PostgreSQL 16):**
   ```sql
   SELECT "MATRICULA" FROM "AUTOMOVIL"
   UNION
   SELECT "MATRICULA" FROM "MOTOCICLETA";
   ```

---

#### Consulta 05 — Diferencia ($-$): Vehículos asegurados sin siniestros registrados
1. **Pregunta de negocio:** ¿Qué matrículas de vehículos registrados en el sistema nunca han participado en un accidente vial?
2. **Notación formal en Álgebra Relacional:**
   $$\pi_{\text{MATRICULA}}(\text{VEHICULO}) - \pi_{\text{MATRICULA}}(\text{VEHICULO\_ACCIDENTE})$$
3. **Sintaxis ejecutada en RelaX:**
   ```text
   π MATRICULA (VEHICULO) - π MATRICULA (VEHICULO_ACCIDENTE)
   ```
4. **Evidencia en RelaX (árbol de operadores y tabla de resultados):**  
   ![Consulta 05 - Diferencia de vehículos sin accidentes](evidencias/consulta05.png)
5. **Consulta SQL equivalente (PostgreSQL 16):**
   ```sql
   SELECT "MATRICULA" FROM "VEHICULO"
   EXCEPT
   SELECT "MATRICULA" FROM "VEHICULO_ACCIDENTE";
   ```

---

#### Consulta 06 — Intersección ($\cap$): Automóviles involucrados en algún accidente
1. **Pregunta de negocio:** ¿Qué matrículas corresponden específicamente a automóviles que han estado involucrados en al menos un accidente?
2. **Notación formal en Álgebra Relacional:**
   $$\pi_{\text{MATRICULA}}(\text{AUTOMOVIL}) \cap \pi_{\text{MATRICULA}}(\text{VEHICULO\_ACCIDENTE})$$
3. **Sintaxis ejecutada en RelaX:**
   ```text
   π MATRICULA (AUTOMOVIL) ∩ π MATRICULA (VEHICULO_ACCIDENTE)
   ```
4. **Evidencia en RelaX (árbol de operadores y tabla de resultados):**  
   ![Consulta 06 - Intersección de automóviles accidentados](evidencias/consulta06.png)
5. **Consulta SQL equivalente (PostgreSQL 16):**
   ```sql
   SELECT "MATRICULA" FROM "AUTOMOVIL"
   INTERSECT
   SELECT "MATRICULA" FROM "VEHICULO_ACCIDENTE";
   ```

---

### Grupo C: Producto Cartesiano ($\times$)

#### Consulta 07 — Producto cartesiano sin condición de reunión
1. **Pregunta de negocio:** ¿Qué combinaciones posibles existen al emparejar cada cliente con cada cobertura disponible en el catálogo sin filtrar por póliza contratada?
2. **Por qué casi nunca se usa solo:** El producto cartesiano ($\text{CLIENTE} \times \text{COBERTURA}$) combina cada una de las $N$ filas de clientes con las $M$ filas de coberturas, generando $N \times M$ tuplas donde la gran mayoría son asociaciones ficticias (clientes vinculados a coberturas que no han contratado). En la práctica solo sirve como paso intermedio antes de aplicar una selección ($\sigma$) para construir una reunión ($\bowtie$).
3. **Notación formal en Álgebra Relacional:**
   $$\pi_{\text{ID\_CLIENTE}, \text{nombre}, \text{ID\_COBERTURA}, \text{descripcion}}(\text{CLIENTE} \times \text{COBERTURA})$$
4. **Sintaxis ejecutada en RelaX:**
   ```text
   π ID_CLIENTE, nombre, ID_COBERTURA, descripcion (CLIENTE ⨯ COBERTURA)
   ```
5. **Evidencia en RelaX (árbol de operadores y tabla de resultados):**  
   ![Consulta 07 - Producto cartesiano CLIENTE y COBERTURA](evidencias/consulta07.png)
6. **Consulta SQL equivalente (PostgreSQL 16):**
   ```sql
   SELECT DISTINCT c."ID_CLIENTE", c."nombre", cob."ID_COBERTURA", cob."descripcion"
   FROM "CLIENTE" c
   CROSS JOIN "COBERTURA" cob;
   ```

---

### Grupo D: Reunión Natural ($\bowtie$), Reunión Theta ($\bowtie_{\theta}$) y Reunión Externa ($\bowtie_{\text{izq}}$)

#### Consulta 08 — Reunión natural ($\bowtie$): Clientes con su ciudad de residencia (reconstrucción BCNF)
1. **Pregunta de negocio:** ¿Cuál es el nombre, código postal y ciudad de residencia de cada cliente registrado?
2. **Qué filas se pierden y cuáles se conservan:** Se conservan todos los clientes que tienen un `codigo_postal` coincidente en `CODIGO_POSTAL` (el 100% gracias a la integridad referencial). Si existiera un código postal registrado en el catálogo `CODIGO_POSTAL` sin ningún cliente asociado, esa fila del catálogo se perdería en el resultado.
3. **Notación formal en Álgebra Relacional:**
   $$\pi_{\text{ID\_CLIENTE}, \text{nombre}, \text{codigo\_postal}, \text{ciudad}}(\text{CLIENTE} \bowtie \text{CODIGO\_POSTAL})$$
4. **Sintaxis ejecutada en RelaX:**
   ```text
   π ID_CLIENTE, nombre, codigo_postal, ciudad (CLIENTE ⋈ CODIGO_POSTAL)
   ```
5. **Evidencia en RelaX (árbol de operadores y tabla de resultados):**  
   ![Consulta 08 - Reunión natural CLIENTE y CODIGO_POSTAL](evidencias/consulta08.png)
6. **Consulta SQL equivalente (PostgreSQL 16):**
   ```sql
   SELECT DISTINCT "ID_CLIENTE", "nombre", "codigo_postal", "ciudad"
   FROM "CLIENTE"
   NATURAL JOIN "CODIGO_POSTAL";
   ```

---

#### Consulta 09 — Reunión theta ($\bowtie_{\theta}$): Automóviles de 4 puertas con sus datos generales
1. **Pregunta de negocio:** ¿Qué matrícula, modelo, año y tipo de transmisión tienen los vehículos que son automóviles de exactamente 4 puertas?
2. **Qué filas se pierden y cuáles se conservan:** Se pierden todas las motocicletas (que no existen en la tabla `AUTOMOVIL`) y todos los automóviles de 2, 3 o 5 puertas; únicamente se conservan las parejas donde coincide la matrícula y se cumple la condición $\text{num\_puertas} = 4$.
3. **Notación formal en Álgebra Relacional:**
   $$\pi_{\text{VEHICULO.MATRICULA}, \text{modelo}, \text{anio}, \text{tipo\_transmision}}\left(\text{VEHICULO} \bowtie_{\text{VEHICULO.MATRICULA} = \text{AUTOMOVIL.MATRICULA} \wedge \text{num\_puertas} = 4} \text{AUTOMOVIL}\right)$$
4. **Sintaxis ejecutada en RelaX:**
   ```text
   π VEHICULO.MATRICULA, modelo, anio, tipo_transmision (VEHICULO ⋈ VEHICULO.MATRICULA = AUTOMOVIL.MATRICULA ∧ num_puertas = 4 AUTOMOVIL)
   ```
5. **Evidencia en RelaX (árbol de operadores y tabla de resultados):**  
   ![Consulta 09 - Reunión theta VEHICULO y AUTOMOVIL](evidencias/consulta09.png)
6. **Consulta SQL equivalente (PostgreSQL 16):**
   ```sql
   SELECT DISTINCT v."MATRICULA", v."modelo", v."anio", a."tipo_transmision"
   FROM "VEHICULO" v
   JOIN "AUTOMOVIL" a
     ON v."MATRICULA" = a."MATRICULA"
    AND a."num_puertas" = 4;
   ```

---

#### Consulta 10 — Reunión externa izquierda ($\bowtie_{\text{izq}}$): Todos los clientes y sus pólizas (tengan o no contrato)
1. **Pregunta de negocio:** ¿Qué clientes están registrados en la aseguradora junto con los números de póliza que tienen contratados, incluyendo a quienes aún no tienen póliza?
2. **Qué filas se pierden y cuáles se conservan:** Se conservan todas las filas de la relación izquierda (`CLIENTE`); los clientes que aún no cuentan con póliza contratada aparecen en el resultado con `NUM_POLIZA = null` y `prima_total = null` en lugar de perderse como ocurriría en una reunión interna.
3. **Notación formal en Álgebra Relacional:**
   $$\pi_{\text{ID\_CLIENTE}, \text{nombre}, \text{NUM\_POLIZA}, \text{prima\_total}}(\text{CLIENTE} \bowtie_{\text{izq}} \text{POLIZA})$$
4. **Sintaxis ejecutada en RelaX:**
   ```text
   π ID_CLIENTE, nombre, NUM_POLIZA, prima_total (CLIENTE ⟕ POLIZA)
   ```
5. **Evidencia en RelaX (árbol de operadores y tabla de resultados):**  
   ![Consulta 10 - Reunión externa izquierda CLIENTE y POLIZA](evidencias/consulta10.png)
6. **Consulta SQL equivalente (PostgreSQL 16):**
   ```sql
   SELECT DISTINCT c."ID_CLIENTE", c."nombre", p."NUM_POLIZA", p."prima_total"
   FROM "CLIENTE" c
   LEFT JOIN "POLIZA" p
     ON c."ID_CLIENTE" = p."ID_CLIENTE";
   ```

---

### Grupo E: Funciones Agregadas y Agrupación ($\gamma$)

#### Consulta 11 — Conteo de vehículos y año promedio por marca fabricante
1. **Pregunta de negocio:** ¿Cuántos vehículos asegurados y qué año promedio de fabricación tiene cada marca automotriz?
2. **Notación formal en Álgebra Relacional:**
   $$\text{VehiculosConMarca} \leftarrow \text{VEHICULO} \bowtie \text{CATALOGO\_MODELO}$$
   $$\gamma_{\text{marca}; \text{COUNT}(\text{MATRICULA}) \rightarrow \text{total\_vehiculos}, \text{AVG}(\text{anio}) \rightarrow \text{anio\_promedio}}(\text{VehiculosConMarca})$$
3. **Sintaxis ejecutada en RelaX:**
   ```text
   γ marca; count(MATRICULA)→total_vehiculos, avg(anio)→anio_promedio (VEHICULO ⋈ CATALOGO_MODELO)
   ```
4. **Evidencia en RelaX (árbol de operadores y tabla de resultados):**  
   ![Consulta 11 - Agrupación por marca fabricante](evidencias/consulta11.png)
5. **Consulta SQL equivalente (PostgreSQL 16):**
   ```sql
   SELECT cm."marca",
          COUNT(v."MATRICULA") AS total_vehiculos,
          ROUND(AVG(v."anio"), 2) AS anio_promedio
   FROM "VEHICULO" v
   JOIN "CATALOGO_MODELO" cm ON v."modelo" = cm."modelo"
   GROUP BY cm."marca";
   ```

---

#### Consulta 12 — Total de abonos y monto acumulado liquidado por póliza
1. **Pregunta de negocio:** ¿Cuántos pagos individuales se han emitido y cuál es el monto total liquidado por cada número de póliza?
2. **Notación formal en Álgebra Relacional:**
   $$\gamma_{\text{NUM\_POLIZA}; \text{COUNT}(\text{ID\_PAGO\_REC}) \rightarrow \text{num\_pagos}, \text{SUM}(\text{monto}) \rightarrow \text{monto\_total\_pagado}}(\text{PAGO\_RECLAMACION})$$
3. **Sintaxis ejecutada en RelaX:**
   ```text
   γ NUM_POLIZA; count(ID_PAGO_REC)→num_pagos, sum(monto)→monto_total_pagado (PAGO_RECLAMACION)
   ```
4. **Evidencia en RelaX (árbol de operadores y tabla de resultados):**  
   ![Consulta 12 - Agrupación de pagos por póliza](evidencias/consulta12.png)
5. **Consulta SQL equivalente (PostgreSQL 16):**
   ```sql
   SELECT "NUM_POLIZA",
          COUNT("ID_PAGO_REC") AS num_pagos,
          SUM("monto") AS monto_total_pagado
   FROM "PAGO_RECLAMACION"
   GROUP BY "NUM_POLIZA";
   ```

---

### Grupo F: División ($\div$)

#### Consulta 13 — Pólizas que incluyen absolutamente todas las coberturas del catálogo
1. **Pregunta de negocio:** ¿Qué números de póliza tienen contratadas todas las coberturas disponibles en la tabla `COBERTURA`?
2. **Notación formal en Álgebra Relacional:**
   $$\text{PolizasCoberturas} \leftarrow \pi_{\text{NUM\_POLIZA}, \text{ID\_COBERTURA}}(\text{POLIZA\_COBERTURA})$$
   $$\text{TodasCoberturas} \leftarrow \pi_{\text{ID\_COBERTURA}}(\text{COBERTURA})$$
   $$\text{PolizasCoberturas} \div \text{TodasCoberturas}$$
3. **Sintaxis ejecutada en RelaX:**
   ```text
   π NUM_POLIZA, ID_COBERTURA (POLIZA_COBERTURA) ÷ π ID_COBERTURA (COBERTURA)
   ```
4. **Evidencia en RelaX (árbol de operadores y tabla de resultados):**  
   ![Consulta 13 - División de pólizas con todas las coberturas](evidencias/consulta13.png)
5. **Consulta SQL equivalente (PostgreSQL 16):**
   ```sql
   SELECT DISTINCT p."NUM_POLIZA"
   FROM "POLIZA_COBERTURA" p
   WHERE NOT EXISTS (
       SELECT c."ID_COBERTURA"
       FROM "COBERTURA" c
       WHERE NOT EXISTS (
           SELECT 1
           FROM "POLIZA_COBERTURA" pc
           WHERE pc."NUM_POLIZA" = p."NUM_POLIZA"
             AND pc."ID_COBERTURA" = c."ID_COBERTURA"
       )
   );
   ```

---

## Ejercicio 2.3. El Álgebra del Proyecto Asignado (`DWSismos`)

Se modelaron y ejecutaron tres consultas analíticas representativas del Sistema de Visualización de Datos Sísmicos (`DWSismos`) sobre su esquema en estrella (`HECHOS_SISMOS`, `DIM_TIEMPO`, `DIM_UBICACION`, `DIM_MAGNITUD`).

### Consulta 14 (DWSismos 01) — Sismos fuertes ($\ge 6.0$) ocurridos en el estado de Oaxaca
1. **Pregunta analítica:** ¿Qué fecha, magnitud, profundidad en kilómetros y localidad de referencia registraron los sismos de magnitud mayor o igual a $6.0$ en el estado de Oaxaca?
2. **Notación formal en Álgebra Relacional:**
   $$\pi_{\text{fecha}, \text{magnitud}, \text{profundidad\_km}, \text{referencia\_localidad}}\left(\left(\sigma_{\text{magnitud} \ge 6.0}(\text{HECHOS\_SISMOS}) \bowtie \sigma_{\text{estado} = \text{'Oaxaca'}}(\text{DIM\_UBICACION})\right) \bowtie \text{DIM\_TIEMPO}\right)$$
3. **Sintaxis ejecutada en RelaX:**
   ```text
   π fecha, magnitud, profundidad_km, referencia_localidad ((σ magnitud >= 6.0 (HECHOS_SISMOS) ⋈ σ estado = 'Oaxaca' (DIM_UBICACION)) ⋈ DIM_TIEMPO)
   ```
4. **Evidencia en RelaX (árbol de operadores y tabla de resultados):**  
   ![Consulta 14 - DWSismos Sismos fuertes en Oaxaca](evidencias/consulta14.png)
5. **Consulta SQL equivalente (PostgreSQL 16):**
   ```sql
   SELECT t.fecha, h.magnitud, h.profundidad_km, u.referencia_localidad
   FROM hechos_sismos h
   JOIN dim_ubicacion u ON h.id_ubicacion = u.id_ubicacion
   JOIN dim_tiempo t ON h.id_tiempo = t.id_tiempo
   WHERE h.magnitud >= 6.0
     AND u.estado = 'Oaxaca';
   ```

---

### Consulta 15 (DWSismos 02) — Conteo de eventos y magnitud máxima por estado en el año 2024
1. **Pregunta analítica:** ¿Cuántos sismos ocurrieron y cuál fue la magnitud máxima registrada por cada entidad federativa durante el año 2024?
2. **Notación formal en Álgebra Relacional:**
   $$\gamma_{\text{estado}; \text{COUNT}(\text{id\_sismo}) \rightarrow \text{total\_sismos}, \text{MAX}(\text{magnitud}) \rightarrow \text{magnitud\_max}}\left(\left(\text{HECHOS\_SISMOS} \bowtie \sigma_{\text{anio} = 2024}(\text{DIM\_TIEMPO})\right) \bowtie \text{DIM\_UBICACION}\right)$$
3. **Sintaxis ejecutada en RelaX:**
   ```text
   γ estado; count(id_sismo)→total_sismos, max(magnitud)→magnitud_max ((HECHOS_SISMOS ⋈ σ anio = 2024 (DIM_TIEMPO)) ⋈ DIM_UBICACION)
   ```
4. **Evidencia en RelaX (árbol de operadores y tabla de resultados):**  
   ![Consulta 15 - DWSismos Conteo y magnitud máxima por estado en 2024](evidencias/consulta15.png)
5. **Consulta SQL equivalente (PostgreSQL 16):**
   ```sql
   SELECT u.estado,
          COUNT(h.id_sismo) AS total_sismos,
          MAX(h.magnitud) AS magnitud_max
   FROM hechos_sismos h
   JOIN dim_tiempo t ON h.id_tiempo = t.id_tiempo
   JOIN dim_ubicacion u ON h.id_ubicacion = u.id_ubicacion
   WHERE t.anio = 2024
   GROUP BY u.estado;
   ```

---

### Consulta 16 (DWSismos 03) — Estados sin registro de sismos mayores ($\ge 7.0$)
1. **Pregunta analítica:** ¿Qué entidades federativas registradas en la dimensión de ubicación no han presentado sismos de magnitud mayor o igual a $7.0$?
2. **Notación formal en Álgebra Relacional:**
   $$\pi_{\text{estado}}(\text{DIM\_UBICACION}) - \pi_{\text{estado}}\left(\sigma_{\text{magnitud} \ge 7.0}(\text{HECHOS\_SISMOS}) \bowtie \text{DIM\_UBICACION}\right)$$
3. **Sintaxis ejecutada en RelaX:**
   ```text
   π estado (DIM_UBICACION) - π estado (σ magnitud >= 7.0 (HECHOS_SISMOS) ⋈ DIM_UBICACION)
   ```
4. **Evidencia en RelaX (árbol de operadores y tabla de resultados):**  
   ![Consulta 16 - DWSismos Estados sin sismos mayores a 7.0](evidencias/consulta16.png)
5. **Consulta SQL equivalente (PostgreSQL 16):**
   ```sql
   SELECT DISTINCT estado FROM dim_ubicacion
   EXCEPT
   SELECT DISTINCT u.estado
   FROM hechos_sismos h
   JOIN dim_ubicacion u ON h.id_ubicacion = u.id_ubicacion
   WHERE h.magnitud >= 7.0;
   ```