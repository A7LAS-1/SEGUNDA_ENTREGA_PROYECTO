# Trabajo Individual — Joshua Jasiel Avalos Hernández
**Prácticas 9, 10, 11 y 12 | Bases de Datos (ESCOM - IPN) | Proyecto: `seguros_db`**

---

## 1. Consultas Individuales

### Consulta 1: ¿Qué clientes tienen al menos una reclamación en estado `'APROBADA'`? *(Subconsulta correlacionada con `EXISTS`)*

* **Expresión en Cálculo Relacional de Tuplas (TRC):**
  $$\{ c.\text{ID\_CLIENTE}, c.\text{nombre} \mid \text{CLIENTE}(c) \land \exists p \exists r (\text{POLIZA}(p) \land \text{RECLAMACION}(r) \land p.\text{ID\_CLIENTE} = c.\text{ID\_CLIENTE} \land r.\text{NUM\_POLIZA} = p.\text{NUM\_POLIZA} \land r.\text{estado} = \text{'APROBADA'}) \}$$

* **Sentencia SQL:**
```sql
SELECT c."ID_CLIENTE", c.nombre
FROM "CLIENTE" c
WHERE EXISTS (
    SELECT 1
    FROM "POLIZA" p
    JOIN "RECLAMACION" r ON p."NUM_POLIZA" = r."NUM_POLIZA"
    WHERE p."ID_CLIENTE" = c."ID_CLIENTE"
      AND r.estado = 'APROBADA'
)
ORDER BY c."ID_CLIENTE";


Resultado en seguros_db

ID_CLIENTE |       nombre        
------------+---------------------
          1 | Juan Pérez
          2 | María Rodríguez
          3 | Ernesto García
          4 | Patricia López
          5 | Guillermo Hernández
(5 rows)


##2. ¿Qué coberturas tienen una suma asegurada máxima menor o igual

$$\pi_{\text{ID\_COBERTURA}, \text{descripcion}, \text{suma\_asegurada\_max}}\left(\sigma_{\text{suma\_asegurada\_max} \le 250000}(\text{COBERTURA})\right)$$

Equivalente SQL:
SELECT "ID_COBERTURA", descripcion, suma_asegurada_max
FROM "COBERTURA"
WHERE suma_asegurada_max <= 250000.00
ORDER BY "ID_COBERTURA";

Resultado en seguros_db

ID_COBERTURA |   descripcion   | suma_asegurada_max 
--------------+-----------------+--------------------
            1 | Daños Materiales|          250000.00
            3 | Robo Total      |          100000.00
(2 rows)

## 3.¿Qué vehículos de tipo 'AUTOMOVIL' tienen exactamente 4 puertas?

$$\pi_{\text{MATRICULA}, \text{modelo}, \text{num\_puertas}}\left(\text{VEHICULO} \bowtie \sigma_{\text{num\_puertas} = 4}(\text{AUTOMOVIL})\right)$$

Equivalencia SQL:

SELECT v."MATRICULA", v.modelo, a.num_puertas
FROM "VEHICULO" v
INNER JOIN "AUTOMOVIL" a ON v."MATRICULA" = a."MATRICULA"
WHERE a.num_puertas = 4
ORDER BY v."MATRICULA";

trg_validar_pago_reclamacion

El disparador trg_validar_pago_reclamacion actúa antes (BEFORE) de insertar o actualizar cualquier fila en la tabla "PAGO_RECLAMACION". Su función es proteger la integridad financiera del negocio verificando tres condiciones antes de permitir que el pago quede guardado: primero revisa que el monto sea positivo (mayor a cero y no nulo); segundo, consulta en la tabla "RECLAMACION" que la reclamación realmente exista; y tercero, comprueba que su estado no sea 'RECHAZADA' ni 'CANCELADA'.

Este disparador es necesario porque una llave foránea normal solo garantiza que la reclamación exista, pero no puede impedir que alguien registre un desembolso sobre un siniestro que ya fue dictaminado como rechazado. Al ejecutarse BEFORE INSERT OR UPDATE a nivel de fila (FOR EACH ROW), detiene la operación con una excepción clara antes de que el dinero quede registrado en la base de datos.