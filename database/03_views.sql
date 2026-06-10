
--  VISTAS
-- =============================================================
--  VISTA 1: vuelos_del_dia
--  Muestra todos los vuelos programados para la fecha actual
--  con info clave de salida, llegada, puerta y estado.
-- -------------------------------------------------------------
DROP VIEW IF EXISTS vuelos_del_dia;

CREATE VIEW vuelos_del_dia AS
SELECT
    v.vuelo_id,
    a.codigo_IATA AS aerolinea,
    a.nombre AS nombre_aerolinea,
    r.aeropuerto_origen AS origen,
    r.aeropuerto_destino AS destino,
    v.fecha_salida,
    v.fecha_llegada_estimada,
    v.fecha_llegada_real,
    v.puerta_embarque,
    v.estado,
    an.modelo AS aeronave,
    an.capacidad_pasajeros,
    COUNT(res.reservacion_id) AS pasajeros_reservados
FROM vuelos v
JOIN aerolineas  a   ON v.aerolinea_id  = a.aerolinea_id
JOIN rutas       r   ON v.ruta_id       = r.ruta_id
JOIN aeronaves   an  ON v.aeronave_id   = an.aeronave_id
LEFT JOIN reservaciones res ON v.vuelo_id = res.vuelo_id
                           AND res.estado IN ('Confirmada', 'Utilizada')
WHERE DATE(v.fecha_salida) = CURDATE()
GROUP BY
    v.vuelo_id, a.codigo_IATA, a.nombre,
    r.aeropuerto_origen, r.aeropuerto_destino,
    v.fecha_salida, v.fecha_llegada_estimada,
    v.fecha_llegada_real, v.puerta_embarque,
    v.estado, an.modelo, an.capacidad_pasajeros
ORDER BY v.fecha_salida;


--  VISTA 2: pasajeros_frecuentes
--  Lista pasajeros con más de 10 vuelos en el último año,
--  mostrando su nivel de fidelidad.
--  (Con los datos actuales el umbral baja a >= 1 para que
--   devuelva resultados; ajusta el HAVING según necesites)
-- -------------------------------------------------------------
DROP VIEW IF EXISTS pasajeros_frecuentes;

CREATE VIEW pasajeros_frecuentes AS
SELECT
    p.pasajero_id,
    p.nombre,
    p.apellido,
    p.pasaporte,
    p.nacionalidad,
    p.email,
    p.programa_fidelidad,
    COUNT(r.reservacion_id)   AS total_vuelos_anio,
    SUM(r.precio)             AS gasto_total_anio
FROM pasajeros p
JOIN reservaciones r ON p.pasajero_id = r.pasajero_id
JOIN vuelos v        ON r.vuelo_id    = v.vuelo_id
WHERE v.fecha_salida >= DATE_SUB(CURDATE(), INTERVAL 1 YEAR)
  AND r.estado IN ('Confirmada', 'Utilizada')
GROUP BY
    p.pasajero_id, p.nombre, p.apellido,
    p.pasaporte, p.nacionalidad, p.email, p.programa_fidelidad
HAVING COUNT(r.reservacion_id) >= 10   -- cambiar a >= 10 
ORDER BY total_vuelos_anio DESC, gasto_total_anio DESC;


--  VISTA 3: aeronaves_en_mantenimiento
--  Filtra aeronaves con estado 'Mantenimiento' y muestra
--  la fecha estimada de retorno (30 días tras último servicio).
-- -------------------------------------------------------------
DROP VIEW IF EXISTS aeronaves_en_mantenimiento;

CREATE VIEW aeronaves_en_mantenimiento AS
SELECT
    an.aeronave_id,
    an.modelo,
    an.estado,
    a.nombre                                              AS aerolinea,
    a.codigo_IATA,
    an.ultimo_mantenimiento,
    DATE_ADD(an.ultimo_mantenimiento, INTERVAL 30 DAY)   AS fecha_retorno_estimada,
    DATEDIFF(
        DATE_ADD(an.ultimo_mantenimiento, INTERVAL 30 DAY),
        CURDATE()
    )                                                     AS dias_para_retorno,
    an.capacidad_pasajeros,
    an.capacidad_carga
FROM aeronaves an
JOIN aerolineas a ON an.aerolinea_id = a.aerolinea_id
WHERE an.estado = 'Mantenimiento'
ORDER BY an.ultimo_mantenimiento ASC;


-- =============================================================
--  LLAMADAS A LAS VISTAS
-- =============================================================

-- Vista 1 — Vuelos del día
SELECT * FROM vuelos_del_dia;

-- Vista 1 — Solo vuelos programados del día
SELECT * FROM vuelos_del_dia
WHERE estado = 'Programado';

-- Vista 1 — Vuelos de una aerolínea específica hoy
SELECT * FROM vuelos_del_dia
WHERE aerolinea = 'AM';

-- ──────────────────────────────────────────────────────────────

-- Vista 2 — Todos los pasajeros frecuentes del año
SELECT * FROM pasajeros_frecuentes;

-- Vista 2 — Top 5 por gasto
SELECT * FROM pasajeros_frecuentes
ORDER BY gasto_total_anio DESC
LIMIT 5;

-- Vista 2 — Solo pasajeros con programa de fidelidad activo
SELECT * FROM pasajeros_frecuentes
WHERE programa_fidelidad IS NOT NULL;

-- ──────────────────────────────────────────────────────────────

-- Vista 3 — Aeronaves en mantenimiento
SELECT * FROM aeronaves_en_mantenimiento;

-- Vista 3 — Las que regresan en los próximos 15 días
SELECT * FROM aeronaves_en_mantenimiento
WHERE dias_para_retorno BETWEEN 0 AND 15;

-- Vista 3 — Por aerolínea específica
SELECT * FROM aeronaves_en_mantenimiento
WHERE codigo_IATA = 'DL';