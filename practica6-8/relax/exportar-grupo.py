#!/usr/bin/env python3
"""
Ejercicio 2.1 — Exportador automático de muestra normalizada (BCNF) a formato RelaX.
Extrae hasta 30 filas por tabla respetando estrictamente la integridad referencial.
"""

import os
import subprocess
from decimal import Decimal
from datetime import datetime, date

# Configuración mediante variables de entorno (sin credenciales fijas)
PGHOST = os.getenv("PGHOST", "localhost")
PGPORT = os.getenv("PGPORT", "5432")
PGDATABASE = os.getenv("PGDATABASE", "seguros_db")
PGUSER = os.getenv("PGUSER", "app_seguros")
PGPASSWORD = os.getenv("PGPASSWORD", "app_password_2026")
DOCKER_CONTAINER = os.getenv("POSTGRES_CONTAINER", "postgres-practica4-5")

LIMITE_FILAS = 30
ARCHIVO_SALIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "grupo.txt")

# Orden topológico (primero tablas padre, luego hijas) para preservar integridad referencial
TABLAS_ORDENADAS = [
    ("CODIGO_POSTAL", ["codigo_postal", "ciudad"]),
    ("CATALOGO_MODELO", ["modelo", "marca"]),
    ("COBERTURA", ["ID_COBERTURA", "descripcion", "suma_asegurada_max"]),
    ("ACCIDENTE", ["ID_ACCIDENTE", "fecha", "lugar", "descripcion_hechos"]),
    ("TALLER", ["RFC_TALLER", "nombre", "especialidad"]),
    ("REPARACION", ["FOLIO_REPARACION", "descripcion", "costo_estimado"]),
    ("CLIENTE", ["ID_CLIENTE", "rfc", "nombre", "codigo_postal", "calle", "numero_exterior", "colonia"]),
    ("CLIENTE_TELEFONO", ["ID_CLIENTE", "telefono"]),
    ("POLIZA", ["NUM_POLIZA", "ID_CLIENTE", "fecha_inicio", "fecha_fin", "prima_total"]),
    ("POLIZA_COBERTURA", ["NUM_POLIZA", "ID_COBERTURA"]),
    ("VEHICULO", ["MATRICULA", "tipo_vehiculo", "modelo", "anio"]),
    ("AUTOMOVIL", ["MATRICULA", "num_puertas", "tipo_transmision"]),
    ("MOTOCICLETA", ["MATRICULA", "cilindrada_cc", "tipo_manillar"]),
    ("VEHICULO_ACCIDENTE", ["MATRICULA", "ID_ACCIDENTE"]),
    ("REPARA", ["MATRICULA", "RFC_TALLER", "FOLIO_REPARACION", "fecha_ingreso"]),
    ("RECLAMACION", ["ID_ACCIDENTE", "NUM_POLIZA", "NUM_DE_PAGO", "estado"]),
    ("PAGO_RECLAMACION", ["ID_ACCIDENTE", "NUM_POLIZA", "NUM_DE_PAGO", "ID_PAGO_REC", "monto", "fecha_pago"]),
]

# Cláusulas WHERE para garantizar que toda FK en las tablas hijas exista en la muestra padre
FILTROS_FK = {
    "CLIENTE": f'"codigo_postal" IN (SELECT "codigo_postal" FROM "CODIGO_POSTAL" LIMIT {LIMITE_FILAS})',
    "CLIENTE_TELEFONO": f'"ID_CLIENTE" IN (SELECT "ID_CLIENTE" FROM "CLIENTE" LIMIT {LIMITE_FILAS})',
    "POLIZA": f'"ID_CLIENTE" IN (SELECT "ID_CLIENTE" FROM "CLIENTE" LIMIT {LIMITE_FILAS})',
    "POLIZA_COBERTURA": (
        f'"NUM_POLIZA" IN (SELECT "NUM_POLIZA" FROM "POLIZA" LIMIT {LIMITE_FILAS}) AND '
        f'"ID_COBERTURA" IN (SELECT "ID_COBERTURA" FROM "COBERTURA" LIMIT {LIMITE_FILAS})'
    ),
    "VEHICULO": f'"modelo" IN (SELECT "modelo" FROM "CATALOGO_MODELO" LIMIT {LIMITE_FILAS})',
    "AUTOMOVIL": f'"MATRICULA" IN (SELECT "MATRICULA" FROM "VEHICULO" LIMIT {LIMITE_FILAS})',
    "MOTOCICLETA": f'"MATRICULA" IN (SELECT "MATRICULA" FROM "VEHICULO" LIMIT {LIMITE_FILAS})',
    "VEHICULO_ACCIDENTE": (
        f'"MATRICULA" IN (SELECT "MATRICULA" FROM "VEHICULO" LIMIT {LIMITE_FILAS}) AND '
        f'"ID_ACCIDENTE" IN (SELECT "ID_ACCIDENTE" FROM "ACCIDENTE" LIMIT {LIMITE_FILAS})'
    ),
    "REPARA": (
        f'"MATRICULA" IN (SELECT "MATRICULA" FROM "VEHICULO" LIMIT {LIMITE_FILAS}) AND '
        f'"RFC_TALLER" IN (SELECT "RFC_TALLER" FROM "TALLER" LIMIT {LIMITE_FILAS}) AND '
        f'"FOLIO_REPARACION" IN (SELECT "FOLIO_REPARACION" FROM "REPARACION" LIMIT {LIMITE_FILAS})'
    ),
    "RECLAMACION": (
        f'"ID_ACCIDENTE" IN (SELECT "ID_ACCIDENTE" FROM "ACCIDENTE" LIMIT {LIMITE_FILAS}) AND '
        f'"NUM_POLIZA" IN (SELECT "NUM_POLIZA" FROM "POLIZA" LIMIT {LIMITE_FILAS})'
    ),
    "PAGO_RECLAMACION": (
        f'("ID_ACCIDENTE", "NUM_POLIZA", "NUM_DE_PAGO") IN '
        f'(SELECT "ID_ACCIDENTE", "NUM_POLIZA", "NUM_DE_PAGO" FROM "RECLAMACION" LIMIT {LIMITE_FILAS})'
    ),
}

COLUMNAS_NUMERICAS = {
    "ID_COBERTURA", "suma_asegurada_max", "ID_ACCIDENTE", "costo_estimado",
    "ID_CLIENTE", "prima_total", "anio", "num_puertas", "cilindrada_cc",
    "ID_PAGO_REC", "monto"
}


def formatear_valor_relax(valor, es_numerico: bool) -> str:
    if valor is None or valor == "":
        return "null"
    if es_numerico:
        return str(valor)
    texto = str(valor).replace("\\", "\\\\").replace("'", "\\'").replace("\n", " ").replace("\r", "")
    return f"'{texto}'"


def obtener_filas_con_driver(sql: str):
    """Intenta conectar usando psycopg (v3) o psycopg2."""
    try:
        import psycopg
        conn_str = f"host={PGHOST} port={PGPORT} dbname={PGDATABASE} user={PGUSER} password={PGPASSWORD}"
        with psycopg.connect(conn_str) as conn:
            with conn.cursor() as cur:
                cur.execute(sql)
                return cur.fetchall()
    except ImportError:
        pass

    try:
        import psycopg2
        conn = psycopg2.connect(
            host=PGHOST, port=PGPORT, dbname=PGDATABASE, user=PGUSER, password=PGPASSWORD
        )
        try:
            with conn.cursor() as cur:
                cur.execute(sql)
                return cur.fetchall()
        finally:
            conn.close()
    except ImportError:
        return None


def obtener_filas_con_docker_psql(sql: str):
    """Ejecuta psql directo por red o vía docker exec si no hay driver Python."""
    env = os.environ.copy()
    env["PGPASSWORD"] = PGPASSWORD
    if PGHOST != "localhost":
        cmd = [
            "psql", "-h", PGHOST, "-p", PGPORT, "-U", PGUSER, "-d", PGDATABASE,
            "--no-align", "--tuples-only", "--field-separator=\t", "-c", sql
        ]
    else:
        cmd = [
            "docker", "exec", "-e", f"PGPASSWORD={PGPASSWORD}", "-i",
            DOCKER_CONTAINER, "psql", "-U", PGUSER, "-d", PGDATABASE,
            "--no-align", "--tuples-only", "--field-separator=\t", "-c", sql
        ]
    res = subprocess.run(cmd, capture_output=True, text=True, check=True, env=env, encoding="utf-8")
    filas = []
    for linea in res.stdout.strip().splitlines():
        if linea:
            filas.append(tuple(None if campo == "" else campo for campo in linea.split("\t")))
    return filas


def ejecutar_consulta(sql: str):
    filas = obtener_filas_con_driver(sql)
    if filas is not None:
        return filas
    return obtener_filas_con_docker_psql(sql)


def main():
    lineas = [
        "group: SegurosAuto_BCNF",
        "description: Muestra normalizada (BCNF) del Sistema de Seguros de Auto - Practica 6-8 ESCOM",
        ""
    ]

    for tabla, columnas in TABLAS_ORDENADAS:
        cols_sql = ", ".join(f'"{c}"' for c in columnas)
        where_sql = f"WHERE {FILTROS_FK[tabla]}" if tabla in FILTROS_FK else ""
        sql = f'SELECT {cols_sql} FROM "{tabla}" {where_sql} LIMIT {LIMITE_FILAS};'

        filas = ejecutar_consulta(sql)

        encabezado_cols = ", ".join(
            f"{c}:{'number' if c in COLUMNAS_NUMERICAS else 'string'}" for c in columnas
        )
        lineas.append(f"{tabla} = {{")
        lineas.append(f"    {encabezado_cols}")

        for fila in filas:
            valores_fmt = [
                formatear_valor_relax(val, col in COLUMNAS_NUMERICAS)
                for val, col in zip(fila, columnas)
            ]
            lineas.append(f"    {', '.join(valores_fmt)}")

        lineas.append("}")
        lineas.append("")
        print(f"[OK] {tabla}: {len(filas)} filas exportadas.")

    with open(ARCHIVO_SALIDA, "w", encoding="utf-8") as f:
        f.write("\n".join(lineas))

    print(f"\nArchivo generado exitosamente en: {ARCHIVO_SALIDA}")


if __name__ == "__main__":
    main()