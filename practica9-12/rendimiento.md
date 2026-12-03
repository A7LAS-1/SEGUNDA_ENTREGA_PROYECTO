# Ejercicio 3.3. Rendimiento (`practica9-12/rendimiento.md`)

Experimento ejecutado en **PostgreSQL 16** (`seguros_db`) sobre una tabla masiva del dominio de seguros (`"HISTORIAL_RECLAMACIONES_MASIVO"`) poblada inicialmente con **200,000 renglones** (y ampliada a 250,000 y 300,000 durante las pruebas de `INSERT` masivo).

## Esquema y carga inicial (200,000 renglones)

```sql
CREATE TABLE "HISTORIAL_RECLAMACIONES_MASIVO" (
    id_evento BIGINT,
    num_poliza VARCHAR(25) NOT NULL,
    estado VARCHAR(20) NOT NULL,
    fecha_evento DATE NOT NULL,
    monto NUMERIC(10,2) NOT NULL,
    ciudad VARCHAR(40) NOT NULL
);

INSERT INTO "HISTORIAL_RECLAMACIONES_MASIVO"
SELECT
    g,
    'POL-2026-' || LPAD(g::text, 6, '0'),
    (ARRAY['APROBADA', 'EN_REVISION', 'PAGADA', 'RECHAZADA'])[1 + (g % 4)],
    DATE '2020-01-01' + (g % 2000),
    ROUND((1000 + (g % 50000) * 0.75)::numeric, 2),
    (ARRAY['Cache', 'Franklin', 'Gregg', 'Hillsborough', 'CDMX'])[1 + (g % 5)]
FROM generate_series(1, 200000) AS g;

ANALYZE "HISTORIAL_RECLAMACIONES_MASIVO";
```

---

## 1. Plan de ejecución real con `EXPLAIN ANALYZE` antes de crear el índice

Consulta con filtro selectivo:
```sql
EXPLAIN (ANALYZE, BUFFERS)
SELECT id_evento, num_poliza, estado, monto
FROM "HISTORIAL_RECLAMACIONES_MASIVO"
WHERE num_poliza = 'POL-2026-142150';
```

Salida real de PostgreSQL:
```text
                                                           QUERY PLAN                                                           
--------------------------------------------------------------------------------------------------------------------------------
 Seq Scan on "HISTORIAL_RECLAMACIONES_MASIVO"  (cost=0.00..4618.00 rows=1 width=41) (actual time=19.299..26.283 rows=1 loops=1)
   Filter: ((num_poliza)::text = 'POL-2026-142150'::text)
   Rows Removed by Filter: 199999
   Buffers: shared hit=2118
 Planning:
   Buffers: shared hit=22
 Planning Time: 0.422 ms
 Execution Time: 26.313 ms
(8 rows)
```

- **Tiempo reportado:** `26.313 ms` (leyendo `2118` páginas en buffer y descartando `199,999` filas).

---

## 2. Plan de ejecución después de `CREATE INDEX` y `ANALYZE`

```sql
CREATE INDEX idx_historial_num_poliza
    ON "HISTORIAL_RECLAMACIONES_MASIVO" (num_poliza);
ANALYZE "HISTORIAL_RECLAMACIONES_MASIVO";

EXPLAIN (ANALYZE, BUFFERS)
SELECT id_evento, num_poliza, estado, monto
FROM "HISTORIAL_RECLAMACIONES_MASIVO"
WHERE num_poliza = 'POL-2026-142150';
```

Salida real de PostgreSQL:
```text
                                                                         QUERY PLAN                                                                         
------------------------------------------------------------------------------------------------------------------------------------------------------------
 Index Scan using idx_historial_num_poliza on "HISTORIAL_RECLAMACIONES_MASIVO"  (cost=0.42..8.44 rows=1 width=40) (actual time=0.058..0.059 rows=1 loops=1)
   Index Cond: ((num_poliza)::text = 'POL-2026-142150'::text)
   Buffers: shared hit=1 read=3
 Planning:
   Buffers: shared hit=22 read=1
 Planning Time: 1.058 ms
 Execution Time: 0.084 ms
(7 rows)
```

- **Tiempo reportado:** `0.084 ms` (leyendo únicamente `4` páginas: `1 hit + 3 read`).

---

## 3. Operador que cambió y mejora de tiempo

- **Operador anterior:** `Seq Scan` (recorrido secuencial completo de toda la tabla).
- **Operador nuevo:** `Index Scan using idx_historial_num_poliza` (búsqueda directa en el árbol B-tree del índice).
- **Mejora de velocidad:** Pasó de `26.313 ms` a `0.084 ms`, es decir, mejoró **313.25 veces** (~313x más rápido).

---

## 4. Consulta que no aprovecha el índice y por qué

```sql
EXPLAIN (ANALYZE, BUFFERS)
SELECT id_evento, num_poliza, estado, monto
FROM "HISTORIAL_RECLAMACIONES_MASIVO"
WHERE num_poliza LIKE '%142150';
```

Salida real de PostgreSQL:
```text
                                                                   QUERY PLAN                                                                   
------------------------------------------------------------------------------------------------------------------------------------------------
 Gather  (cost=1000.00..5473.74 rows=25 width=40) (actual time=33.164..45.121 rows=1 loops=1)
   Workers Planned: 1
   Workers Launched: 1
   Buffers: shared hit=2633
   ->  Parallel Seq Scan on "HISTORIAL_RECLAMACIONES_MASIVO"  (cost=0.00..4471.24 rows=15 width=40) (actual time=23.850..29.436 rows=0 loops=2)
         Filter: ((num_poliza)::text ~~ '%142150'::text)
         Rows Removed by Filter: 125000
         Buffers: shared hit=2633
 Planning:
   Buffers: shared hit=6
 Planning Time: 0.250 ms
 Execution Time: 45.149 ms
(12 rows)
```

- **Por qué no aprovecha el índice:** El índice `idx_historial_num_poliza` es un **B-tree**, que ordena las cadenas lexicográficamente de izquierda a derecha. Al usar `LIKE '%142150'` con comodín inicial (`%`), el prefijo es desconocido y no es posible acotar un rango en el árbol, por lo que el planificador recurre a un `Parallel Seq Scan` (`45.149 ms`).

---

## 5. El costo: espacio en disco e impacto en `INSERT` masivo

### Espacio ocupado por el índice
```sql
SELECT
    pg_size_pretty(pg_relation_size('"HISTORIAL_RECLAMACIONES_MASIVO"')) AS tamano_tabla,
    pg_size_pretty(pg_relation_size('idx_historial_num_poliza')) AS tamano_indice,
    pg_size_pretty(pg_total_relation_size('"HISTORIAL_RECLAMACIONES_MASIVO"')) AS tamano_total;
```

```text
 tamano_tabla | tamano_indice | tamano_total 
--------------+---------------+--------------
 21 MB        | 7720 kB       | 28 MB
(1 row)
```
El índice ocupa **`7720 kB`** (~7.5 MB), equivalente a ~36% del tamaño de los datos de la tabla (`21 MB`).

### Impacto en `INSERT` masivo (50,000 renglones)
Se midió la inserción de 50,000 filas con `\timing on` antes y después de crear el índice:

| Escenario | Filas insertadas | Tiempo reportado | Impacto |
| :--- | :---: | :---: | :--- |
| **Sin índice** | 50,000 | `124.204 ms` | Base |
| **Con `idx_historial_num_poliza`** | 50,000 | `284.373 ms` | **2.29x más lento** (`+160.169 ms`) |

Al existir el índice B-tree, cada inserción debe actualizar tanto el heap de la tabla como la estructura ordenada del índice, duplicando con creces el tiempo de escritura masiva.
