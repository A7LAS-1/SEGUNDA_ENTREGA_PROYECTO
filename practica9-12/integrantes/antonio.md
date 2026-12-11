# Trabajo Individual — Navarro Domínguez Antonio
**Prácticas 9, 10, 11 y 12 | Bases de Datos (ESCOM - IPN) | Proyecto: `seguros_db`**

---

## 1. Consultas Individuales

### Consulta 1: ¿Qué vehículos han participado en al menos un accidente ocurrido en `'Texas'` pero no tienen ninguna orden de reparación registrada en `"REPARA"`? *(Subconsulta correlacionada con `EXISTS` y `NOT EXISTS`)*

* **Expresión en Cálculo Relacional de Tuplas (TRC):**
  $$\{ v.\text{MATRICULA}, v.\text{tipo\_vehiculo}, v.\text{modelo}, v.\text{anio} \mid \text{VEHICULO}(v) \land \exists va \exists a (\text{VEHICULO\_ACCIDENTE}(va) \land \text{ACCIDENTE}(a) \land va.\text{MATRICULA} = v.\text{MATRICULA} \land va.\text{ID\_ACCIDENTE} = a.\text{ID\_ACCIDENTE} \land a.\text{lugar} \text{ LIKE } \text{'\%Texas\%'}) \land \neg \exists r (\text{REPARA}(r) \land r.\text{MATRICULA} = v.\text{MATRICULA}) \}$$

* **Sentencia SQL:**
```sql
SELECT v."MATRICULA", v.tipo_vehiculo, v.modelo, v.anio
FROM "VEHICULO" v
WHERE EXISTS (
    SELECT 1
    FROM "VEHICULO_ACCIDENTE" va
    INNER JOIN "ACCIDENTE" a ON va."ID_ACCIDENTE" = a."ID_ACCIDENTE"
    WHERE va."MATRICULA" = v."MATRICULA"
      AND a.lugar LIKE '%Texas%'
)
AND NOT EXISTS (
    SELECT 1
    FROM "REPARA" r
    WHERE r."MATRICULA" = v."MATRICULA"
)
ORDER BY v."MATRICULA";
```

* **Resultado en `seguros_db`:**
```text
 MATRICULA | tipo_vehiculo | modelo  | anio
-----------+---------------+---------+------
 PQR-56-78 | AUTOMOVIL     | Mazda3  | 2005
 STU-90-12 | AUTOMOVIL     | Jetta   | 2015
 VWX-34-56 | AUTOMOVIL     | Elantra | 2019
 YZA-78-90 | MOTOCICLETA   | CBR500R | 2020
(4 rows)
```

---

### Consulta 2: ¿Qué motocicletas tienen una cilindrada mayor o igual a $300\text{ cc}$ y manillar de tipo `'DEPORTIVO'`, mostrando su marca y año de fabricación?

* **Expresión en Álgebra Relacional:**
  $$\pi_{\text{MATRICULA}, \text{marca}, \text{modelo}, \text{anio}, \text{cilindrada\_cc}, \text{tipo\_manillar}}\left(\text{VEHICULO} \bowtie \text{CATALOGO\_MODELO} \bowtie \sigma_{\text{cilindrada\_cc} \ge 300 \land \text{tipo\_manillar} = \text{'DEPORTIVO'}}(\text{MOTOCICLETA})\right)$$

* **Sentencia SQL:**
```sql
SELECT v."MATRICULA", cm.marca, v.modelo, v.anio, m.cilindrada_cc, m.tipo_manillar
FROM "VEHICULO" v
INNER JOIN "CATALOGO_MODELO" cm ON v.modelo = cm.modelo
INNER JOIN "MOTOCICLETA" m ON v."MATRICULA" = m."MATRICULA"
WHERE m.cilindrada_cc >= 300
  AND m.tipo_manillar = 'DEPORTIVO'
ORDER BY v."MATRICULA";
```

* **Resultado en `seguros_db`:**
```text
 MATRICULA | marca  | modelo  | anio | cilindrada_cc | tipo_manillar
-----------+--------+---------+------+---------------+---------------
 JKL-78-90 | Yamaha | YZF-R3  | 2016 |           300 | DEPORTIVO
 YZA-78-90 | Honda  | CBR500R | 2020 |           300 | DEPORTIVO
(2 rows)
```

---

### Consulta 3: ¿Qué clientes residen en la ciudad `'Cache'` (según el catálogo normalizado `CODIGO_POSTAL`) y qué números de póliza tienen contratados?

* **Expresión en Álgebra Relacional:**
  $$\pi_{\text{ID\_CLIENTE}, \text{nombre}, \text{codigo\_postal}, \text{ciudad}, \text{NUM\_POLIZA}}\left(\text{CLIENTE} \bowtie \sigma_{\text{ciudad} = \text{'Cache'}}(\text{CODIGO\_POSTAL}) \bowtie \text{POLIZA}\right)$$

* **Sentencia SQL:**
```sql
SELECT c."ID_CLIENTE", c.nombre, c.codigo_postal, cp.ciudad, p."NUM_POLIZA"
FROM "CLIENTE" c
INNER JOIN "CODIGO_POSTAL" cp ON c.codigo_postal = cp.codigo_postal
INNER JOIN "POLIZA" p ON c."ID_CLIENTE" = p."ID_CLIENTE"
WHERE cp.ciudad = 'Cache'
ORDER BY c."ID_CLIENTE", p."NUM_POLIZA";
```

* **Resultado en `seguros_db`:**
```text
 ID_CLIENTE |     nombre      | codigo_postal | ciudad |  NUM_POLIZA
------------+-----------------+---------------+--------+--------------
          1 | Juan Pérez      | 84319         | Cache  | POL-2020-001
          2 | María Rodríguez | 84321         | Cache  | POL-2020-002
(2 rows)
```

---

**Firma:** Navarro Domínguez Antonio
