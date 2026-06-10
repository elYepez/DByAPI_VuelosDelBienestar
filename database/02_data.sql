
--  AEROPUERTO * Vistas

USE aeropuerto_pf;

--  1 AEROLINEAS  sin FK primero

INSERT INTO aerolineas (nombre, codigo_IATA, pais_origen, fecha_fundacion, sitio_web) VALUES
('Aeromexico',                  'AM', 'México',        '1934-09-15', 'https://www.aeromexico.com'),
('American Airlines',           'AA', 'Estados Unidos', '1930-04-15', 'https://www.aa.com'),
('Delta Air Lines',             'DL', 'Estados Unidos', '1924-03-02', 'https://www.delta.com'),
('Iberia',                      'IB', 'España',         '1927-06-28', 'https://www.iberia.com'),
('Air France',                  'AF', 'Francia',        '1933-10-07', 'https://www.airfrance.com'),
('Lufthansa',                   'LH', 'Alemania',       '1953-01-06', 'https://www.lufthansa.com'),
('Emirates',                    'EK', 'Emiratos Árabes','1985-10-25', 'https://www.emirates.com'),
('Copa Airlines',               'CM', 'Panamá',         '1947-08-21', 'https://www.copaair.com'),
('Volaris',                     'Y4', 'México',         '2004-03-01', 'https://www.volaris.com'),
('United Airlines',             'UA', 'Estados Unidos', '1926-04-06', 'https://www.united.com');


--  2 RUTAS  sin FK primero

INSERT INTO rutas (aeropuerto_origen, aeropuerto_destino, distancia_km, tiempo_estimado_min) VALUES
('MEX', 'JFK', 3362.00, 315),
('MEX', 'LAX', 2570.00, 270),
('MEX', 'MAD', 9019.00, 660),
('MEX', 'CDG', 9411.00, 690),
('GDL', 'MEX',  440.00,  65),
('MEX', 'MIA', 2100.00, 225),
('MEX', 'ORD', 2836.00, 270),
('MEX', 'DFW', 1640.00, 165),
('MEX', 'PTY', 2160.00, 240),
('MEX', 'FRA', 9830.00, 720);


--  3 AERONAVES  FK -> aerolineas

INSERT INTO aeronaves (aerolinea_id, modelo, capacidad_pasajeros, capacidad_carga, fecha_fabricacion, ultimo_mantenimiento, estado) VALUES
(1,  'Boeing 737-800',    172, 18500.00, '2015-03-10', '2024-11-01', 'Activo'),
(1,  'Boeing 787-9',      274, 33000.00, '2018-07-22', '2025-01-15', 'Activo'),
(2,  'Boeing 777-300ER',  396, 47000.00, '2017-05-14', '2024-09-20', 'Activo'),
(2,  'Airbus A321',       187, 21000.00, '2019-11-03', '2025-02-10', 'Activo'),
(3,  'Boeing 767-400',    304, 38000.00, '2014-08-30', '2024-06-05', 'Mantenimiento'),
(4,  'Airbus A320neo',    180, 19500.00, '2020-02-18', '2025-03-01', 'Activo'),
(5,  'Airbus A350-900',   324, 41000.00, '2021-04-12', '2025-01-28', 'Activo'),
(6,  'Boeing 747-8',      410, 65000.00, '2016-09-07', '2024-12-15', 'Activo'),
(9,  'Airbus A320',       174, 19000.00, '2018-01-25', '2023-08-10', 'Mantenimiento'),
(10, 'Boeing 737 MAX 9',  178, 20000.00, '2022-06-30', '2025-04-20', 'Activo');
select * from aeronaves;


--  4 PASAJEROS  sin FK

INSERT INTO pasajeros (pasaporte, nombre, apellido, fecha_nacimiento, nacionalidad, telefono, email, programa_fidelidad) VALUES
('MX1234567', 'Carlos', 'Ramírez Torres', '1990-04-12', 'Mexicana', '5551234567', 'carlos.ramirez@email.com',  NULL),
('US9876543', 'Emily', 'Smith', '1985-08-23', 'Estadounidense', '3109876543', 'emily.johnson@email.com', NULL),
('ES5544332', 'Miguel', 'García López', '1978-11-05', 'Española','6155544332', 'miguel.garcia@email.com', NULL),
('FR2233441', 'Sophie', 'Dubois Martin', '1995-02-17', 'Francesa', '0612233441', 'sophie.dubois@email.com', NULL),
('DE6677889', 'Hans', 'Müller Schneider',  '1982-06-30', 'Alemana', '1706677889', 'hans.muller@email.com', NULL),
('MX7890123', 'Valentina', 'López Hernández', '1998-09-14', 'Mexicana', '3317890123', 'vale.lopez@email.com', NULL),
('US3344556', 'James', 'Brown', '1975-01-08', 'Estadounidense', '2133344556', 'james.williams@email.com', NULL),
('PA1122334', 'Ana', 'Morales Díaz', '1992-07-19', 'Panameña','5071122334', 'ana.morales@email.com', NULL),
('MX4455667', 'Roberto', 'Sánchez Martínez', '1988-03-25', 'Mexicana','5554455667', 'roberto.sanchez@email.com', NULL),
('GB8899001', 'Charlotte', 'Taylor Davies', '2000-12-01', 'Británica', '7778899001', 'charlotte.taylor@email.com',NULL);

update pasajeros 
SET programa_fidelidad = 'Plata'
where pasaporte = 'MX4455667';
select programa_fidelidad from pasajeros;

--  5 TRIPULACIoN  FK -> aerolineas

INSERT INTO tripulacion (aerolinea_id, licencia, nombre, apellido, puesto, fecha_contratacion, horas_vuelo) VALUES
(1,  'PIL-MX-00123', 'Alejandro', 'Vega Cruz',       'Piloto',         '2010-03-15', 8500.50),
(1,  'COP-MX-00456', 'Mariana',   'Flores Ruiz',     'Copiloto',       '2015-06-20', 4200.75),
(1,  'CAB-MX-00789', 'Sofía',     'Mendoza Peña',    'Azafata',        '2018-09-01', 2100.00),
(2,  'PIL-US-01001', 'Richard',   'Carter Holmes',   'Piloto',         '2008-01-10', 12400.25),
(2,  'COP-US-01002', 'Jennifer',  'Adams Moore',     'Copiloto',       '2012-05-18', 6800.00),
(3,  'PIL-US-02001', 'Michael',   'Thompson Davis',  'Piloto',         '2005-07-22', 15200.75),
(4,  'CAB-ES-03001', 'Laura',     'Navarro Jiménez', 'Jefe de Cabina', '2013-04-11', 5300.50),
(5,  'ING-FR-04001', 'Antoine',   'Bernard Leclerc', 'Ingeniero',      '2016-08-30', 3900.00),
(1,  'CAB-MX-00999', 'Diana',     'Reyes Castillo',  'Azafata',        '2020-02-14', 1500.25),
(9,  'PIL-MX-05001', 'Jorge',     'Herrera Blanco',  'Piloto',         '2017-11-03', 4700.00);


--  6 VUELOS  FK -> aerolineas, rutas, aeronaves
--     Fechas: pasadas (Aterrizado), hoy (En vuelo/Programado), futuras

INSERT INTO vuelos (aerolinea_id, ruta_id, aeronave_id, fecha_salida, fecha_llegada_estimada, fecha_llegada_real, puerta_embarque, estado) VALUES
(1,  1,  1,  '2025-06-01 06:00:00', '2025-06-01 11:15:00', '2025-06-01 11:10:00', 'A3',  'Aterrizado'),
(2,  3,  3,  '2025-06-02 14:30:00', '2025-06-03 08:30:00', '2025-06-03 08:45:00', 'B7',  'Aterrizado'),
(1,  5,  1,  '2025-06-04 08:00:00', '2025-06-04 09:05:00', '2025-06-04 09:00:00', 'C1',  'Aterrizado'),
(4,  3,  6,  '2025-06-05 22:00:00', '2025-06-06 14:00:00', '2025-06-06 14:20:00', 'D2',  'Aterrizado'),
(3,  7,  5,  '2026-06-06 07:45:00', '2026-06-06 12:15:00', NULL,                  'B4',  'En Vuelo'),
(1,  2,  2,  '2026-06-06 09:00:00', '2026-06-06 13:30:00', NULL,                  'A8',  'Programado'),
(9,  5,  9,  '2026-06-06 10:30:00', '2026-06-06 11:35:00', NULL,                  'E2',  'Programado'),
(5,  4,  7,  '2026-06-07 18:00:00', '2026-06-08 12:30:00', NULL,                  'F1',  'Programado'),
(10, 8,  10, '2026-06-08 06:15:00', '2026-06-08 08:00:00', NULL,                  'A12', 'Programado'),
(8,  9,  4,  '2026-06-09 13:00:00', '2026-06-09 17:00:00', NULL,                  'C5',  'Programado');

--  7 RESERVACIONES  FK -> vuelos, pasajeros

INSERT INTO reservaciones (vuelo_id, pasajero_id, clase, asiento, estado, precio, metodo_pago) VALUES
(1,  1,  'Business',  '3A',  'Utilizada',   8500.00, 'Tarjeta'),
(1,  2,  'Turista',   '22B', 'Utilizada',   3200.00, 'Tarjeta'),
(2,  3,  'Primera',   '1A',  'Utilizada',  15000.00, 'Transferencia'),
(2,  4,  'Turista',   '35C', 'Utilizada',   4100.00, 'Efectivo'),
(3,  5,  'Turista',   '18D', 'Utilizada',    950.00, 'Tarjeta'),
(5,  6,  'Business',  '5B',  'Confirmada',  9200.00, 'Tarjeta'),
(6,  7,  'Primera',   '2A',  'Confirmada', 18500.00, 'Transferencia'),
(7,  8,  'Turista',   '28F', 'Confirmada',  1200.00, 'Tarjeta'),
(8,  9,  'Premium',   '10C', 'En Espera',  11000.00, 'Tarjeta'),
(9,  10, 'Turista',   '40A', 'Confirmada',  2800.00, 'Efectivo');

--  8 TRIPULACION_VUELO  FK → vuelos, tripulacion

INSERT INTO tripulacion_vuelo (vuelo_id, empleado_id, rol) VALUES
(1,  1,  'Piloto comandante'),
(1,  2,  'Copiloto'),
(1,  3,  'Azafata principal'),
(2,  4,  'Piloto comandante'),
(2,  5,  'Copiloto'),
(3,  1,  'Piloto comandante'),
(3,  9,  'Azafata de cabina'),
(5,  6,  'Piloto comandante'),
(6,  1,  'Piloto comandante'),
(6,  2,  'Copiloto');

