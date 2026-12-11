#!/usr/bin/env sh
set -eu

PGHOST="${PGHOST:-db}"
PGPORT="${PGPORT:-5432}"
PGUSER="${PGUSER:-postgres}"
PGPASSWORD="${PGPASSWORD:-postgres123}"
PGDATABASE="${PGDATABASE:-seguros_db}"
export PGPASSWORD
export PGHOST
export PGPORT
export PGUSER

WORKSPACE="${WORKSPACE:-/workspace}"

echo "=== Esperando a PostgreSQL en ${PGHOST}:${PGPORT} ==="
until pg_isready -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" >/dev/null 2>&1; do
  sleep 1
done

echo "=== 1. Recreando base de datos '${PGDATABASE}' desde cero ==="
psql -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d postgres -v ON_ERROR_STOP=1 -c "DROP DATABASE IF EXISTS ${PGDATABASE} WITH (FORCE);"
psql -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d postgres -v ON_ERROR_STOP=1 -c "CREATE DATABASE ${PGDATABASE};"

echo "=== 2. Ejecutando migraciones en orden ==="
for f in \
  "${WORKSPACE}/SQL/esquema.sql" \
  "${WORKSPACE}/practica4/migraciones/001-dominios.sql" \
  "${WORKSPACE}/practica5/sql/002-referencias.sql" \
  "${WORKSPACE}/practica4/migraciones/003-permisos.sql" \
  "${WORKSPACE}/practica4/datos/datos_prueba.sql" \
  "${WORKSPACE}/practica6-8/migraciones/004-normalizacion.sql" \
  "${WORKSPACE}/practica6-8/migraciones/005-datos-relaciones.sql" \
  "${WORKSPACE}/practica9-12/sql/006-vistas-indices.sql" \
  "${WORKSPACE}/practica9-12/sql/007-disparadores.sql" \
  "${WORKSPACE}/practica9-12/sql/008-procedimientos-permisos.sql"
do
  echo "--> Aplicando $(basename "$f")"
  psql -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d "$PGDATABASE" -v ON_ERROR_STOP=1 -q -f "$f"
done

echo "=== 3. Ejecutando consultas de la Parte 3 en orden ==="
for q in "${WORKSPACE}"/practica9-12/consultas/[0-9][0-9]-*.sql; do
  echo ""
  echo "----------------------------------------------------------------------"
  grep -E '^--' "$q" || echo "-- $(basename "$q")"
  echo "----------------------------------------------------------------------"
  psql -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d "$PGDATABASE" -v ON_ERROR_STOP=1 -f "$q"
done

echo ""
echo "=== 4. Ejecutando pruebas automatizadas de la Parte 4 (4.2, 4.3, 4.4) ==="
psql -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d "$PGDATABASE" -v ON_ERROR_STOP=1 -f "${WORKSPACE}/practica9-12/sql/009-pruebas-parte4.sql"

echo ""
echo "=== EJECUCIÓN COMPLETA EXITOSA ==="


if [ -f "$WORKSPACE/practica5/DDL_PostgreSQL.sql" ] && [ -f "$WORKSPACE/practica5/DML_ANSISQL.sql" ]; then
  echo ""
  echo "=== 5. Ejecutando cuestionario 21-40 y triggers de universidad_avanzada (Ejercicios 3.2 y 4.1) ==="
  psql -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d postgres -v ON_ERROR_STOP=1 -f "$WORKSPACE/practica5/DDL_PostgreSQL.sql"
  psql -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d universidad_avanzada -v ON_ERROR_STOP=1 -f "$WORKSPACE/practica5/DML_ANSISQL.sql"
  psql -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d universidad_avanzada -v ON_ERROR_STOP=1 -f "$WORKSPACE/practica9-12/cuestionario-21-40.sql"
  psql -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d universidad_avanzada -v ON_ERROR_STOP=1 -f "$WORKSPACE/practica9-12/sql/010-universidad-trigger.sql"
else
  echo ""
  echo "=== AVISO: Omitiendo universidad_avanzada (faltan practica5/DDL_PostgreSQL.sql o practica5/DML_ANSISQL.sql) ==="
fi
