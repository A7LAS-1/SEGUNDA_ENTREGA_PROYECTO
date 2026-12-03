-- Consulta 27: ¿Cuál es el acumulado progresivo de pagos de reclamaciones ordenados por identificador de pago usando SUM() OVER?
SELECT
    "ID_PAGO_REC",
    "NUM_POLIZA",
    monto,
    SUM(monto) OVER (ORDER BY "ID_PAGO_REC") AS monto_acumulado
FROM "PAGO_RECLAMACION"
ORDER BY "ID_PAGO_REC";
