-- Consulta 13: ¿Qué pares de vehículos distintos fueron fabricados en el mismo año (reunión de una tabla consigo misma)?
SELECT v1."MATRICULA" AS vehiculo_1, v2."MATRICULA" AS vehiculo_2, v1.anio
FROM "VEHICULO" v1
INNER JOIN "VEHICULO" v2
    ON v1.anio = v2.anio
   AND v1."MATRICULA" < v2."MATRICULA"
ORDER BY v1.anio, v1."MATRICULA";
