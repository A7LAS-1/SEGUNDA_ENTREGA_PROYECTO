import os
from typing import Optional
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
import psycopg

app = FastAPI(title="API SegurosAuto ESCOM")

# CORS permisivo para GitHub Pages, Cloudflare Tunnels y desarrollo local
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

def get_db_connection():
    return psycopg.connect(
        host=os.getenv("DB_HOST", "postgres"),
        port=os.getenv("DB_PORT", "5432"),
        dbname=os.getenv("PGDATABASE", "seguros_db"),
        user=os.getenv("PGUSER", "postgres"),
        password=os.getenv("PGPASSWORD", "postgres123"),
    )

# --- MODELOS DE DATOS ---
class ClientePolizaIn(BaseModel):
    id_cliente: int
    rfc: str
    nombre: str
    codigo_postal: str
    ciudad: str
    calle: str
    numero_exterior: str
    colonia: str
    telefono: str
    num_poliza: str
    cobertura: str

class VehiculoIn(BaseModel):
    matricula: str
    tipo_vehiculo: str
    num_puertas: Optional[int] = None
    tipo_transmision: Optional[str] = None
    cilindrada_cc: Optional[int] = None
    tipo_manillar: Optional[str] = None

class ReclamacionIn(BaseModel):
    id_accidente: Optional[int] = None
    num_poliza: str
    num_de_pago: str
    monto: float
    matricula: Optional[str] = None
    lugar: Optional[str] = "Ciudad de México"
    descripcion_hechos: Optional[str] = "Reporte registrado vía API"

# --- ENDPOINTS GET DE CONSULTA ---
@app.get("/api/health")
def health_check():
    try:
        with get_db_connection() as conn:
            with conn.cursor() as cur:
                cur.execute("SELECT 1;")
                
                tables = ["cliente", "cliente_telefono", "poliza", "cobertura", "poliza_cobertura", "accidente", "vehiculo", "automovil", "motocicleta", "vehiculo_accidente", "reclamacion", "pago_reclamacion"]
                counts = {}
                for t in tables:
                    try:
                        cur.execute(f'SELECT COUNT(*) FROM "{t.upper()}";')
                        counts[t] = cur.fetchone()[0]
                    except Exception:
                        try:
                            cur.execute(f"SELECT COUNT(*) FROM {t};")
                            counts[t] = cur.fetchone()[0]
                        except Exception:
                            counts[t] = 0
                            
        return {"status": "ok", "database": "connected", "counts": counts}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@app.get("/api/clientes-polizas")
def listar_clientes_polizas():
    try:
        with get_db_connection() as conn:
            with conn.cursor() as cur:
                query = """
                    SELECT 
                        c."ID_CLIENTE", c."rfc", c."nombre", c."codigo_postal", c."ciudad", c."calle", c."numero_exterior", c."colonia",
                        COALESCE(string_agg(DISTINCT t."telefono"::text, ', '), '') AS telefonos,
                        COALESCE(p."NUM_POLIZA", 'SIN ASIGNAR') AS num_poliza,
                        p."fecha_inicio", p."fecha_fin",
                        COALESCE(p."prima_total", 0.00) AS prima_total,
                        COALESCE(string_agg(DISTINCT cob."descripcion", ', '), 'Sin cobertura') AS coberturas
                    FROM "CLIENTE" c
                    LEFT JOIN "CLIENTE_TELEFONO" t ON c."ID_CLIENTE" = t."ID_CLIENTE"
                    LEFT JOIN "POLIZA" p ON c."ID_CLIENTE" = p."ID_CLIENTE"
                    LEFT JOIN "POLIZA_COBERTURA" pc ON p."NUM_POLIZA" = pc."NUM_POLIZA"
                    LEFT JOIN "COBERTURA" cob ON pc."ID_COBERTURA" = cob."ID_COBERTURA"
                    GROUP BY 
                        c."ID_CLIENTE", c."rfc", c."nombre", c."codigo_postal", c."ciudad", c."calle", c."numero_exterior", c."colonia",
                        p."NUM_POLIZA", p."fecha_inicio", p."fecha_fin", p."prima_total"
                    ORDER BY c."ID_CLIENTE" DESC;
                """
                cur.execute(query)
                rows = cur.fetchall()
                results = []
                for r in rows:
                    results.append({
                        "id_cliente": r[0],
                        "rfc": r[1],
                        "nombre": r[2],
                        "codigo_postal": r[3],
                        "ciudad": r[4],
                        "calle": r[5],
                        "numero_exterior": r[6],
                        "colonia": r[7],
                        "telefono": r[8],
                        "num_poliza": r[9],
                        "fecha_inicio": str(r[10]) if r[10] else None,
                        "fecha_fin": str(r[11]) if r[11] else None,
                        "prima_total": float(r[12]) if r[12] is not None else 0.0,
                        "cobertura": r[13]
                    })
                return results
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@app.get("/api/vehiculos")
def listar_vehiculos():
    try:
        with get_db_connection() as conn:
            with conn.cursor() as cur:
                cur.execute("""
                    SELECT 
                        v."MATRICULA", v."tipo_vehiculo",
                        a."num_puertas", a."tipo_transmision",
                        m."cilindrada_cc", m."tipo_manillar"
                    FROM "VEHICULO" v
                    LEFT JOIN "AUTOMOVIL" a ON v."MATRICULA" = a."MATRICULA"
                    LEFT JOIN "MOTOCICLETA" m ON v."MATRICULA" = m."MATRICULA"
                    ORDER BY v."MATRICULA";
                """)
                rows = cur.fetchall()
                results = []
                for r in rows:
                    results.append({
                        "matricula": r[0],
                        "tipo_vehiculo": r[1],
                        "num_puertas": r[2],
                        "tipo_transmision": r[3],
                        "cilindrada_cc": r[4],
                        "tipo_manillar": r[5]
                    })
                return results
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@app.get("/api/reclamaciones")
def listar_reclamaciones():
    try:
        with get_db_connection() as conn:
            with conn.cursor() as cur:
                cur.execute("""
                    SELECT 
                        r."ID_ACCIDENTE", r."NUM_POLIZA", r."NUM_DE_PAGO", r."estado",
                        p."monto", p."fecha_pago",
                        acc."fecha", acc."lugar", acc."descripcion_hechos",
                        p."ID_PAGO_REC",
                        COALESCE(string_agg(DISTINCT va."MATRICULA", ', '), 'SIN VEHÍCULO') AS matriculas,
                        COALESCE(string_agg(DISTINCT v."tipo_vehiculo"::text, ', '), '') AS tipos_vehiculo
                    FROM "RECLAMACION" r
                    LEFT JOIN "PAGO_RECLAMACION" p 
                        ON r."ID_ACCIDENTE" = p."ID_ACCIDENTE" 
                        AND r."NUM_POLIZA" = p."NUM_POLIZA" 
                        AND r."NUM_DE_PAGO" = p."NUM_DE_PAGO"
                    LEFT JOIN "ACCIDENTE" acc ON r."ID_ACCIDENTE" = acc."ID_ACCIDENTE"
                    LEFT JOIN "VEHICULO_ACCIDENTE" va ON acc."ID_ACCIDENTE" = va."ID_ACCIDENTE"
                    LEFT JOIN "VEHICULO" v ON va."MATRICULA" = v."MATRICULA"
                    GROUP BY
                        r."ID_ACCIDENTE", r."NUM_POLIZA", r."NUM_DE_PAGO", r."estado",
                        p."ID_PAGO_REC", p."monto", p."fecha_pago",
                        acc."fecha", acc."lugar", acc."descripcion_hechos"
                    ORDER BY r."ID_ACCIDENTE" DESC, p."ID_PAGO_REC" DESC NULLS LAST;
                """)
                rows = cur.fetchall()
                results = []
                for r in rows:
                    results.append({
                        "id_accidente": r[0],
                        "num_poliza": r[1],
                        "num_de_pago": r[2],
                        "estado": r[3],
                        "monto": float(r[4]) if r[4] is not None else 0.0,
                        "fecha_pago": str(r[5]) if r[5] else None,
                        "fecha_accidente": str(r[6]) if r[6] else None,
                        "lugar": r[7],
                        "descripcion_hechos": r[8],
                        "id_pago_rec": r[9],
                        "matriculas": r[10],
                        "tipos_vehiculo": r[11],
                    })
                return results
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

# --- ENDPOINTS POST DE INSERCIÓN ---
@app.post("/api/clientes-polizas")
def crear_cliente_poliza(data: ClientePolizaIn):
    try:
        with get_db_connection() as conn:
            with conn.transaction():
                with conn.cursor() as cur:
                    # 1. Insertar en CLIENTE
                    cur.execute(
                        """
                        INSERT INTO "CLIENTE" ("ID_CLIENTE", "rfc", "nombre", "codigo_postal", "ciudad", "calle", "numero_exterior", "colonia")
                        VALUES (%s, %s, %s, %s, %s, %s, %s, %s)
                        ON CONFLICT ("ID_CLIENTE") DO UPDATE SET
                            "rfc" = EXCLUDED."rfc",
                            "nombre" = EXCLUDED."nombre",
                            "codigo_postal" = EXCLUDED."codigo_postal",
                            "ciudad" = EXCLUDED."ciudad",
                            "calle" = EXCLUDED."calle",
                            "numero_exterior" = EXCLUDED."numero_exterior",
                            "colonia" = EXCLUDED."colonia";
                        """,
                        (
                            data.id_cliente, data.rfc, data.nombre,
                            data.codigo_postal, data.ciudad, data.calle,
                            data.numero_exterior, data.colonia
                        ),
                    )
                    # 2. Insertar en CLIENTE_TELEFONO ON CONFLICT DO NOTHING
                    cur.execute(
                        """
                        INSERT INTO "CLIENTE_TELEFONO" ("ID_CLIENTE", "telefono")
                        VALUES (%s, %s)
                        ON CONFLICT ("ID_CLIENTE", "telefono") DO NOTHING;
                        """,
                        (data.id_cliente, data.telefono),
                    )
                    # 3. Insertar en POLIZA (con fecha_inicio, fecha_fin, prima_total)
                    cur.execute(
                        """
                        INSERT INTO "POLIZA" ("NUM_POLIZA", "ID_CLIENTE", "fecha_inicio", "fecha_fin", "prima_total")
                        VALUES (%s, %s, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP + INTERVAL '1 year', 12500.00)
                        ON CONFLICT ("NUM_POLIZA") DO NOTHING;
                        """,
                        (data.num_poliza, data.id_cliente),
                    )
                    # 4. Sincronizar secuencia e insertar o buscar COBERTURA
                    cur.execute(
                        """
                        SELECT setval(pg_get_serial_sequence('"COBERTURA"', 'ID_COBERTURA'), COALESCE((SELECT MAX("ID_COBERTURA") FROM "COBERTURA"), 1));
                        """
                    )
                    cur.execute(
                        """
                        INSERT INTO "COBERTURA" ("descripcion", "suma_asegurada_max")
                        VALUES (%s, 250000.00)
                        ON CONFLICT DO NOTHING;
                        """,
                        (data.cobertura,),
                    )
                    # Obtener ID_COBERTURA
                    cur.execute(
                        """
                        SELECT "ID_COBERTURA" FROM "COBERTURA" WHERE "descripcion" = %s LIMIT 1;
                        """,
                        (data.cobertura,),
                    )
                    row_cob = cur.fetchone()
                    if row_cob:
                        id_cobertura = row_cob[0]
                        # 5. Insertar en POLIZA_COBERTURA
                        cur.execute(
                            """
                            INSERT INTO "POLIZA_COBERTURA" ("NUM_POLIZA", "ID_COBERTURA")
                            VALUES (%s, %s)
                            ON CONFLICT DO NOTHING;
                            """,
                            (data.num_poliza, id_cobertura),
                        )
        return {"message": "Cliente, teléfono, póliza y cobertura guardados correctamente", "data": data}
    except psycopg.Error as e:
        raise HTTPException(status_code=400, detail=f"Error de integridad en BD: {e.diag.message_primary or str(e)}")

@app.post("/api/vehiculos")
def crear_vehiculo(data: VehiculoIn):
    matricula = data.matricula.strip().upper()
    tipo_vehiculo = (data.tipo_vehiculo or "").strip().upper()

    if not matricula:
        raise HTTPException(status_code=400, detail="La matrícula es obligatoria.")

    if tipo_vehiculo not in {"AUTOMOVIL", "MOTOCICLETA", "CAMIONETA", "OTRO"}:
        raise HTTPException(
            status_code=400,
            detail=f"Tipo de vehículo inválido: '{tipo_vehiculo}'. Valores permitidos: AUTOMOVIL, MOTOCICLETA, CAMIONETA, OTRO.",
        )

    manillar_aliases = {
        "RECTO": "CLIP_ON",
        "DE_TUBO": "ESTANDAR",
        "COLGADO": "CUELGAMONOS",
    }
    if tipo_vehiculo == "MOTOCICLETA":
        raw_manillar = (data.tipo_manillar or "ESTANDAR").strip().upper()
        tipo_manillar = manillar_aliases.get(raw_manillar, raw_manillar)
        if tipo_manillar not in {"ESTANDAR", "DEPORTIVO", "CLIP_ON", "CUELGAMONOS", "OTRO"}:
            raise HTTPException(
                status_code=400,
                detail=f"Tipo de manillar inválido: '{tipo_manillar}'. Valores permitidos: ESTANDAR, DEPORTIVO, CLIP_ON, CUELGAMONOS, OTRO.",
            )
        cilindrada_cc = data.cilindrada_cc if data.cilindrada_cc is not None else 250
    else:
        tipo_manillar = None
        cilindrada_cc = None

    if tipo_vehiculo == "AUTOMOVIL":
        num_puertas = data.num_puertas if data.num_puertas is not None else 4
        tipo_transmision = (data.tipo_transmision or "AUTOMATICA").strip().upper()
    else:
        num_puertas = None
        tipo_transmision = None

    try:
        with get_db_connection() as conn:
            with conn.transaction():
                with conn.cursor() as cur:
                    # 0. Verificar si la matrícula ya existe con un tipo_vehiculo distinto
                    cur.execute(
                        'SELECT "tipo_vehiculo"::text FROM "VEHICULO" WHERE "MATRICULA" = %s;',
                        (matricula,),
                    )
                    existing = cur.fetchone()
                    if existing and existing[0].strip().upper() != tipo_vehiculo:
                        raise HTTPException(
                            status_code=400,
                            detail=(
                                f"Conflicto de tipo de vehículo para matrícula {matricula}: "
                                f"ya existe como {existing[0]} y no puede mezclarse con {tipo_vehiculo}."
                            ),
                        )

                    # 1. Insertar en VEHICULO
                    cur.execute(
                        """
                        INSERT INTO "VEHICULO" ("MATRICULA", "tipo_vehiculo")
                        VALUES (%s, %s)
                        ON CONFLICT ("MATRICULA") DO NOTHING;
                        """,
                        (matricula, tipo_vehiculo),
                    )
                    # 2. Si es AUTOMOVIL
                    if tipo_vehiculo == "AUTOMOVIL":
                        cur.execute(
                            """
                            INSERT INTO "AUTOMOVIL" ("MATRICULA", "num_puertas", "tipo_transmision")
                            VALUES (%s, %s, %s)
                            ON CONFLICT ("MATRICULA") DO UPDATE SET
                                "num_puertas" = EXCLUDED."num_puertas",
                                "tipo_transmision" = EXCLUDED."tipo_transmision";
                            """,
                            (matricula, num_puertas, tipo_transmision),
                        )
                    # 3. Si es MOTOCICLETA
                    elif tipo_vehiculo == "MOTOCICLETA":
                        cur.execute(
                            """
                            INSERT INTO "MOTOCICLETA" ("MATRICULA", "cilindrada_cc", "tipo_manillar")
                            VALUES (%s, %s, %s)
                            ON CONFLICT ("MATRICULA") DO UPDATE SET
                                "cilindrada_cc" = EXCLUDED."cilindrada_cc",
                                "tipo_manillar" = EXCLUDED."tipo_manillar";
                            """,
                            (matricula, cilindrada_cc, tipo_manillar),
                        )
        return {"message": "Vehículo registrado correctamente en PostgreSQL", "data": data}
    except psycopg.Error as e:
        raise HTTPException(status_code=400, detail=f"Error de integridad en BD: {e.diag.message_primary or str(e)}")

@app.post("/api/reclamaciones")
def crear_reclamacion(data: ReclamacionIn):
    if data.monto <= 0:
        raise HTTPException(status_code=400, detail="El monto del pago debe ser mayor a 0.")

    num_poliza = data.num_poliza.strip()
    num_de_pago = data.num_de_pago.strip()
    if not num_poliza or not num_de_pago:
        raise HTTPException(status_code=400, detail="num_poliza y num_de_pago son obligatorios.")

    matricula = data.matricula.strip().upper() if data.matricula and data.matricula.strip() else None
    lugar = (data.lugar or "Ciudad de México").strip() or "Ciudad de México"
    descripcion_hechos = (data.descripcion_hechos or "Reporte registrado vía API").strip() or "Reporte registrado vía API"

    try:
        with get_db_connection() as conn:
            with conn.transaction():
                with conn.cursor() as cur:
                    # 0a. Verificar que la póliza exista
                    cur.execute(
                        'SELECT 1 FROM "POLIZA" WHERE "NUM_POLIZA" = %s;',
                        (num_poliza,),
                    )
                    if not cur.fetchone():
                        raise HTTPException(status_code=400, detail=f"La póliza '{num_poliza}' no existe.")

                    # 0b. Verificar vehículo si se proporcionó matrícula
                    if matricula:
                        cur.execute(
                            'SELECT 1 FROM "VEHICULO" WHERE "MATRICULA" = %s;',
                            (matricula,),
                        )
                        if not cur.fetchone():
                            raise HTTPException(status_code=400, detail=f"El vehículo con matrícula '{matricula}' no existe.")

                    # 1. Sincronizar secuencia e insertar o verificar ACCIDENTE
                    cur.execute(
                        """
                        SELECT setval(pg_get_serial_sequence('"ACCIDENTE"', 'ID_ACCIDENTE'), COALESCE((SELECT MAX("ID_ACCIDENTE") FROM "ACCIDENTE"), 1));
                        """
                    )
                    if data.id_accidente is not None and data.id_accidente > 0:
                        id_accidente = data.id_accidente
                        cur.execute(
                            """
                            INSERT INTO "ACCIDENTE" ("ID_ACCIDENTE", "fecha", "lugar", "descripcion_hechos")
                            VALUES (%s, CURRENT_TIMESTAMP, %s, %s)
                            ON CONFLICT ("ID_ACCIDENTE") DO NOTHING;
                            """,
                            (id_accidente, lugar, descripcion_hechos),
                        )
                        cur.execute(
                            """
                            SELECT setval(pg_get_serial_sequence('"ACCIDENTE"', 'ID_ACCIDENTE'), COALESCE((SELECT MAX("ID_ACCIDENTE") FROM "ACCIDENTE"), 1));
                            """
                        )
                    else:
                        cur.execute(
                            """
                            INSERT INTO "ACCIDENTE" ("fecha", "lugar", "descripcion_hechos")
                            VALUES (CURRENT_TIMESTAMP, %s, %s)
                            RETURNING "ID_ACCIDENTE";
                            """,
                            (lugar, descripcion_hechos),
                        )
                        id_accidente = cur.fetchone()[0]

                    # 2. Asociar vehículo al accidente si se proporcionó matrícula
                    if matricula:
                        cur.execute(
                            """
                            INSERT INTO "VEHICULO_ACCIDENTE" ("MATRICULA", "ID_ACCIDENTE")
                            VALUES (%s, %s)
                            ON CONFLICT ("MATRICULA", "ID_ACCIDENTE") DO NOTHING;
                            """,
                            (matricula, id_accidente),
                        )

                    # 3. Verificar estado de RECLAMACION existente e insertar si no existe
                    cur.execute(
                        """
                        SELECT "estado" FROM "RECLAMACION"
                        WHERE "ID_ACCIDENTE" = %s AND "NUM_POLIZA" = %s AND "NUM_DE_PAGO" = %s;
                        """,
                        (id_accidente, num_poliza, num_de_pago),
                    )
                    row_rec = cur.fetchone()
                    if row_rec and row_rec[0] in ("RECHAZADA", "CANCELADA"):
                        raise HTTPException(
                            status_code=400,
                            detail=f"No se permiten pagos para la reclamación en estado {row_rec[0]}.",
                        )

                    cur.execute(
                        """
                        INSERT INTO "RECLAMACION" ("ID_ACCIDENTE", "NUM_POLIZA", "NUM_DE_PAGO", "estado")
                        VALUES (%s, %s, %s, 'PENDIENTE')
                        ON CONFLICT ("ID_ACCIDENTE", "NUM_POLIZA", "NUM_DE_PAGO") DO NOTHING;
                        """,
                        (id_accidente, num_poliza, num_de_pago),
                    )

                    # 4. Insertar en PAGO_RECLAMACION
                    cur.execute(
                        """
                        INSERT INTO "PAGO_RECLAMACION" ("ID_ACCIDENTE", "NUM_POLIZA", "NUM_DE_PAGO", "monto", "fecha_pago")
                        VALUES (%s, %s, %s, %s, CURRENT_TIMESTAMP);
                        """,
                        (id_accidente, num_poliza, num_de_pago, data.monto),
                    )
        return {
            "message": "Reclamación y pago guardados correctamente en PostgreSQL",
            "id_accidente": id_accidente,
            "data": data,
        }
    except psycopg.Error as e:
        raise HTTPException(status_code=400, detail=f"Error de integridad en BD: {e.diag.message_primary or str(e)}")
