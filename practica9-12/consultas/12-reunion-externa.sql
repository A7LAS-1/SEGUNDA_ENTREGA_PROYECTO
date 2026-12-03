-- Consulta 12: ¿Cuántas reparaciones atiende cada taller, incluyendo los talleres sin reparaciones (reunión externa LEFT JOIN)?
SELECT t."RFC_TALLER", t.nombre, COUNT(r."MATRICULA") AS total_reparaciones
FROM "TALLER" t
LEFT JOIN "REPARA" r ON t."RFC_TALLER" = r."RFC_TALLER"
GROUP BY t."RFC_TALLER", t.nombre
ORDER BY total_reparaciones DESC, t."RFC_TALLER";
