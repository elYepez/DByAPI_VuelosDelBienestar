
USE aeropuerto_pf;
--  TRANSACCION 1: Proceso completo de reservación
-- =============================================================
DROP PROCEDURE IF EXISTS sp_proceso_reservacion;

DELIMITER //
CREATE PROCEDURE sp_proceso_reservacion(
    IN  p_vuelo_id       INT,
    IN  p_pasajero_id    INT,
    IN  p_clase          VARCHAR(15),
    IN  p_asiento        VARCHAR(5),
    IN  p_precio         DECIMAL(10,2),
    IN  p_metodo_pago    VARCHAR(15),
    OUT p_reservacion_id INT,
    OUT p_mensaje        VARCHAR(255)
)
BEGIN
    DECLARE v_capacidad        INT;
    DECLARE v_reservas_activas INT;
    DECLARE v_asiento_ocupado  INT;
    DECLARE v_vuelo_estado     VARCHAR(20);
    DECLARE v_pasajero_existe  INT;
    DECLARE v_ya_reservado     INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_reservacion_id = -1;
        SET p_mensaje = 'Error inesperado: ROLLBACK ejecutado.';
    END;

    START TRANSACTION;

    SELECT an.capacidad_pasajeros, v.estado
    INTO   v_capacidad, v_vuelo_estado
    FROM   vuelos v
    JOIN   aeronaves an ON v.aeronave_id = an.aeronave_id
    WHERE  v.vuelo_id = p_vuelo_id
    FOR UPDATE;

    IF v_capacidad IS NULL THEN
        ROLLBACK;
        SET p_reservacion_id = -1;
        SET p_mensaje = 'Error: vuelo_id no existe.';
    ELSEIF v_vuelo_estado NOT IN ('Programado', 'En Vuelo') THEN
        ROLLBACK;
        SET p_reservacion_id = -1;
        SET p_mensaje = 'Error: vuelo no acepta reservaciones.';
    ELSE
        SELECT COUNT(*) INTO v_pasajero_existe
        FROM   pasajeros
        WHERE  pasajero_id = p_pasajero_id;

        IF v_pasajero_existe = 0 THEN
            ROLLBACK;
            SET p_reservacion_id = -1;
            SET p_mensaje = 'Error: pasajero_id no existe.';
        ELSE
            SELECT COUNT(*) INTO v_ya_reservado
            FROM   reservaciones
            WHERE  vuelo_id    = p_vuelo_id
              AND  pasajero_id = p_pasajero_id
              AND  estado NOT IN ('Cancelada');

            IF v_ya_reservado > 0 THEN
                ROLLBACK;
                SET p_reservacion_id = -1;
                SET p_mensaje = 'Error: pasajero ya tiene reservacion en este vuelo.';
            ELSE
                SELECT COUNT(*) INTO v_reservas_activas
                FROM   reservaciones
                WHERE  vuelo_id = p_vuelo_id
                  AND  estado   IN ('Confirmada', 'En Espera', 'Utilizada');

                IF v_reservas_activas >= v_capacidad THEN
                    ROLLBACK;
                    SET p_reservacion_id = -1;
                    SET p_mensaje = 'Error: vuelo sin disponibilidad.';
                ELSE
                    SET v_asiento_ocupado = 0;
                    IF p_asiento IS NOT NULL AND p_asiento != '' THEN
                        SELECT COUNT(*) INTO v_asiento_ocupado
                        FROM   reservaciones
                        WHERE  vuelo_id = p_vuelo_id
                          AND  asiento  = p_asiento
                          AND  estado   NOT IN ('Cancelada');
                    END IF;

                    IF v_asiento_ocupado > 0 THEN
                        ROLLBACK;
                        SET p_reservacion_id = -1;
                        SET p_mensaje = 'Error: asiento ya ocupado.';
                    ELSE
                        INSERT INTO reservaciones (vuelo_id, pasajero_id, clase, asiento, estado, precio, metodo_pago)
                        VALUES (p_vuelo_id, p_pasajero_id, p_clase, p_asiento, 'Confirmada', p_precio, p_metodo_pago);

                        SET p_reservacion_id = LAST_INSERT_ID();
                        COMMIT;
                        SET p_mensaje = 'OK: Reservacion creada exitosamente.';
                    END IF;
                END IF;
            END IF;
        END IF;
    END IF;
END//
DELIMITER ;


-- =============================================================
--  TRANSACCIÓN 2: Check-in de pasajero individual
-- =============================================================
DROP PROCEDURE IF EXISTS sp_checkin_pasajero;

DELIMITER //
CREATE PROCEDURE sp_checkin_pasajero(
    IN  p_reservacion_id INT,
    IN  p_pasaporte      VARCHAR(30),
    OUT p_mensaje        VARCHAR(255)
)
BEGIN
    DECLARE v_vuelo_id      INT;
    DECLARE v_pasajero_id   INT;
    DECLARE v_estado_res    VARCHAR(15);
    DECLARE v_estado_vuelo  VARCHAR(20);
    DECLARE v_pasaporte_db  VARCHAR(30);
    DECLARE v_duracion_h    DECIMAL(8,2);
    DECLARE v_piloto_id     INT;
    DECLARE v_asiento       VARCHAR(5);
    DECLARE v_fila          INT;
    DECLARE v_letra         VARCHAR(1);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_mensaje = 'Error inesperado: ROLLBACK ejecutado.';
    END;

    START TRANSACTION;

    SELECT r.vuelo_id, r.pasajero_id, r.estado, r.asiento, p.pasaporte
    INTO   v_vuelo_id, v_pasajero_id, v_estado_res, v_asiento, v_pasaporte_db
    FROM   reservaciones r
    JOIN   pasajeros p ON r.pasajero_id = p.pasajero_id
    WHERE  r.reservacion_id = p_reservacion_id
    FOR UPDATE;

    IF v_vuelo_id IS NULL THEN
        ROLLBACK;
        SET p_mensaje = 'Error: reservacion_id no existe.';
    ELSEIF v_estado_res NOT IN ('Confirmada', 'En Espera') THEN
        ROLLBACK;
        SET p_mensaje = 'Error: reservacion no esta activa para check-in.';
    ELSEIF v_pasaporte_db != p_pasaporte THEN
        ROLLBACK;
        SET p_mensaje = 'Error: el pasaporte no coincide.';
    ELSE
        SELECT estado INTO v_estado_vuelo
        FROM   vuelos
        WHERE  vuelo_id = v_vuelo_id
        FOR UPDATE;

        IF v_estado_vuelo IN ('Cancelado', 'Aterrizado') THEN
            ROLLBACK;
            SET p_mensaje = 'Error: el vuelo no permite check-in.';
        ELSE
            IF v_asiento IS NULL OR v_asiento = '' THEN
                SET v_fila  = FLOOR(10 + RAND() * 30);
                SET v_letra = ELT(FLOOR(1 + RAND() * 6), 'A','B','C','D','E','F');
                SET v_asiento = CONCAT(v_fila, v_letra);
            END IF;

            UPDATE reservaciones
            SET    estado  = 'Utilizada',
                   asiento = v_asiento
            WHERE  reservacion_id = p_reservacion_id;

            SELECT tv.empleado_id INTO v_piloto_id
            FROM   tripulacion_vuelo tv
            JOIN   tripulacion t ON tv.empleado_id = t.empleado_id
            WHERE  tv.vuelo_id = v_vuelo_id
              AND  t.puesto    = 'Piloto'
            LIMIT 1;

            IF v_piloto_id IS NOT NULL THEN
                SELECT ROUND(TIMESTAMPDIFF(MINUTE, fecha_salida, fecha_llegada_estimada) / 60.0, 2)
                INTO   v_duracion_h
                FROM   vuelos
                WHERE  vuelo_id = v_vuelo_id;

                UPDATE tripulacion
                SET    horas_vuelo = COALESCE(horas_vuelo, 0) + v_duracion_h
                WHERE  empleado_id = v_piloto_id;
            END IF;

            COMMIT;
            SET p_mensaje = CONCAT('OK: Check-in exitoso | Asiento: ', v_asiento, ' | Estado: Utilizada.');
        END IF;
    END IF;
END//
DELIMITER ;
