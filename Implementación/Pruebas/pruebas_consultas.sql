
-- ============================================================
-- PRUEBAS FUNCIONALES: CONSULTAS PRINCIPALES
-- Proyecto: Centro de Salud - Bases de Datos 2026
--
-- Requisitos:
--   1. Ejecutar 00_tablas.sql
--   2. Ejecutar 01_triggers.sql
--   3. Ejecutar 03_funciones_procedimientos.sql
--   4. Ejecutar 04_poblado.sql
--
-- Estas pruebas ejecutan las seis consultas principales sobre
-- los datos cargados.
--
-- IMPORTANTE:
--   - Las consultas A, B, C y D prueban las funciones creadas.
--   - La consulta B depende del día y horario de ejecución.
--   - Las consultas no modifican los datos.
-- ============================================================


-- ------------------------------------------------------------
-- CONSULTA A: Pacientes con un diagnóstico determinado por ciudad
-- Función: fn_cantidad_pacientes_por_diagnostico
--
-- Esperado: cantidad de pacientes distintos por ciudad para
-- el diagnóstico indicado.
-- ------------------------------------------------------------

SELECT *
FROM fn_cantidad_pacientes_por_diagnostico('Ansiedad');


-- ------------------------------------------------------------
-- CONSULTA B: Centros abiertos para un tipo de servicio
-- Función: fn_centros_abiertos_por_servicio
--
-- Esperado: centros que ofrecen el tipo de servicio indicado
-- y cuyo centro y servicio están abiertos en el momento
-- de ejecución.
--
-- En el poblado, el ID 11 corresponde a Kinesiología.
-- El resultado depende del día, la hora y la zona horaria
-- configurada en la sesión.
-- ------------------------------------------------------------

SELECT *
FROM fn_centros_abiertos_por_servicio(11);


-- ------------------------------------------------------------
-- CONSULTA C: Médico con más pacientes atendidos en cada centro
-- Función: fn_medicos_con_mas_atenciones
--
-- Esperado: médico/s con mayor cantidad de pacientes distintos
-- atendidos en cada centro. Se conservan los empates.
-- ------------------------------------------------------------

SELECT *
FROM fn_medicos_con_mas_atenciones();


-- ------------------------------------------------------------
-- CONSULTA D: Centro con mayor cantidad de servicios por barrio
-- Función: fn_centros_con_mas_servicios
--
-- Esperado: centro/s con mayor cantidad de servicios en cada
-- barrio. Se conservan los empates y se incluyen centros
-- que no tengan servicios.
-- ------------------------------------------------------------

SELECT *
FROM fn_centros_con_mas_servicios();


-- ------------------------------------------------------------
-- CONSULTA E: Diez pacientes con más ingresos durante el último mes
--
-- Esperado: hasta diez pacientes, ordenados por cantidad de
-- internaciones en forma descendente.
-- ------------------------------------------------------------

SELECT
    p.dni,
    p.nombre,
    p.apellido,
    COUNT(i.id_internacion) AS cantidad_ingresos
FROM paciente p
JOIN historiaclinica hc
    ON hc.paciente_dni = p.dni
JOIN internacion i
    ON i.id_historia_clinica = hc.id_historia_clinica
WHERE i.fecha_ingreso >= CURRENT_DATE - INTERVAL '1 month'
  AND i.fecha_ingreso <= CURRENT_DATE
GROUP BY
    p.dni,
    p.nombre,
    p.apellido
ORDER BY
    cantidad_ingresos DESC,
    p.apellido,
    p.nombre
LIMIT 10;


-- ------------------------------------------------------------
-- CONSULTA F: Pacientes actualmente internados con menos de cinco
-- atenciones en los últimos seis meses.
--
-- Esperado: un único valor con la cantidad total de pacientes.
-- Se cuentan todas las historias clínicas recientes de cada
-- paciente internado actualmente, no solo la historia asociada
-- a su internación.
-- ------------------------------------------------------------

WITH pacientes_internados AS (
    SELECT DISTINCT
        hc.paciente_dni AS dni
    FROM internacion i
    JOIN historiaclinica hc
        ON hc.id_historia_clinica = i.id_historia_clinica
    WHERE i.fecha_egreso IS NULL
),
atenciones_por_paciente AS (
    SELECT
        pin.dni,
        COUNT(hc.id_historia_clinica) AS cantidad_atenciones
    FROM pacientes_internados pin
    LEFT JOIN historiaclinica hc
        ON hc.paciente_dni = pin.dni
       AND hc.dia_visita >= CURRENT_DATE - INTERVAL '6 months'
       AND hc.dia_visita <= CURRENT_DATE
    GROUP BY pin.dni
)
SELECT COUNT(*) AS total_pacientes
FROM atenciones_por_paciente
WHERE cantidad_atenciones < 5;
