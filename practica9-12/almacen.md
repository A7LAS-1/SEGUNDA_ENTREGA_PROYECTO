# Ejercicio 3.4. El almacén asignado (`DWSismos`)

Script SQL ejecutable: [consultas/almacen_sismos.sql](consultas/almacen_sismos.sql)  
Base de datos utilizada: `dw_sismos` (poblada desde [practica4/proyecto-asignado/poblar_sismos.py](../practica4/proyecto-asignado/poblar_sismos.py)).

---

## 1. Impacto económico y población afectada por entidad federativa

**Pregunta analítica:** ¿Cómo se distribuye el impacto económico y la población afectada por entidad (`dim_zonas`), qué posición ocupa cada estado y qué porcentaje representa sobre el total?

```sql
SELECT
    z.estado,
    COUNT(*) AS eventos,
    SUM(f.poblacion_afectada) AS pob_afectada_total,
    ROUND(SUM(f.impacto_economico)::numeric, 2) AS impacto_econ_total,
    RANK() OVER (ORDER BY SUM(f.impacto_economico) DESC) AS rango_impacto,
    ROUND((100.0 * SUM(f.impacto_economico) / SUM(SUM(f.impacto_economico)) OVER ())::numeric, 2) AS pct_impacto_total
FROM fact_impacto_sismos_imputed f
JOIN dim_zonas z ON f.id_zonas = z.id_zonas
GROUP BY z.estado
ORDER BY rango_impacto;
```

**Resultado devuelto por `dw_sismos`:**
```text
      estado      | eventos | pob_afectada_total | impacto_econ_total | rango_impacto | pct_impacto_total 
------------------+---------+--------------------+--------------------+---------------+-------------------
 Ciudad de México |       1 |             120500 |          450000.50 |             1 |             74.38
 Guerrero         |       1 |              45000 |          120000.00 |             2 |             19.83
 Oaxaca           |       1 |              15000 |           35000.20 |             3 |              5.79
(3 rows)
```

---

## 2. Evolución temporal por año y trimestre con acumulado histórico

**Pregunta analítica:** ¿Cómo se acumulan la población afectada y el impacto económico a lo largo del tiempo (`dim_tiempo`: `anio`, `trimestre`)?

```sql
SELECT
    t.anio,
    t.trimestre,
    SUM(f.poblacion_afectada) AS pob_afectada_trimestre,
    SUM(SUM(f.poblacion_afectada)) OVER (ORDER BY t.anio, t.trimestre) AS pob_afectada_acumulada,
    ROUND(SUM(f.impacto_economico)::numeric, 2) AS impacto_trimestre,
    ROUND(SUM(SUM(f.impacto_economico)) OVER (ORDER BY t.anio, t.trimestre)::numeric, 2) AS impacto_acumulado
FROM fact_impacto_sismos_imputed f
JOIN dim_tiempo t ON f.id_tiempo = t.id_tiempo
GROUP BY t.anio, t.trimestre
ORDER BY t.anio, t.trimestre;
```

**Resultado devuelto por `dw_sismos`:**
```text
 anio | trimestre | pob_afectada_trimestre | pob_afectada_acumulada | impacto_trimestre | impacto_acumulado 
------+-----------+------------------------+------------------------+-------------------+-------------------
 2023 |         3 |                 120500 |                 120500 |         450000.50 |         450000.50
 2023 |         4 |                  45000 |                 165500 |         120000.00 |         570000.50
 2024 |         1 |                  15000 |                 180500 |          35000.20 |         605000.70
(3 rows)
```

---

## 3. Severidad sísmica por categoría de magnitud, estado y contexto económico

**Pregunta analítica:** ¿Cómo se comparan el valor agregado (`dim_economia`), el índice z-score y el riesgo proporcional promedio por categoría de magnitud (`dim_sismos`) y estado frente al promedio global?

```sql
SELECT
    CASE
        WHEN s.magnitud >= 7.0 THEN 'Mayor (>=7.0)'
        WHEN s.magnitud >= 6.0 THEN 'Fuerte (6.0-6.9)'
        ELSE 'Moderado (<6.0)'
    END AS categoria_magnitud,
    z.estado,
    ROUND(AVG(s.magnitud)::numeric, 2) AS magnitud_prom,
    ROUND(AVG(e.valor_agregado)::numeric, 2) AS valor_agregado_prom,
    ROUND(AVG(f.indice_zscore)::numeric, 2) AS zscore_grupo,
    ROUND((AVG(AVG(f.indice_zscore)) OVER ())::numeric, 2) AS zscore_promedio_global,
    DENSE_RANK() OVER (ORDER BY AVG(f.riesgo_proporcional) DESC) AS rango_riesgo
FROM fact_impacto_sismos_imputed f
JOIN dim_sismos s ON f.id_sismo = s.id_sismo
JOIN dim_zonas z ON f.id_zonas = z.id_zonas
JOIN dim_economia e ON f.id_economia = e.id_economia
GROUP BY categoria_magnitud, z.estado
ORDER BY rango_riesgo;
```

**Resultado devuelto por `dw_sismos`:**
```text
 categoria_magnitud |      estado      | magnitud_prom | valor_agregado_prom | zscore_grupo | zscore_promedio_global | rango_riesgo 
--------------------+------------------+---------------+---------------------+--------------+------------------------+--------------
 Mayor (>=7.0)      | Ciudad de México |          7.70 |          3300000.00 |         2.34 |                   1.00 |            1
 Fuerte (6.0-6.9)   | Guerrero         |          6.50 |           700000.00 |         1.12 |                   1.00 |            2
 Moderado (<6.0)    | Oaxaca           |          5.80 |           580000.00 |        -0.45 |                   1.00 |            3
(3 rows)
```

---

## Comparación con el artículo y tablero del sistema (`articulo-y-mejoras.md`)

1. **Coincidencia cualitativa:** Al igual que reporta el artículo *Cuando México tiembla: la historia contada por los datos* y el análisis en [articulo-y-mejoras.md](../articulo-y-mejoras.md), las entidades con mayor densidad poblacional y valor agregado económico (como **Ciudad de México**) concentran la mayor proporción del impacto económico y población afectada (**74.38%** del impacto total en el almacén de prueba) ante sismos de magnitud mayor ($\ge 7.0$), mientras que estados costeros con sismicidad frecuente (**Guerrero** y **Oaxaca**) presentan impactos proporcionales menores cuando la magnitud es moderada/fuerte pero menor valor agregado expuesto.
2. **Diferencias cuantitativas y sus causas:**
   - **Tamaño de muestra vs. catálogo histórico completo:** El almacén local poblado por `poblar_sismos.py` contiene **3 hechos representativos** (2023–2024) para pruebas reproducibles en contenedor, mientras que el artículo y el tablero completo consolidan series históricas del **SSN (UNAM)** y **USGS ComCat** desde 1900 / era instrumental (post-1980).
   - **Cortes de magnitud, profundidad y ventana espacial:** Como documenta `articulo-y-mejoras.md`, los conteos globales del tablero cambian exponencialmente según el umbral de magnitud ($M \ge 4.0$ vs. $M \ge 4.5$), el recorte geográfico ($14^\circ\text{N}$–$33^\circ\text{N}$, $86^\circ\text{W}$–$118^\circ\text{W}$) y la inclusión o exclusión de sismos profundos ($> 300\text{ km}$). En este almacén local todos los registros son someros ($15.0\text{ km}$ a $40.2\text{ km}$) y de magnitud $\ge 5.8$.
   - **Métricas imputadas (`fact_impacto_sismos_imputed`):** Los valores de `impacto_economico`, `riesgo_proporcional` e `indice_zscore` en la tabla de hechos son indicadores precalculados/imputados de la fase analítica del proyecto asignado, no cifras crudas del SSN.
