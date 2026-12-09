

import argparse
import csv
import os
import re
import sys

try:
    import psycopg2
    from psycopg2.extras import execute_values
except ImportError:
    psycopg2 = None
    execute_values = None

CANTIDAD = 1000
ENTRADA_POR_DEFECTO = "practica4/datos/fars_crss_sample_1000.csv"
SALIDA_SQL_POR_DEFECTO = "practica4/datos/datos_1000.sql"

RFC_RE = re.compile(r"^[A-Z&Ñ]{3,4}[0-9]{6}[A-Z0-9]{3}$")
CP_RE = re.compile(r"^[0-9]{5}$")
MATRICULA_RE = re.compile(r"^[A-Z0-9\-]{5,10}$")


def limpiar(valor, por_defecto="UNKNOWN"):
    if valor is None:
        return por_defecto
    valor = str(valor).strip()
    if valor == "" or valor.upper() == "NA":
        return por_defecto
    return valor


def entero(valor, por_defecto=0):
    try:
        return int(float(str(valor).strip()))
    except (ValueError, TypeError):
        return por_defecto


def codigo_postal(valor):
    valor = limpiar(valor, "")
    digitos = "".join(c for c in valor if c.isdigit())
    if len(digitos) == 0:
        return "01000"
    if len(digitos) < 5:
        return digitos.rjust(5, "0")
    return digitos[:5]


def escapar(texto):
    return str(texto).replace("'", "''")


def leer_filas(ruta, cantidad):
    filas = []
    with open(ruta, newline="", encoding="utf-8") as f:
        lector = csv.DictReader(f)
        for fila in lector:
            filas.append(fila)
            if len(filas) >= cantidad:
                break
    return filas


def generar(filas_csv):
    """Una fila CSV -> un cliente, una poliza, un accidente, un vehiculo,
    una reclamacion y un pago. Devuelve dict tabla -> lista de tuplas."""
    clientes = []
    telefonos = []
    polizas = []
    accidentes = []
    vehiculos = []
    automoviles = []
    motocicletas = []
    vehiculo_accidente = []
    reclamaciones = []
    pagos = []
    for i, fila in enumerate(filas_csv, start=1):
        id_cliente = 2000 + i
        id_accidente = 1000 + i
        num_poliza = f"POL-2020-F{1000 + i:04d}"
        num_pago = f"PAGO-{1000 + i:04d}"
        matricula = f"FAR{i:04d}"
        # RFC valido: 3 letras + 6 digitos + 3 digitos (12 caracteres).
        rfc = f"FAR200101{i % 1000:03d}"
        cp = codigo_postal(fila.get("DR_ZIP"))
        ciudad = limpiar(fila.get("COUNTYNAME"), "Unknown")
        estado = limpiar(fila.get("STATENAME"), "Unknown")
        anio_csv = entero(fila.get("YEAR"), 2020)
        hora = entero(fila.get("HOUR"), 12)
        if hora < 0 or hora > 23:
            hora = 12
        fecha = f"{anio_csv}-02-12 {hora:02d}:00:00"
        lugar = f"{ciudad}, {estado}"
        st_case = limpiar(fila.get("ST_CASE"), "0")
        inj_sev = entero(fila.get("INJ_SEV"), 0)
        max_sev = entero(fila.get("MAX_SEV"), 0)
        estado_rec = "APROBADA" if (inj_sev >= 2 or max_sev >= 2) else "PENDIENTE"
        monto = 50000.00 if (inj_sev >= 2 or max_sev >= 2) else 15000.00
        mod_year = entero(fila.get("MOD_YEAR"), 2020)
        if mod_year < 1950 or mod_year > 2027:
            mod_year = 2020
        marca = limpiar(fila.get("MAKE"), "Generica")
        if marca == "UNKNOWN":
            marca = "Generica"
        modelo = limpiar(fila.get("MODEL"), "Modelo 2024")
        if modelo == "UNKNOWN":
            modelo = "Modelo 2024"
        body_typ = limpiar(fila.get("BODY_TYP"), "")
        es_moto = body_typ in ("80", "81", "82", "83", "84", "85", "86", "87", "88", "89")
        tipo = "MOTOCICLETA" if es_moto else "AUTOMOVIL"
        telefono = f"55{i:08d}"

        clientes.append((id_cliente, rfc, f"Cliente FARS {i}", cp, ciudad,
                         "Av. Principal", "100", "Centro"))
        telefonos.append((id_cliente, telefono))
        polizas.append((num_poliza, id_cliente, f"{anio_csv}-01-01 00:00:00",
                        f"{anio_csv + 1}-01-01 00:00:00", 12500.00))
        accidentes.append((id_accidente, fecha, lugar,
                           f"Accidente vial FARS case {st_case}"))
        vehiculos.append((matricula, tipo, marca[:50], modelo[:50], mod_year))
        if es_moto:
            motocicletas.append((matricula, 250, "ESTANDAR"))
        else:
            automoviles.append((matricula, 4, "AUTOMATICA"))
        vehiculo_accidente.append((matricula, id_accidente))
        reclamaciones.append((id_accidente, num_poliza, num_pago, estado_rec))
        pagos.append((id_accidente, num_poliza, num_pago, monto, "2020-02-15 10:00:00"))

    return {
        "CLIENTE": clientes,
        "CLIENTE_TELEFONO": telefonos,
        "POLIZA": polizas,
        "ACCIDENTE": accidentes,
        "VEHICULO": vehiculos,
        "AUTOMOVIL": automoviles,
        "MOTOCICLETA": motocicletas,
        "VEHICULO_ACCIDENTE": vehiculo_accidente,
        "RECLAMACION": reclamaciones,
        "PAGO_RECLAMACION": pagos,
    }


def validar(datos):
    for tabla in ["CLIENTE", "CLIENTE_TELEFONO", "POLIZA", "ACCIDENTE",
                  "VEHICULO", "VEHICULO_ACCIDENTE", "RECLAMACION", "PAGO_RECLAMACION"]:
        assert len(datos[tabla]) > 0, tabla
    # AUTOMOVIL / MOTOCICLETA pueden ser 0 en una muestra pequena.
    assert len(datos["AUTOMOVIL"]) + len(datos["MOTOCICLETA"]) == len(datos["VEHICULO"])
    assert len(datos["CLIENTE"]) == len(datos["POLIZA"]) == len(datos["ACCIDENTE"])
    assert len(datos["VEHICULO"]) == len(datos["CLIENTE"])
    for (id_cliente, rfc, _n, cp, _c, _calle, _num, _col) in datos["CLIENTE"]:
        assert RFC_RE.match(rfc), rfc
        assert CP_RE.match(cp), cp
        assert 2001 <= id_cliente <= 3000
    for (matricula, _t, _m, _mod, anio) in datos["VEHICULO"]:
        assert MATRICULA_RE.match(matricula), matricula
        assert 1950 <= anio <= 2027, anio
    for (id_acc, _f, _l, _d) in datos["ACCIDENTE"]:
        assert 1001 <= id_acc <= 2000
    for (_id, _pol, _pago, estado) in datos["RECLAMACION"]:
        assert estado in ("PENDIENTE", "APROBADA", "PAGADA", "RECHAZADA", "CANCELADA")
    # Sin duplicados en las claves primarias generadas.
    assert len({c[0] for c in datos["CLIENTE"]}) == len(datos["CLIENTE"])
    assert len({p[0] for p in datos["POLIZA"]}) == len(datos["POLIZA"])
    assert len({v[0] for v in datos["VEHICULO"]}) == len(datos["VEHICULO"])


def a_sql(datos):
    # SQL completo para cargar con psql dentro de Docker, sin usar
    # psycopg2 desde Windows. En Windows, psycopg2 puede fallar al
    # conectar con UnicodeDecodeError por el mensaje de libpq en
    # espanol; psql dentro del contenedor no tiene ese problema.
    # ON CONFLICT DO NOTHING sin objetivo cubre cualquier clave
    # unica, incluido PAGO_RECLAMACION, cuya PK incluye la columna
    # de identidad ID_PAGO_REC que aqui no se inserta.
    lineas = ["BEGIN;", ""]
    definiciones = [
        ("CLIENTE", ["ID_CLIENTE", "rfc", "nombre", "codigo_postal", "ciudad", "calle", "numero_exterior", "colonia"], datos["CLIENTE"]),
        ("CLIENTE_TELEFONO", ["ID_CLIENTE", "telefono"], datos["CLIENTE_TELEFONO"]),
        ("POLIZA", ["NUM_POLIZA", "ID_CLIENTE", "fecha_inicio", "fecha_fin", "prima_total"], datos["POLIZA"]),
        ("ACCIDENTE", ["ID_ACCIDENTE", "fecha", "lugar", "descripcion_hechos"], datos["ACCIDENTE"]),
        ("VEHICULO", ["MATRICULA", "tipo_vehiculo", "marca", "modelo", "anio"], datos["VEHICULO"]),
        ("AUTOMOVIL", ["MATRICULA", "num_puertas", "tipo_transmision"], datos["AUTOMOVIL"]),
        ("MOTOCICLETA", ["MATRICULA", "cilindrada_cc", "tipo_manillar"], datos["MOTOCICLETA"]),
        ("VEHICULO_ACCIDENTE", ["MATRICULA", "ID_ACCIDENTE"], datos["VEHICULO_ACCIDENTE"]),
        ("RECLAMACION", ["ID_ACCIDENTE", "NUM_POLIZA", "NUM_DE_PAGO", "estado"], datos["RECLAMACION"]),
        ("PAGO_RECLAMACION", ["ID_ACCIDENTE", "NUM_POLIZA", "NUM_DE_PAGO", "monto", "fecha_pago"], datos["PAGO_RECLAMACION"]),
    ]
    for tabla, columnas, filas in definiciones:
        if not filas:
            continue
        cols = ", ".join('"' + c + '"' for c in columnas)
        for inicio in range(0, len(filas), 200):
            bloque = filas[inicio:inicio + 200]
            lineas.append(f'INSERT INTO "{tabla}" ({cols}) VALUES')
            for j, fila in enumerate(bloque):
                coma = "," if j < len(bloque) - 1 else ""
                partes = []
                for v in fila:
                    if isinstance(v, (int, float)):
                        partes.append(str(v))
                    else:
                        partes.append(f"'{escapar(v)}'")
                lineas.append(f"  ({', '.join(partes)}){coma}")
            lineas.append("ON CONFLICT DO NOTHING;")
            lineas.append("")
    lineas.append("COMMIT;")
    return "\n".join(lineas)


def get_connection():
    if psycopg2 is None:
        return None
    try:
        return psycopg2.connect(
            host=os.environ.get("PGHOST", "localhost"),
            port=os.environ.get("PGPORT", "5432"),
            database=os.environ.get("PGDATABASE", "seguros_db"),
            user=os.environ.get("PGUSER", "postgres"),
            password=os.environ.get("PGPASSWORD", "postgres123"),
        )
    except Exception as e:
        print(f"[ERROR] No se pudo conectar a PostgreSQL: {e}")
        return None


def poblar(datos):
    conn = get_connection()
    if conn is None:
        print("Sin conexion a PostgreSQL: usa --dry-run para solo validar.")
        print("Alternativa sin psycopg2: carga el SQL con psql dentro de Docker:")
        print("  docker cp practica4\\datos\\datos_1000.sql postgres-practica4-5:/tmp/datos_1000.sql")
        print("  docker exec -i postgres-practica4-5 psql -U postgres -d seguros_db -f /tmp/datos_1000.sql")
        return 1
    cursor = conn.cursor()
    try:
        consultas = [
            ('INSERT INTO "CLIENTE" ("ID_CLIENTE", "rfc", "nombre", "codigo_postal", "ciudad", "calle", "numero_exterior", "colonia") VALUES %s ON CONFLICT ("ID_CLIENTE") DO NOTHING',
             datos["CLIENTE"]),
            ('INSERT INTO "CLIENTE_TELEFONO" ("ID_CLIENTE", "telefono") VALUES %s ON CONFLICT ("ID_CLIENTE", "telefono") DO NOTHING',
             datos["CLIENTE_TELEFONO"]),
            ('INSERT INTO "POLIZA" ("NUM_POLIZA", "ID_CLIENTE", "fecha_inicio", "fecha_fin", "prima_total") VALUES %s ON CONFLICT ("NUM_POLIZA") DO NOTHING',
             datos["POLIZA"]),
            ('INSERT INTO "ACCIDENTE" ("ID_ACCIDENTE", "fecha", "lugar", "descripcion_hechos") VALUES %s ON CONFLICT ("ID_ACCIDENTE") DO NOTHING',
             datos["ACCIDENTE"]),
            ('INSERT INTO "VEHICULO" ("MATRICULA", "tipo_vehiculo", "marca", "modelo", "anio") VALUES %s ON CONFLICT ("MATRICULA") DO NOTHING',
             datos["VEHICULO"]),
            ('INSERT INTO "AUTOMOVIL" ("MATRICULA", "num_puertas", "tipo_transmision") VALUES %s ON CONFLICT ("MATRICULA") DO NOTHING',
             datos["AUTOMOVIL"]),
            ('INSERT INTO "MOTOCICLETA" ("MATRICULA", "cilindrada_cc", "tipo_manillar") VALUES %s ON CONFLICT ("MATRICULA") DO NOTHING',
             datos["MOTOCICLETA"]),
            ('INSERT INTO "VEHICULO_ACCIDENTE" ("MATRICULA", "ID_ACCIDENTE") VALUES %s ON CONFLICT ("MATRICULA", "ID_ACCIDENTE") DO NOTHING',
             datos["VEHICULO_ACCIDENTE"]),
            ('INSERT INTO "RECLAMACION" ("ID_ACCIDENTE", "NUM_POLIZA", "NUM_DE_PAGO", "estado") VALUES %s ON CONFLICT ("ID_ACCIDENTE", "NUM_POLIZA", "NUM_DE_PAGO") DO NOTHING',
             datos["RECLAMACION"]),
            ('INSERT INTO "PAGO_RECLAMACION" ("ID_ACCIDENTE", "NUM_POLIZA", "NUM_DE_PAGO", "monto", "fecha_pago") VALUES %s ON CONFLICT ("ID_ACCIDENTE", "NUM_POLIZA", "NUM_DE_PAGO") DO NOTHING',
             datos["PAGO_RECLAMACION"]),
        ]
        for consulta, filas in consultas:
            if not filas:
                continue
            for i in range(0, len(filas), 200):
                execute_values(cursor, consulta, filas[i:i + 200])
        conn.commit()
        for tabla in ["CLIENTE", "POLIZA", "ACCIDENTE", "VEHICULO", "RECLAMACION", "PAGO_RECLAMACION"]:
            cursor.execute(f'SELECT COUNT(*) FROM "{tabla}"')
            print(f"  {tabla}: {cursor.fetchone()[0]} filas")
        print("[EXITO] Base de datos propia poblada y verificada.")
        return 0
    except Exception as e:
        conn.rollback()
        print(f"[ERROR] Fallo la poblacion: {e}")
        return 1
    finally:
        cursor.close()
        conn.close()


def main():
    parser = argparse.ArgumentParser(description="Poblar seguros_db con 1,000 filas FARS/CRSS.")
    parser.add_argument("--entrada", default=ENTRADA_POR_DEFECTO)
    parser.add_argument("--cantidad", type=int, default=CANTIDAD)
    parser.add_argument("--salida-sql", default=SALIDA_SQL_POR_DEFECTO)
    parser.add_argument("--dry-run", action="store_true",
                        help="Solo generar y validar, sin tocar PostgreSQL.")
    args = parser.parse_args()

    filas_csv = leer_filas(args.entrada, args.cantidad)
    print(f"Filas CSV leidas: {len(filas_csv)} de {args.entrada}")
    datos = generar(filas_csv)
    validar(datos)
    print("=== BASE DE DATOS PROPIA (seguros_db) - generacion validada ===")
    for tabla, filas in datos.items():
        if filas:
            print(f"  {tabla}: {len(filas)} filas (primera: {filas[0]}; ultima: {filas[-1]})")
        else:
            print(f"  {tabla}: 0 filas")
    print("  RFC: CUMPLE | codigo_postal: CUMPLE | matricula: CUMPLE | anio: CUMPLE | PK: UNICA")
    with open(args.salida_sql, "w", encoding="utf-8") as f:
        f.write(a_sql(datos))
    print(f"SQL completo escrito en {args.salida_sql} (todas las tablas, para cargar con psql).")
    if args.dry_run:
        print("[DRY-RUN] No se toco ninguna base de datos.")
        return 0
    return poblar(datos)



if __name__ == "__main__":
    sys.exit(main())