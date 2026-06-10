use aeropuerto_pf;

-- Generacion de las tablas ===============================

CREATE TABLE `aerolineas` (
  `aerolinea_id` int PRIMARY KEY AUTO_INCREMENT,
  `nombre` varchar(100) NOT NULL COMMENT 'Nombre completo de aerolinea',
  `codigo_IATA` char(2) NOT NULL,
  `pais_origen` varchar(80) NOT NULL,
  `fecha_fundacion` date,
  `sitio_web` varchar(255)
);

CREATE TABLE `aeronaves` (
  `aeronave_id` int PRIMARY KEY AUTO_INCREMENT,
  `aerolinea_id` int NOT NULL,
  `modelo` varchar(80) NOT NULL,
  `capacidad_pasajeros` int NOT NULL,
  `capacidad_carga` decimal(10,2) NOT NULL COMMENT 'En kg',
  `fecha_fabricacion` date NOT NULL,
  `ultimo_mantenimiento` date,
  `estado` varchar(20) NOT NULL COMMENT 'Activo/Mantenimiento/Inactivo'
);

CREATE TABLE `rutas` (
  `ruta_id` int PRIMARY KEY AUTO_INCREMENT,
  `aeropuerto_origen` char(3) NOT NULL,
  `aeropuerto_destino` char(3) NOT NULL,
  `distancia_km` decimal(10,2) NOT NULL,
  `tiempo_estimado_min` int NOT NULL
);

CREATE TABLE `vuelos` (
  `vuelo_id` int PRIMARY KEY AUTO_INCREMENT,
  `aerolinea_id` int NOT NULL,
  `ruta_id` int NOT NULL,
  `aeronave_id` int NOT NULL,
  `fecha_salida` timestamp NOT NULL,
  `fecha_llegada_estimada` timestamp NOT NULL,
  `fecha_llegada_real` timestamp,
  `puerta_embarque` varchar(10),
  `estado` varchar(20) NOT NULL COMMENT 'Programado/En vuelo/ Aterrizado/ Cancelado/ Retrasadp'
);

CREATE TABLE `pasajeros` (
  `pasajero_id` int PRIMARY KEY AUTO_INCREMENT,
  `pasaporte` varchar(30) UNIQUE NOT NULL,
  `nombre` varchar(80) NOT NULL COMMENT 'Primer nombre',
  `apellido` varchar(80) NOT NULL COMMENT 'Apellido Completo',
  `fecha_nacimiento` date NOT NULL,
  `nacionalidad` varchar(80) NOT NULL,
  `telefono` varchar(20),
  `email` varchar(150) UNIQUE,
  `programa_fidelidad` varchar(50) COMMENT 'Nombre del programa'
);

CREATE TABLE `tripulacion` (
  `empleado_id` int PRIMARY KEY AUTO_INCREMENT,
  `aerolinea_id` int NOT NULL,
  `licencia` varchar(50) UNIQUE NOT NULL,
  `nombre` varchar(80) NOT NULL COMMENT 'Primer nombre',
  `apellido` varchar(80) NOT NULL COMMENT 'Apellido completo',
  `puesto` varchar(20) NOT NULL COMMENT 'Piloto/Copiloto/Azafata/Ingeniero/Jefe de Cabina',
  `fecha_contratacion` date NOT NULL,
  `horas_vuelo` decimal(8,2)
);

CREATE TABLE `reservaciones` (
  `reservacion_id` int PRIMARY KEY AUTO_INCREMENT,
  `vuelo_id` int NOT NULL,
  `pasajero_id` int NOT NULL,
  `clase` varchar(15) NOT NULL COMMENT 'Primera/Business/Turista/Premium',
  `asiento` varchar(5),
  `fecha_reservacion` timestamp NOT NULL DEFAULT (now()),
  `estado` varchar(15) NOT NULL COMMENT 'Confirmada/En Espera/Cancelada/Utilizada',
  `precio` decimal(10,2) NOT NULL,
  `metodo_pago` varchar(15) COMMENT 'Tarjeta, Efectivo, Transferencia'
);

CREATE TABLE `tripulacion_vuelo` (
  `vuelo_id` int NOT NULL,
  `empleado_id` int NOT NULL,
  `rol` varchar(80),
  PRIMARY KEY (`vuelo_id`, `empleado_id`)
);

-- Hacer las relaciones entre las tablas

ALTER TABLE `aeronaves` ADD FOREIGN KEY (`aerolinea_id`) REFERENCES `aerolineas` (`aerolinea_id`);

ALTER TABLE `vuelos` ADD FOREIGN KEY (`aerolinea_id`) REFERENCES `aerolineas` (`aerolinea_id`);

ALTER TABLE `vuelos` ADD FOREIGN KEY (`ruta_id`) REFERENCES `rutas` (`ruta_id`);

ALTER TABLE `vuelos` ADD FOREIGN KEY (`aeronave_id`) REFERENCES `aeronaves` (`aeronave_id`);

ALTER TABLE `tripulacion` ADD FOREIGN KEY (`aerolinea_id`) REFERENCES `aerolineas` (`aerolinea_id`);

ALTER TABLE `reservaciones` ADD FOREIGN KEY (`vuelo_id`) REFERENCES `vuelos` (`vuelo_id`);

ALTER TABLE `reservaciones` ADD FOREIGN KEY (`pasajero_id`) REFERENCES `pasajeros` (`pasajero_id`);

ALTER TABLE `tripulacion_vuelo` ADD FOREIGN KEY (`vuelo_id`) REFERENCES `vuelos` (`vuelo_id`);

ALTER TABLE `tripulacion_vuelo` ADD FOREIGN KEY (`empleado_id`) REFERENCES `tripulacion` (`empleado_id`);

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

show tables;
