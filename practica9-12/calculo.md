# Parte 1. Cálculo Relacional (`practica9-12/calculo.md`)

Base de datos de referencia: **`seguros_db`** (esquema normalizado a BCNF en [practica6-8/migraciones/004-normalizacion.sql](../practica6-8/migraciones/004-normalizacion.sql) y grupo RelaX `SegurosAuto_BCNF` en [practica6-8/relax/grupo.txt](../practica6-8/relax/grupo.txt)).

---

## Ejercicio 1.1. Consultas en cálculo de tuplas (TRC)

Todas las variables de tupla quedan atadas explícitamente a su relación para garantizar expresiones seguras. En la sintaxis de RelaX (pestaña **TRC**), el cuantificador universal $\forall$ se expresa mediante doble negación ($\neg \exists \dots \neg$, es decir, `not exists ... and not exists ...`). Cada consulta incluye su validación tanto en RelaX (`SegurosAuto_BCNF`) como en PostgreSQL 16 (`seguros_db`).

### Consulta 1: Motocicletas posteriores a 2015 (selección y proyección segura)

- **Pregunta del dominio:** ¿Qué vehículos registrados son de tipo `'MOTOCICLETA'` y de año posterior a 2015?
- **Expresión en cálculo de tuplas (notación formal):**
  $$\{ v.\text{MATRICULA}, v.\text{modelo}, v.\text{anio} \mid \text{VEHICULO}(v) \land v.\text{tipo\_vehiculo} = \text{'MOTOCICLETA'} \land v.\text{anio} > 2015 \}$$
- **Expresión para RelaX (pestaña TRC):**
  ```text
  { v.MATRICULA, v.modelo, v.anio | VEHICULO(v) and v.tipo_vehiculo = 'MOTOCICLETA' and v.anio > 2015 }
  ```
- **Consulta SQL equivalente:**
  ```sql
  SELECT v."MATRICULA", v.modelo, v.anio
  FROM "VEHICULO" v
  WHERE v.tipo_vehiculo = 'MOTOCICLETA' AND v.anio > 2015
  ORDER BY v."MATRICULA";
  ```
- **Comprobación en PostgreSQL (`seguros_db`):**
  ```text
   MATRICULA | modelo  | anio 
  -----------+---------+------
   JKL-78-90 | YZF-R3  | 2016
   YZA-78-90 | CBR500R | 2020
  (2 rows)
  ```
- **Evidencia en RelaX (pestaña TRC):**

  ![Evidencia RelaX Consulta 1](evidencias/relax-consulta1.jpg)

### Consulta 2: Clientes residentes en la ciudad `'Cache'` (uso de $\exists$ → `EXISTS`)

- **Pregunta del dominio:** ¿Qué clientes tienen un código postal perteneciente a la ciudad `'Cache'`?
- **Expresión en cálculo de tuplas (notación formal):**
  $$\{ c.\text{ID\_CLIENTE}, c.\text{nombre}, c.\text{codigo\_postal} \mid \text{CLIENTE}(c) \land \exists cp \, (\text{CODIGO\_POSTAL}(cp) \land cp.\text{codigo\_postal} = c.\text{codigo\_postal} \land cp.\text{ciudad} = \text{'Cache'}) \}$$
- **Expresión para RelaX (pestaña TRC):**
  ```text
  { c.ID_CLIENTE, c.nombre, c.codigo_postal | CLIENTE(c) and exists cp (CODIGO_POSTAL(cp) and cp.codigo_postal = c.codigo_postal and cp.ciudad = 'Cache') }
  ```
- **Consulta SQL equivalente:**
  ```sql
  SELECT c."ID_CLIENTE", c.nombre, c.codigo_postal
  FROM "CLIENTE" c
  WHERE EXISTS (
      SELECT 1
      FROM "CODIGO_POSTAL" cp
      WHERE cp.codigo_postal = c.codigo_postal
        AND cp.ciudad = 'Cache'
  )
  ORDER BY c."ID_CLIENTE";
  ```
- **Comprobación en PostgreSQL (`seguros_db`):**
  ```text
   ID_CLIENTE |     nombre      | codigo_postal 
  ------------+-----------------+---------------
            1 | Juan Pérez      | 84319
            2 | María Rodríguez | 84321
  (2 rows)
  ```
- **Evidencia en RelaX (pestaña TRC):**

  ![Evidencia RelaX Consulta 2](evidencias/relax-consulta2.jpg)

### Consulta 3: Clientes con al menos una póliza con reclamación aprobada (uso anidado de $\exists$ → `EXISTS`)

- **Pregunta del dominio:** ¿Qué clientes poseen al menos una póliza que tenga registrada una reclamación en estado `'APROBADA'`?
- **Expresión en cálculo de tuplas (notación formal):**
  $$\{ c.\text{ID\_CLIENTE}, c.\text{nombre} \mid \text{CLIENTE}(c) \land \exists p \, (\text{POLIZA}(p) \land p.\text{ID\_CLIENTE} = c.\text{ID\_CLIENTE} \land \exists r \, (\text{RECLAMACION}(r) \land r.\text{NUM\_POLIZA} = p.\text{NUM\_POLIZA} \land r.\text{estado} = \text{'APROBADA'})) \}$$
- **Expresión para RelaX (pestaña TRC):**
  ```text
  { c.ID_CLIENTE, c.nombre | CLIENTE(c) and exists p (POLIZA(p) and p.ID_CLIENTE = c.ID_CLIENTE and exists r (RECLAMACION(r) and r.NUM_POLIZA = p.NUM_POLIZA and r.estado = 'APROBADA')) }
  ```
- **Consulta SQL equivalente:**
  ```sql
  SELECT c."ID_CLIENTE", c.nombre
  FROM "CLIENTE" c
  WHERE EXISTS (
      SELECT 1
      FROM "POLIZA" p
      WHERE p."ID_CLIENTE" = c."ID_CLIENTE"
        AND EXISTS (
            SELECT 1
            FROM "RECLAMACION" r
            WHERE r."NUM_POLIZA" = p."NUM_POLIZA"
              AND r.estado = 'APROBADA'
        )
  )
  ORDER BY c."ID_CLIENTE";
  ```
- **Comprobación en PostgreSQL (`seguros_db`):**
  ```text
   ID_CLIENTE |       nombre        
  ------------+---------------------
            1 | Juan Pérez
            2 | María Rodríguez
            3 | Ernesto García
            4 | Patricia López
            5 | Guillermo Hernández
  (5 rows)
  ```
- **Evidencia en RelaX (pestaña TRC):**

  ![Evidencia RelaX Consulta 3](evidencias/relax-consulta3.jpg)

### Consulta 4: Pólizas con todas las coberturas del catálogo (uso de $\forall$ → `NOT EXISTS`)

- **Pregunta del dominio:** ¿Qué pólizas cuentan con **todas** las coberturas disponibles en el catálogo `COBERTURA`?
- **Expresión en cálculo de tuplas (con cuantificador universal $\forall$):**
  $$\{ p.\text{NUM\_POLIZA} \mid \text{POLIZA}(p) \land \forall c \, (\text{COBERTURA}(c) \rightarrow \exists pc \, (\text{POLIZA\_COBERTURA}(pc) \land pc.\text{NUM\_POLIZA} = p.\text{NUM\_POLIZA} \land pc.\text{ID\_COBERTURA} = c.\text{ID\_COBERTURA})) \}$$
- **Expresión para RelaX (pestaña TRC, convirtiendo $\forall$ en $\neg\exists\dots\neg$):**
  ```text
  { p.NUM_POLIZA | POLIZA(p) and not exists c (COBERTURA(c) and not exists pc (POLIZA_COBERTURA(pc) and pc.NUM_POLIZA = p.NUM_POLIZA and pc.ID_COBERTURA = c.ID_COBERTURA)) }
  ```
- **Consulta SQL equivalente:**
  ```sql
  SELECT p."NUM_POLIZA"
  FROM "POLIZA" p
  WHERE NOT EXISTS (
      SELECT 1
      FROM "COBERTURA" c
      WHERE NOT EXISTS (
          SELECT 1
          FROM "POLIZA_COBERTURA" pc
          WHERE pc."NUM_POLIZA" = p."NUM_POLIZA"
            AND pc."ID_COBERTURA" = c."ID_COBERTURA"
      )
  )
  ORDER BY p."NUM_POLIZA";
  ```
- **Comprobación en PostgreSQL (`seguros_db`):**
  ```text
    NUM_POLIZA  
  --------------
   POL-2020-001
  (1 row)
  ```
- **Evidencia en RelaX (pestaña TRC):**

  ![Evidencia RelaX Consulta 4](evidencias/relax-consulta4.jpg)

### Consulta 5: Talleres sin reparaciones asignadas (uso de $\neg\exists$ → `NOT EXISTS`)

- **Pregunta del dominio:** ¿Qué talleres registrados en el catálogo no han participado en ninguna reparación?
- **Expresión en cálculo de tuplas (notación formal):**
  $$\{ t.\text{RFC\_TALLER}, t.\text{nombre} \mid \text{TALLER}(t) \land \neg \exists rep \, (\text{REPARA}(rep) \land rep.\text{RFC\_TALLER} = t.\text{RFC\_TALLER}) \}$$
- **Expresión para RelaX (pestaña TRC):**
  ```text
  { t.RFC_TALLER, t.nombre | TALLER(t) and not exists rep (REPARA(rep) and rep.RFC_TALLER = t.RFC_TALLER) }
  ```
- **Consulta SQL equivalente:**
  ```sql
  SELECT t."RFC_TALLER", t.nombre
  FROM "TALLER" t
  WHERE NOT EXISTS (
      SELECT 1
      FROM "REPARA" rep
      WHERE rep."RFC_TALLER" = t."RFC_TALLER"
  )
  ORDER BY t."RFC_TALLER";
  ```
- **Comprobación en PostgreSQL (`seguros_db`):**
  ```text
    RFC_TALLER   |           nombre           
  ---------------+----------------------------
   TALL880303DEF | MotoServicio Especializado
  (1 row)
  ```
- **Evidencia en RelaX (pestaña TRC):**

  ![Evidencia RelaX Consulta 5](evidencias/relax-consulta5.jpg)

---

## Ejercicio 1.2. Cálculo relacional de dominios (DRC)

Se toma la **Consulta 2** (clientes cuyo código postal pertenece a la ciudad `'Cache'`) para expresarla en cálculo relacional de dominios.

### Esquema posicional de las relaciones involucradas
- $\text{CLIENTE}(\text{ID\_CLIENTE}, \text{rfc}, \text{nombre}, \text{codigo\_postal}, \text{calle}, \text{numero\_exterior}, \text{colonia})$ — 7 atributos.
- $\text{CODIGO\_POSTAL}(\text{codigo\_postal}, \text{ciudad})$ — 2 atributos.

### Expresión en cálculo de dominios (DRC)
$$\{ \langle id, nom, cp \rangle \mid \exists r, \exists cal, \exists num, \exists col \, (\text{CLIENTE}(id, r, nom, cp, cal, num, col) \land \text{CODIGO\_POSTAL}(cp, \text{'Cache'})) \}$$

### Comparación entre cálculo de tuplas (TRC) y cálculo de dominios (DRC)

| Aspecto | Cálculo de Tuplas (TRC) | Cálculo de Dominios (DRC) |
| :--- | :--- | :--- |
| **Variables que aparecen** | Solo 2 variables de tupla: $c$ (para `CLIENTE`) y $cp$ (para `CODIGO_POSTAL`). | 7 variables escalares de dominio: $id, r, nom, cp, cal, num, col$ (y la constante `'Cache'`). |
| **Forma de enlazar relaciones** | Por igualdad explícita de atributos: $cp.\text{codigo\_postal} = c.\text{codigo\_postal}$. | Por reutilización posicional de la misma variable $cp$ en ambos predicados. |
| **Claridad y mantenibilidad** | **Resulta más claro** en tablas con muchos atributos, porque no obliga a declarar ni recordar la posición de columnas no proyectadas (como `rfc`, `calle`, `numero_exterior`, `colonia`) ni a cuantificarlas existencialmente. | Se vuelve verboso cuando las relaciones tienen muchos atributos; cualquier cambio en el orden o número de columnas de la tabla rompe la expresión posicional. |

---

## Ejercicio 1.3. Una pregunta en tres lenguajes (División)

Se retoma la **Consulta 13 (División)** de las Prácticas 6, 7 y 8 ([practica6-8/algebra.md](../practica6-8/algebra.md) y [practica6-8/consultas/ejecutar-consultas.sql](../practica6-8/consultas/ejecutar-consultas.sql)):

> **Pregunta del dominio:** ¿Qué pólizas cuentan con **todas** las coberturas disponibles en el catálogo `COBERTURA`?

### 1. Álgebra Relacional (lenguaje procedimental)

Con el operador de división ($\div$):
$$\pi_{\text{NUM\_POLIZA}, \text{ID\_COBERTURA}}(\text{POLIZA\_COBERTURA}) \div \pi_{\text{ID\_COBERTURA}}(\text{COBERTURA})$$

Expresada únicamente con operadores primitivos ($\pi, \times, -$):
$$P = \pi_{\text{NUM\_POLIZA}}(\text{POLIZA\_COBERTURA})$$
$$F = \pi_{\text{NUM\_POLIZA}}\big((P \times \pi_{\text{ID\_COBERTURA}}(\text{COBERTURA})) - \pi_{\text{NUM\_POLIZA}, \text{ID\_COBERTURA}}(\text{POLIZA\_COBERTURA})\big)$$
$$\text{Resultado} = P - F$$

### 2. Cálculo Relacional de Tuplas (lenguaje declarativo)

$$\{ p.\text{NUM\_POLIZA} \mid \text{POLIZA\_COBERTURA}(p) \land \neg \exists c \, (\text{COBERTURA}(c) \land \neg \exists pc \, (\text{POLIZA\_COBERTURA}(pc) \land pc.\text{NUM\_POLIZA} = p.\text{NUM\_POLIZA} \land pc.\text{ID\_COBERTURA} = c.\text{ID\_COBERTURA})) \}$$

### 3. SQL (lenguaje declarativo)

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

### ¿Qué lenguaje dice *cómo* obtener el resultado y cuáles dicen solo *qué* se quiere?

- **Álgebra Relacional (procedimental — dice *cómo*):** Especifica una secuencia de operaciones sobre conjuntos de tuplas paso a paso: proyectar las pólizas candidatas $P$, construir el producto cartesiano con todas las coberturas, restar las combinaciones existentes para hallar las faltantes $F$, y finalmente restar $P - F$.
- **Cálculo Relacional de Tuplas y SQL (declarativos — dicen *qué*):** Describen la propiedad lógica que deben cumplir las filas del resultado («pólizas para las que no existe ninguna cobertura del catálogo que no esté asociada a ellas»), sin indicar al motor el algoritmo, el orden de recorrido ni la estrategia de reunión para calcularlo.

### Comprobación de equivalencia en `seguros_db`

En `seguros_db`, `COBERTURA` tiene 3 filas (`1`, `2`, `3`) y `POLIZA_COBERTURA` tiene 7 filas (`POL-2020-001` asociada a `1, 2, 3`; las pólizas `POL-2020-002` a `POL-2020-005` solo tienen la cobertura `1`). Por lo tanto, los tres lenguajes devuelven exactamente la misma tupla:

```text
  NUM_POLIZA  
--------------
 POL-2020-001
(1 row)
```