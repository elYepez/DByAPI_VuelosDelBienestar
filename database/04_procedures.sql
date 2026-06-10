
USE aeropuerto_pf;

--  STORED PROCEDURES
-- =============================================================
--  SP 1: sp_asignar_tripulacion
--  Descripción: Automatiza la asignación equilibrada de pilotos y azafatas
--  según horas de vuelo acumuladas y disponibilidad.
--
--  Parámetros: fecha_vuelo, ruta_id.
--
--  Ejemplo: Evita que un piloto exceda el límite de horas laborales
-- -------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_asignar_tripulacion;

DELIMITER $$
CREATE PROCEDURE sp_asignar_tripulacion(IN p_vuelo_id INT)
BEGIN
    DECLARE v_aerolinea_id   INT;
    DECLARE v_fecha_salida   TIMESTAMP;
    DECLARE v_fecha_llegada  TIMESTAMP;
    DECLARE v_piloto_id      INT DEFAULT NULL;
    DECLARE v_copiloto_id    INT DEFAULT NULL;
    DECLARE v_azafata_id     INT DEFAULT NULL;
    DECLARE v_asignados      INT DEFAULT 0;

    -- datos del vuelo
    SELECT aerolinea_id, fecha_salida, fecha_llegada_estimada
    INTO   v_aerolinea_id, v_fecha_salida, v_fecha_llegada
    FROM   vuelos
    WHERE  vuelo_id = p_vuelo_id;

    IF v_aerolinea_id IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: vuelo_id no existe.';
    END IF;

    -- piloto con menos horas disponible y que no este en vuelo
    SELECT t.empleado_id INTO v_piloto_id
    FROM   tripulacion t
    WHERE  t.aerolinea_id = v_aerolinea_id
      AND  t.puesto = 'Piloto'
      AND  t.empleado_id NOT IN (
               SELECT tv.empleado_id
               FROM   tripulacion_vuelo tv
               JOIN   vuelos v ON tv.vuelo_id = v.vuelo_id
               WHERE  v.vuelo_id != p_vuelo_id
                 AND  v.fecha_salida          < v_fecha_llegada
                 AND  v.fecha_llegada_estimada > v_fecha_salida
           )
      AND  t.empleado_id NOT IN (
               SELECT empleado_id FROM tripulacion_vuelo WHERE vuelo_id = p_vuelo_id
           )
    ORDER BY t.horas_vuelo ASC
    LIMIT 1;

    -- copiloto con menos horas disponibles y no ocupado
    SELECT t.empleado_id INTO v_copiloto_id
    FROM   tripulacion t
    WHERE  t.aerolinea_id = v_aerolinea_id
      AND  t.puesto = 'Copiloto'
      AND  t.empleado_id NOT IN (
               SELECT tv.empleado_id
               FROM   tripulacion_vuelo tv
               JOIN   vuelos v ON tv.vuelo_id = v.vuelo_id
               WHERE  v.vuelo_id != p_vuelo_id
                 AND  v.fecha_salida          < v_fecha_llegada
                 AND  v.fecha_llegada_estimada > v_fecha_salida
           )
      AND  t.empleado_id NOT IN (
               SELECT empleado_id FROM tripulacion_vuelo WHERE vuelo_id = p_vuelo_id
           )
    ORDER BY t.horas_vuelo ASC
    LIMIT 1;

    -- Azafata con menos horas disponible y no ocupada
    SELECT t.empleado_id INTO v_azafata_id
    FROM   tripulacion t
    WHERE  t.aerolinea_id = v_aerolinea_id
      AND  t.puesto = 'Azafata'
      AND  t.empleado_id NOT IN (
               SELECT tv.empleado_id
               FROM   tripulacion_vuelo tv
               JOIN   vuelos v ON tv.vuelo_id = v.vuelo_id
               WHERE  v.vuelo_id != p_vuelo_id
                 AND  v.fecha_salida          < v_fecha_llegada
                 AND  v.fecha_llegada_estimada > v_fecha_salida
           )
      AND  t.empleado_id NOT IN (
               SELECT empleado_id FROM tripulacion_vuelo WHERE vuelo_id = p_vuelo_id
           )
    ORDER BY t.horas_vuelo ASC
    LIMIT 1;

    -- asignaciones encontradas
    IF v_piloto_id IS NOT NULL THEN
        INSERT IGNORE INTO tripulacion_vuelo (vuelo_id, empleado_id, rol)
        VALUES (p_vuelo_id, v_piloto_id, 'Piloto comandante');
        SET v_asignados = v_asignados + 1;
    END IF;

    IF v_copiloto_id IS NOT NULL THEN
        INSERT IGNORE INTO tripulacion_vuelo (vuelo_id, empleado_id, rol)
        VALUES (p_vuelo_id, v_copiloto_id, 'Copiloto de vuelo');
        SET v_asignados = v_asignados + 1;
    END IF;

    IF v_azafata_id IS NOT NULL THEN
        INSERT IGNORE INTO tripulacion_vuelo (vuelo_id, empleado_id, rol)
        VALUES (p_vuelo_id, v_azafata_id, 'Azafata principal');
        SET v_asignados = v_asignados + 1;
    END IF;

    -- Resultado
    SELECT
        p_vuelo_id AS vuelo_id,
        v_asignados AS roles_asignados,
        COALESCE(v_piloto_id,-1) AS piloto_asignado,  -- COALECE (opcion, por defecto)
        COALESCE(v_copiloto_id,-1) AS copiloto_asignado,
        COALESCE(v_azafata_id, -1) AS azafata_asignada,
        CASE WHEN v_asignados = 3
             THEN 'Tripulación completa asignada correctamente.'
             ELSE CONCAT('Advertencia: solo ', v_asignados, ' de 3 roles cubiertos.')
        END                             AS mensaje;
END$$
DELIMITER ;



--  SP 2: sp_checkin_automatico    REVISAR -----------------------------------------------------------------
--  Descripción: Realiza el check-in de pasajeros 24 horas antes del vuelo,
--  asignando asientos aleatorios en la clase correspondiente.
--  Parámetros: vuelo_id.
--  Ejemplo: Actualiza el estado de la reservación a "Confirmada".
-- -------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_checkin_automatico;

DELIMITER $$
CREATE PROCEDURE sp_checkin_automatico(IN p_vuelo_id INT)
BEGIN
    DECLARE v_fecha_salida    TIMESTAMP;
    DECLARE v_capacidad       INT;
    DECLARE v_procesados      INT DEFAULT 0;
    DECLARE v_res_id          INT;
    DECLARE v_clase           VARCHAR(15);
    DECLARE v_asiento_actual  VARCHAR(5);
    DECLARE v_nuevo_asiento   VARCHAR(5);
    DECLARE v_fila            INT;
    DECLARE v_letra           VARCHAR(1);
    DECLARE done              INT DEFAULT 0;

	-- usamos un for
    DECLARE cur_reservaciones CURSOR FOR
        SELECT r.reservacion_id, r.clase, r.asiento
        FROM   reservaciones r
        WHERE  r.vuelo_id = p_vuelo_id
		AND  r.estado   = 'Confirmada';

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = 1;
	-- fin de for
    
    -- ver que el vuelo exista y esté dentro de las 24 horas
    SELECT v.fecha_salida, an.capacidad_pasajeros
    INTO   v_fecha_salida, v_capacidad
    FROM   vuelos v
    JOIN   aeronaves an ON v.aeronave_id = an.aeronave_id
    WHERE  v.vuelo_id = p_vuelo_id;

    IF v_fecha_salida IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: vuelo_id no existe.';
    END IF;

    IF TIMESTAMPDIFF(HOUR, NOW(), v_fecha_salida) > 24 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Check-in no disponible: faltan más de 24 h para el vuelo.';
    END IF;

    -- recorrer reservaciones confirmadas
    OPEN cur_reservaciones;
    read_loop: LOOP
        FETCH cur_reservaciones INTO v_res_id, v_clase, v_asiento_actual;
        IF done THEN 
			LEAVE read_loop; 
		END IF;

        -- Asignar asiento aleatorio si no tiene
        IF v_asiento_actual IS NULL OR v_asiento_actual = '' THEN
            SET v_fila  = FLOOR(1 + RAND() * FLOOR(v_capacidad / 6));
            SET v_letra = ELT(FLOOR(1 + RAND() * 6), 'A','B','C','D','E','F');
            SET v_nuevo_asiento = CONCAT(v_fila, v_letra);
        ELSE
            SET v_nuevo_asiento = v_asiento_actual;
        END IF;

        UPDATE reservaciones
        SET    estado  = 'Confirmada',   -- confirmamos y asignamos asiento
               asiento = v_nuevo_asiento
        WHERE  reservacion_id = v_res_id;

        SET v_procesados = v_procesados + 1;
    END LOOP;
    CLOSE cur_reservaciones;

    SELECT
        p_vuelo_id   AS vuelo_id,
        v_procesados AS reservaciones_procesadas,
        CONCAT('Check-in completado para ', v_procesados, ' pasajeros.') AS mensaje;
END$$
DELIMITER ;


--  SP 3: sp_estadisticas_puntualidad
--  Descripción: Genera un reporte mensual de retrasos por aerolínea,
--  incluyendo causas comunes (clima, mantenimiento, etc.).
--  Salida: Porcentaje de vuelos on-time vs. retrasados
-- -------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_estadisticas_puntualidad;

DELIMITER $$
CREATE PROCEDURE sp_estadisticas_puntualidad(IN p_anio INT, IN p_mes INT)
BEGIN
    SELECT
        a.nombre AS aerolinea,
        a.codigo_IATA,
        COUNT(v.vuelo_id) AS total_vuelos,
        SUM(v.estado = 'Aterrizado') AS aterrizados,
        SUM(v.estado = 'Retrasado') AS retrasados,
        SUM(v.estado = 'Cancelado') AS cancelados,
        SUM(v.estado = 'En Vuelo') AS en_vuelo,
        ROUND(
            SUM(v.estado = 'Aterrizado') * 100.0 / COUNT(v.vuelo_id), 2
        ) AS pct_on_time,
        ROUND(
            SUM(v.estado = 'Retrasado') * 100.0 / COUNT(v.vuelo_id), 2
        )  AS pct_retrasados,
        ROUND(
            AVG(
                CASE
                    WHEN v.fecha_llegada_real IS NOT NULL
                     AND v.fecha_llegada_real > v.fecha_llegada_estimada
                    THEN TIMESTAMPDIFF(MINUTE, v.fecha_llegada_estimada, v.fecha_llegada_real)
                    ELSE 0
                END
            ), 2
        ) AS retraso_promedio_min
    FROM   vuelos v
    JOIN   aerolineas a ON v.aerolinea_id = a.aerolinea_id
    WHERE  YEAR(v.fecha_salida)  = p_anio
      AND  MONTH(v.fecha_salida) = p_mes
    GROUP BY a.aerolinea_id, a.nombre, a.codigo_IATA
    ORDER BY pct_on_time DESC;
END$$
DELIMITER ;
