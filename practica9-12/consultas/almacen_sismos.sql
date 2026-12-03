-- ============================================================================
-- Ejercicio 3.4: Consultas analíticas sobre el almacén asignado (DWSismos)
-- Base de datos: dw_sismos (esquema estrella fact_impacto_sismos_imputed)
-- ============================================================================

-- 1. Impacto económico y población afectada por entidad federativa (RANK y % del total)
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

-- 2. Evolución temporal por año y trimestre con acumulado histórico (SUM OVER)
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

-- 3. Severidad sísmica por categoría de magnitud, estado y economía (AVG OVER y DENSE_RANK)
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
