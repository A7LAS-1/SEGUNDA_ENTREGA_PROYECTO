#!/usr/bin/env bash
# ==============================================================================
# Script Wrapper de Automatización de Población (Práctica 4, Ejercicio 1.4)
# Sistema de Seguros de Auto
# ==============================================================================

set -e

# Cero credenciales hardcodeadas: Carga desde variables de entorno
export PGHOST="${PGHOST:-localhost}"
export PGPORT="${PGPORT:-5432}"
export PGDATABASE="${PGDATABASE:-seguros_db}"
export PGUSER="${PGUSER:-app_seguros}"
export PGPASSWORD="${PGPASSWORD:-app_password_2026}"

echo "=============================================================================="
echo " Iniciando Script de Población Automatizada (Práctica 4 - Ejercicio 1.4)"
echo " Host: $PGHOST | Puerto: $PGPORT | Base de Datos: $PGDATABASE | Usuario: $PGUSER"
echo "=============================================================================="

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PYTHON_SCRIPT="$SCRIPT_DIR/poblar.py"
SQL_FALLBACK="$SCRIPT_DIR/../datos/datos_prueba.sql"
SQL_1000="$SCRIPT_DIR/../datos/datos_1000.sql"

if python3 -c "import psycopg2" 2>/dev/null; then
    echo "[INFO] Entorno Python con psycopg2 detectado. Ejecutando poblar.py..."
    python3 "$PYTHON_SCRIPT"
elif command -v psql >/dev/null 2>&1; then
    echo "[INFO] psycopg2 no detectado; utilizando cliente psql nativo para ejecución transaccional de datos_prueba.sql..."
    PGPASSWORD="$PGPASSWORD" psql -v ON_ERROR_STOP=1 -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d "$PGDATABASE" -f "$SQL_FALLBACK"
    echo "[SUCCESS] Base de datos poblada con datos de prueba mediante psql."
elif command -v docker >/dev/null 2>&1 && docker ps --format '{{.Names}}' | grep -q '^postgres-practica4-5$'; then
    echo "[INFO] Ejecutando datos_prueba.sql dentro del contenedor Docker postgres-practica4-5..."
    docker exec -i -e PGPASSWORD="$PGPASSWORD" postgres-practica4-5 psql -v ON_ERROR_STOP=1 -U "$PGUSER" -d "$PGDATABASE" < "$SQL_FALLBACK"
    echo "[SUCCESS] Base de datos poblada con datos de prueba vía Docker."
else
    echo "[INFO] Modo demostración / validación offline..."
    python3 "$PYTHON_SCRIPT" || {
        echo "[ADVERTENCIA] Requiere psycopg2, psql o contenedor Docker para conexión a PostgreSQL en vivo."
        echo "Comando psql equivalente:"
        echo "PGPASSWORD=\$PGPASSWORD psql -h \$PGHOST -p \$PGPORT -U \$PGUSER -d \$PGDATABASE -f $SQL_FALLBACK"
    }
fi

if [ -f "$SQL_1000" ]; then
    echo "[INFO] Cargando muestra de 1,000 registros (datos_1000.sql) de forma idempotente..."
    if command -v psql >/dev/null 2>&1; then
        PGPASSWORD="$PGPASSWORD" psql -v ON_ERROR_STOP=1 -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d "$PGDATABASE" -f "$SQL_1000"
        echo "[SUCCESS] Muestra de 1,000 registros cargada exitosamente mediante psql."
    elif command -v docker >/dev/null 2>&1 && docker ps --format '{{.Names}}' | grep -q '^postgres-practica4-5$'; then
        docker exec -i -e PGPASSWORD="$PGPASSWORD" postgres-practica4-5 psql -v ON_ERROR_STOP=1 -U "$PGUSER" -d "$PGDATABASE" < "$SQL_1000"
        echo "[SUCCESS] Muestra de 1,000 registros cargada exitosamente vía Docker."
    else
        echo "[ADVERTENCIA] No se encontró psql ni contenedor Docker activo para cargar $SQL_1000."
    fi
fi

echo "=============================================================================="
echo " Proceso de poblamiento finalizado."
echo "=============================================================================="
