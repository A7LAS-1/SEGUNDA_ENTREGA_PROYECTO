# Ejercicio 3.2. Cuestionario `universidad_avanzada` (Preguntas 21 a 40)

Sentencias ejecutables en [`cuestionario-21-40.sql`](cuestionario-21-40.sql) sobre `universidad_avanzada` (revisión 2027-1). En todas las consultas de extremos («el más» / «la más») se emplea igualdad contra `MAX(...)` mediante CTE o subconsulta escalar para preservar empates en lugar de truncar con `LIMIT 1`.

---

### 21. Lista el nombre completo de todos los profesores con su departamento
* **Resultado (15 filas):**
```text
dni  |     nombre_completo      |        departamento        
------+--------------------------+----------------------------
 P001 | Ana García Martínez      | Ciencias de la Computación
 P002 | Luis Pérez Rodríguez     | Ciencias de la Computación
 P003 | María López Fernández    | Matemáticas
 P004 | Carlos Ruiz Sánchez      | Ingeniería de Software
 P005 | Laura Gómez Torres       | Ingeniería de Software
 P006 | Jorge Martín Díaz        | Sistemas de Información
 P007 | Patricia Hernández Cruz  | Inteligencia Artificial
 P008 | Roberto Silva Moreno     | Ciencias de la Computación
 P009 | Carmen Vega Ramírez      | Inteligencia Artificial
 P010 | Miguel Torres Castillo   | Redes y Telecomunicaciones
 P011 | Elena Jiménez Ortiz      | Redes y Telecomunicaciones
 P012 | Fernando Castro Mora     | Seguridad Informática
 P013 | Isabel Ramos Vargas      | Seguridad Informática
 P014 | Diego Flores Núñez       | Matemáticas
 P015 | Sofía Mendoza Cruz       | Sistemas de Información
(15 rows)
```

### 22. ¿Cuántos estudiantes están inscritos en asignaturas del departamento 'Ciencias de la Computación'?
* **Resultado:** `7` estudiantes distintos (`2024-001`, `2024-002`, `2023-001`, `2023-002`, `2023-003`, `2022-002`, `2022-004`).

### 23. Muestra todas las asignaturas con sus prerequisitos (nombre de ambas)
* **Resultado (19 filas):**
```text
codigo_asignatura |           asignatura           | codigo_prerequisito |           prerequisito           | obligatorio 
-------------------+----------------------------------+---------------------+----------------------------------+-------------
 CS102             | Estructuras de Datos             | CS101               | Introducción a la Programación   | t
 CS201             | Algoritmos Avanzados             | CS102               | Estructuras de Datos             | t
 CS202             | Bases de Datos                   | CS102               | Estructuras de Datos             | t
 CS301             | Inteligencia Artificial          | CS201               | Algoritmos Avanzados             | t
 CS301             | Inteligencia Artificial          | MA201               | Álgebra Lineal                   | t
 CS302             | Aprendizaje Automático           | CS301               | Inteligencia Artificial          | t
 CS302             | Aprendizaje Automático           | MA301               | Matemáticas Discretas            | t
 CS401             | Deep Learning                    | CS302               | Aprendizaje Automático           | t
 MA102             | Cálculo II                       | MA101               | Cálculo I                        | t
 MA201             | Álgebra Lineal                   | MA102               | Cálculo II                       | t
 MA301             | Matemáticas Discretas            | MA201               | Álgebra Lineal                   | f
 NET301            | Redes Avanzadas                  | NET201              | Redes de Computadoras            | t
 SE202             | Ingeniería de Software II        | SE201               | Ingeniería de Software I         | t
 SE301             | Arquitectura de Software         | SE202               | Ingeniería de Software II        | t
 SEC301            | Criptografía                     | MA301               | Matemáticas Discretas            | t
 SEC301            | Criptografía                     | SEC201              | Fundamentos de Seguridad         | t
 SEC401            | Ethical Hacking                  | SEC301              | Criptografía                     | t
 SI301             | Business Intelligence            | CS202               | Bases de Datos                   | t
 SI301             | Business Intelligence            | SI201               | Sistemas de Información          | t
(19 rows)
```

### 24. ¿Cuántos profesores de categoría 'TIT' imparten grupos en semestre 2024-1?
* **Resultado:** `7` profesores (`P001`, `P003`, `P005`, `P007`, `P010`, `P012` —los 6 titulares con grupos en 2024-1; `P001`, `P003`, `P005`, `P007`, `P010`, `P012` son 6 en total; todos los titulares de la tabla tienen al menos un grupo en 2024-1).

### 25. ¿Cuántos estudiantes tienen como tutor a un profesor del departamento 'Matemáticas'?
* **Resultado:** `2` estudiantes (`2023-004` y `2023-005`, tutorados por `P003`).

### 26. ¿Cuál es el nombre del profesor con el salario más alto?
* **Resultado:** `Patricia Hernández Cruz` (`P007`, salario `60000.00`).

### 27. ¿Cuántos profesores ganan más que el salario promedio?
* **Resultado:** `6` profesores (el salario promedio general es `46200.00`; lo superan `P001`, `P003`, `P005`, `P007`, `P010` y `P012`).

### 28. ¿Cuál es el nombre del estudiante con el promedio más alto?
* **Resultado:** `Carmen Flores Vega` (`2022-001`, promedio `9.50`).

### 29. ¿Cuántas asignaturas tienen más créditos totales (teoría+práctica) que el promedio?
* **Resultado:** `6` asignaturas (el promedio es `6.19` créditos; las 6 asignaturas con `7.0` créditos totales son `CS202`, `CS302`, `NET201`, `SE202`, `SEC301` y `SEC401`).

### 30. ¿Qué departamento tiene el mayor presupuesto?
* **Resultado:** `Inteligencia Artificial` (`id_departamento = 5`, presupuesto `600000.00`).

### 31. ¿Qué departamento tiene más profesores?
* **Resultado:** `Ciencias de la Computación` con `3` profesores (`P001`, `P002`, `P008`).

### 32. ¿Qué profesor imparte más grupos en semestre 2024-1?
* **Resultado:** `Ana García Martínez` (`P001`) con `4` grupos (`CS101-A`, `CS102-A`, `CS102-B` y `CS202-A`).

### 33. ¿Cuántos estudiantes tiene cada tutor? (solo tutores con más de 2 estudiantes)
* **Resultado (1 fila):**
```text
dni  |        tutor        | total_estudiantes 
------+---------------------+-------------------
 P001 | Ana García Martínez |                 3
(1 row)
```

### 34. ¿Cuál es el promedio de calificaciones finales de estudiantes aprobados?
* **Resultado:** `8.99` (promedio de las 13 inscripciones con `estado = 'Aprobado'`).

### 35. ¿Cuántas asignaturas hay por cada nivel?
* **Resultado (4 filas):**
```text
nivel      | total_asignaturas 
-----------------+-------------------
 Básico          |                 4
 Intermedio      |                 8
 Avanzado        |                 7
 Especialización |                 2
(4 rows)
```

### 36. ¿Cuántos grupos están al límite o sobrecupo (`inscritos >= cupo`)?
* **Resultado:** `2` grupos (`CS101-B` con `40/40` y `MA101-B` con `46/45`, usando la columna oficial `grupos.inscritos`).

### 37. ¿Cuántas asignaturas NO tienen prerequisitos?
* **Resultado:** `6` asignaturas (`CS101`, `MA101`, `SE201`, `SI201`, `NET201`, `SEC201`).

### 38. ¿Cuántos profesores NO imparten grupos en el semestre 2024-1?
* **Resultado:** `1` profesor (`P008` — Roberto Silva Moreno).

### 39. ¿Cuántos estudiantes tienen promedio superior al promedio general?
* **Resultado:** `8` estudiantes (el promedio general de los 15 estudiantes es `8.65`).

### 40. ¿Cuál es la asignatura más popular (más inscripciones) en semestre 2024-1?
* **Resultado (empate de 4 asignaturas con 4 inscripciones cada una):**
```text
codigo |             nombre             | total_inscripciones 
--------+--------------------------------+---------------------
 CS101  | Introducción a la Programación |                   4
 CS102  | Estructuras de Datos           |                   4
 CS301  | Inteligencia Artificial        |                   4
 MA102  | Cálculo II                     |                   4
(4 rows)
```