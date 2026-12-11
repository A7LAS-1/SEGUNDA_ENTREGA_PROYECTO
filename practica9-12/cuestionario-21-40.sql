-- =============================================================================
-- cuestionario-21-40.sql
-- Ejercicio 3.2: Preguntas 21 a 40 sobre universidad_avanzada (semestre 2027-1)
-- =============================================================================

-- 21. Lista el nombre completo de todos los profesores con su departamento
SELECT p.dni,
       p.nombre || ' ' || p.apellido AS nombre_completo,
       d.nombre AS departamento
FROM profesores p
LEFT JOIN departamentos d ON p.id_departamento = d.id_departamento
ORDER BY p.dni;

-- 22. ¿Cuántos estudiantes están inscritos en asignaturas del departamento 'Ciencias de la Computación'?
SELECT COUNT(DISTINCT i.matricula_estudiante) AS total_estudiantes_cs
FROM inscripciones i
JOIN grupos g ON i.id_grupo = g.id_grupo
JOIN asignaturas a ON g.codigo_asignatura = a.codigo
JOIN departamentos d ON a.id_departamento = d.id_departamento
WHERE d.nombre = 'Ciencias de la Computación';

-- 23. Muestra todas las asignaturas con sus prerequisitos (nombre de ambas)
SELECT a.codigo AS codigo_asignatura,
       a.nombre AS asignatura,
       p.codigo AS codigo_prerequisito,
       p.nombre AS prerequisito,
       pr.obligatorio
FROM prerequisitos pr
JOIN asignaturas a ON pr.asignatura = a.codigo
JOIN asignaturas p ON pr.prerequisito = p.codigo
ORDER BY a.codigo, p.codigo;

-- 24. ¿Cuántos profesores de categoría 'TIT' imparten grupos en semestre 2024-1?
SELECT COUNT(DISTINCT p.dni) AS profesores_tit_2024_1
FROM profesores p
JOIN grupos g ON p.dni = g.dni_profesor
WHERE p.categoria = 'TIT'
  AND g.semestre = '2024-1';

-- 25. ¿Cuántos estudiantes tienen como tutor a un profesor del departamento 'Matemáticas'?
SELECT COUNT(*) AS estudiantes_tutor_matematicas
FROM estudiantes e
JOIN profesores p ON e.tutor_dni = p.dni
JOIN departamentos d ON p.id_departamento = d.id_departamento
WHERE d.nombre = 'Matemáticas';

-- 26. ¿Cuál es el nombre del profesor con el salario más alto? (tolerante a empates)
SELECT dni,
       nombre || ' ' || apellido AS nombre_completo,
       salario
FROM profesores
WHERE salario = (SELECT MAX(salario) FROM profesores)
ORDER BY dni;

-- 27. ¿Cuántos profesores ganan más que el salario promedio?
SELECT COUNT(*) AS profesores_sobre_promedio
FROM profesores
WHERE salario > (SELECT AVG(salario) FROM profesores);

-- 28. ¿Cuál es el nombre del estudiante con el promedio más alto? (tolerante a empates)
SELECT matricula,
       nombre || ' ' || apellido AS nombre_completo,
       promedio
FROM estudiantes
WHERE promedio = (SELECT MAX(promedio) FROM estudiantes)
ORDER BY matricula;

-- 29. ¿Cuántas asignaturas tienen más créditos totales (teoría+práctica) que el promedio?
SELECT COUNT(*) AS asignaturas_sobre_promedio_creditos
FROM asignaturas
WHERE (creditos_teoria + creditos_practica) > (
    SELECT AVG(creditos_teoria + creditos_practica)
    FROM asignaturas
);

-- 30. ¿Qué departamento tiene el mayor presupuesto? (tolerante a empates)
SELECT id_departamento, nombre, presupuesto
FROM departamentos
WHERE presupuesto = (SELECT MAX(presupuesto) FROM departamentos)
ORDER BY id_departamento;

-- 31. ¿Qué departamento tiene más profesores? (tolerante a empates)
WITH conteo_depto AS (
    SELECT d.id_departamento,
           d.nombre,
           COUNT(p.dni) AS cantidad_profesores
    FROM departamentos d
    LEFT JOIN profesores p ON d.id_departamento = p.id_departamento
    GROUP BY d.id_departamento, d.nombre
)
SELECT nombre, cantidad_profesores
FROM conteo_depto
WHERE cantidad_profesores = (SELECT MAX(cantidad_profesores) FROM conteo_depto)
ORDER BY nombre;

-- 32. ¿Qué profesor imparte más grupos en semestre 2024-1? (tolerante a empates)
WITH grupos_prof AS (
    SELECT p.dni,
           p.nombre || ' ' || p.apellido AS nombre_completo,
           COUNT(g.id_grupo) AS total_grupos
    FROM profesores p
    JOIN grupos g ON p.dni = g.dni_profesor
    WHERE g.semestre = '2024-1'
    GROUP BY p.dni, p.nombre, p.apellido
)
SELECT nombre_completo, total_grupos
FROM grupos_prof
WHERE total_grupos = (SELECT MAX(total_grupos) FROM grupos_prof)
ORDER BY nombre_completo;

-- 33. ¿Cuántos estudiantes tiene cada tutor? (solo tutores con más de 2 estudiantes)
SELECT p.dni,
       p.nombre || ' ' || p.apellido AS tutor,
       COUNT(e.matricula) AS total_estudiantes
FROM profesores p
JOIN estudiantes e ON p.dni = e.tutor_dni
GROUP BY p.dni, p.nombre, p.apellido
HAVING COUNT(e.matricula) > 2
ORDER BY total_estudiantes DESC, p.dni;

-- 34. ¿Cuál es el promedio de calificaciones finales de estudiantes aprobados?
SELECT ROUND(AVG(calificacion_final), 2) AS promedio_final_aprobados
FROM inscripciones
WHERE estado = 'Aprobado';

-- 35. ¿Cuántas asignaturas hay por cada nivel? (Básico, Intermedio, Avanzado, Especialización)
SELECT nivel, COUNT(*) AS total_asignaturas
FROM asignaturas
GROUP BY nivel
ORDER BY CASE nivel
    WHEN 'Básico' THEN 1
    WHEN 'Intermedio' THEN 2
    WHEN 'Avanzado' THEN 3
    WHEN 'Especialización' THEN 4
END;

-- 36. ¿Cuántos grupos están al límite o sobrecupo (inscritos >= cupo)?
SELECT COUNT(*) AS grupos_limite_o_sobrecupo
FROM grupos
WHERE inscritos >= cupo;

-- 37. ¿Cuántas asignaturas NO tienen prerequisitos?
SELECT COUNT(*) AS asignaturas_sin_prerequisitos
FROM asignaturas a
WHERE NOT EXISTS (
    SELECT 1
    FROM prerequisitos pr
    WHERE pr.asignatura = a.codigo
);

-- 38. ¿Cuántos profesores NO imparten grupos en el semestre 2024-1?
SELECT COUNT(*) AS profesores_sin_grupos_2024_1
FROM profesores p
WHERE NOT EXISTS (
    SELECT 1
    FROM grupos g
    WHERE g.dni_profesor = p.dni
      AND g.semestre = '2024-1'
);

-- 39. ¿Cuántos estudiantes tienen promedio superior al promedio general?
SELECT COUNT(*) AS estudiantes_sobre_promedio_general
FROM estudiantes
WHERE promedio > (SELECT AVG(promedio) FROM estudiantes);

-- 40. ¿Cuál es la asignatura más popular (más inscripciones) en semestre 2024-1? (tolerante a empates)
WITH popularidad AS (
    SELECT a.codigo,
           a.nombre,
           COUNT(i.id_inscripcion) AS total_inscripciones
    FROM asignaturas a
    JOIN grupos g ON a.codigo = g.codigo_asignatura
    JOIN inscripciones i ON g.id_grupo = i.id_grupo
    WHERE g.semestre = '2024-1'
    GROUP BY a.codigo, a.nombre
)
SELECT codigo, nombre, total_inscripciones
FROM popularidad
WHERE total_inscripciones = (SELECT MAX(total_inscripciones) FROM popularidad)
ORDER BY codigo;