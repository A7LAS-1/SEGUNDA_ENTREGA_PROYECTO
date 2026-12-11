# Descripción de la Arquitectura

Este documento describe de forma resumida los componentes y flujos mostrados en el diagrama de arquitectura [`a7las-1-segunda_entrega_proyecto-diagram.png`](a7las-1-segunda_entrega_proyecto-diagram.png).

## 1. Aplicación Web de Seguros (`SEGUROS WEB APP`)
Es el núcleo operativo del proyecto propio:
- **Frontend (`index.html`):** Interfaz web construida con Alpine.js que permite al **Usuario Equipo** interactuar con el sistema y realizar peticiones a la API.
- **Backend (`BACKEND/main.py`):** API REST desarrollada en FastAPI que recibe las solicitudes del frontend y ejecuta consultas y escrituras sobre la base de datos.
- **Base de datos (`PostgreSQL seguros_db`):** Instancia de PostgreSQL 16 inicializada con `SQL/esquema.sql` donde se almacenan los datos transaccionales del sistema de seguros.

## 2. Esquema y Consultas (`ESQUEMA Y CONSULTAS`)
Agrupa los scripts SQL y herramientas que definen, validan y extienden la base de datos `seguros_db`:
- **Esquema Base DDL (`esquema.sql`):** Define las tablas base.
- **Dominios y Permisos (`001-dominios.sql`):** Aplica dominios personalizados, restricciones y permisos.
- **Integridad Referencial (`002-referencias.sql`):** Configura y valida claves foráneas y acciones referenciales.
- **Normalización BCNF (`004-normalizacion.sql`) y Exportador RelaX (`exportar-grupo.py`):** Normaliza el esquema a BCNF y lee muestras normalizadas para análisis en álgebra relacional.
- **Vistas, Triggers y Procedimientos (`007-disparadores.sql`):** Extiende el comportamiento de la base de datos con lógica almacenada.
- **Consultas SQL Avanzadas (`25-analitica-with.sql`):** Ejecuta consultas analíticas sobre `seguros_db`.

## 3. Carga de Datos ETL (`CARGA DATOS ETL`)
Gestiona la preparación e inserción de datos en `seguros_db`:
- **Generar Limpio y SQL (`generate_clean_and_sql.py`):** Lee la muestra `fars_crss_sample_1000.csv` y genera el script `datos_prueba.sql` (muestra de 10 casos).
- **Poblar Seguros ETL (`poblar.py`):** Utiliza `datos_prueba.sql` para insertar registros de prueba de forma controlada en PostgreSQL.
- **Poblar Seguros 1000 (`poblar_seguros_1000.py`):** Lee `fars_crss_sample_1000.csv` e inserta las 1,000 filas procesadas en `seguros_db`.

## 4. Proyecto Sismos DW (`PROYECTO SISMOS DW`)
Representa el flujo independiente del proyecto asignado (almacén dimensional OLAP):
- **Poblar DWSismos Estrella (`poblar_sismos.py`):** Carga el esquema en estrella hacia el **Almacén DWSismos OLAP**.
- **Análisis Esquema Sismos (`analisis_sismos.md`):** Documenta el análisis estructural y de integridad del almacén dimensional.
