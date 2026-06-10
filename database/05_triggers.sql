USE aeropuerto_pf;
--  TRIGGERS

--  TRIGGER 1: trg_estado_aeronave_mantenimiento
--  Evento: Al cambiar ultimo_mantenimiento en la tabla Aeronaves.
--  Acción: Si la fecha es reciente, actualiza el estado a "Activo"; si está
-- vencido, a "Mantenimiento".
-- -------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_estado_aeronave_mantenimiento;
 
DELIMITER $$
CREATE TRIGGER trg_estado_aeronave_mantenimiento
BEFORE UPDATE ON aeronaves
FOR EACH ROW
BEGIN
    IF NEW.ultimo_mantenimiento IS NOT NULL
       AND NEW.ultimo_mantenimiento <> OLD.ultimo_mantenimiento THEN
 
        IF DATEDIFF(CURDATE(), NEW.ultimo_mantenimiento) <= 180 THEN
            SET NEW.estado = 'Activo';
        ELSE
            SET NEW.estado = 'Mantenimiento';
        END IF;
 
    END IF;
END$$
DELIMITER ;



--  TRIGGER 2: trg_notificacion_retraso
--  Al modificar fecha_llegada_real en Vuelos con diferencia >15
--  minutos.
-- Acción: Envía un correo electrónico a los pasajeros afectados (simulado
-- con un INSERT en una tabla Notificaciones)
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS notificaciones (
    notificacion_id INT PRIMARY KEY AUTO_INCREMENT,
    vuelo_id        INT          NOT NULL,
    pasajero_id     INT          NOT NULL,
    tipo            VARCHAR(30)  NOT NULL  DEFAULT 'Retraso',
    mensaje         TEXT,
    fecha_envio     TIMESTAMP    NOT NULL  DEFAULT (NOW()),
    INDEX idx_vuelo (vuelo_id),
    INDEX idx_pasajero (pasajero_id)
);

DROP TRIGGER IF EXISTS trg_notificacion_retraso;

DELIMITER $$
CREATE TRIGGER trg_notificacion_retraso
AFTER UPDATE ON vuelos
FOR EACH ROW
BEGIN
    DECLARE v_retraso_min INT;

    IF NEW.fecha_llegada_real IS NOT NULL
       AND (OLD.fecha_llegada_real IS NULL                        -- ← fix NULL
            OR NEW.fecha_llegada_real <> OLD.fecha_llegada_real)  -- ← o cambió
    THEN
        SET v_retraso_min = TIMESTAMPDIFF(
            MINUTE,
            NEW.fecha_llegada_estimada,
            NEW.fecha_llegada_real
        );

        IF v_retraso_min > 15 THEN
            INSERT INTO notificaciones (vuelo_id, pasajero_id, tipo, mensaje)
            SELECT
                NEW.vuelo_id,
                r.pasajero_id,
                'Retraso',
                CONCAT(
                    'Estimado ', p.nombre, ' ', p.apellido, ': ',
                    'su vuelo ', NEW.vuelo_id,
                    ' presenta un retraso de ', v_retraso_min, ' minutos. ',
                    'Nueva hora estimada de llegada: ',
                    DATE_FORMAT(NEW.fecha_llegada_real, '%d/%m/%Y %H:%i'), '.'
                )
            FROM reservaciones r
            JOIN pasajeros p ON r.pasajero_id = p.pasajero_id
            WHERE r.vuelo_id = NEW.vuelo_id
              AND r.estado IN ('Confirmada', 'En Espera', 'Utilizada'); -- ← incluir Utilizada
        END IF;
    END IF;
END$$
DELIMITER ;



--  TRIGGER 3: trg_actualizar_fidelidad
--  Evento : AFTER INSERT en reservaciones
--  Acción: Incrementa un contador de vuelos del pasajero y actualiza su
--  nivel (Ej: Plata → Oro).
--         1–4  vuelos  -> Bronce
--         5–9  vuelos  -> Plata
--         10–19 vuelos -> Oro
--         20+  vuelos  -> Diamante
-- -------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_actualizar_fidelidad;

DELIMITER $$
CREATE TRIGGER trg_actualizar_fidelidad
AFTER INSERT ON reservaciones
FOR EACH ROW
BEGIN
    DECLARE v_total_vuelos INT;
    DECLARE v_nuevo_nivel  VARCHAR(50);

    -- contar vuelos confirmados/utilizados del pasajero
    SELECT COUNT(*)
    INTO   v_total_vuelos
    FROM   reservaciones
    WHERE  pasajero_id = NEW.pasajero_id
      AND  estado IN ('Confirmada', 'Utilizada', 'En Espera');

    -- Determinar nivel
    SET v_nuevo_nivel = CASE
        WHEN v_total_vuelos >= 20 THEN 'Club Diamante'
        WHEN v_total_vuelos >= 10 THEN 'Club Oro'
        WHEN v_total_vuelos >=  5 THEN 'Club Plata'
        ELSE                           'Club Bronce'
    END;

    -- Actualizar pasajero
    UPDATE pasajeros
    SET    programa_fidelidad = v_nuevo_nivel
    WHERE  pasajero_id = NEW.pasajero_id;
END$$
DELIMITER ;
