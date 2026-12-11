-- Consultas principales

-- ------------------------------------------------------------
-- Consulta A: Cantidad de pacientes con un diagnóstico determinado,
-- agrupados por ciudad.
-- La función recibe el diagnóstico como parámetro.
-- Cambiar 'Ansiedad' por el diagnóstico que se quiera consultar.
-- ------------------------------------------------------------
SELECT *
FROM fn_cantidad_pacientes_por_diagnostico('Ansiedad');


-- ------------------------------------------------------------
-- Consulta B: Centros que ofrecen un tipo de servicio y están
-- abiertos en el día y horario actuales.
-- La función verifica tanto el horario del centro como el servicio.
-- El parámetro corresponde a tipo_servicio.id_tipo_servicio.
-- En el poblado, el ID 11 corresponde a Kinesiología.
-- ------------------------------------------------------------
SELECT *
FROM fn_centros_abiertos_por_servicio(11);


-- ------------------------------------------------------------
-- Consulta C: Médico/s con mayor cantidad de pacientes distintos
-- atendidos en cada centro. La función contempla posibles empates.
-- ------------------------------------------------------------
SELECT *
FROM fn_medicos_con_mas_atenciones();


-- ------------------------------------------------------------
-- Consulta D: Centro/s con mayor cantidad de servicios en cada
-- barrio. La función contempla posibles empates e incluye centros
-- que no tengan servicios.
-- ------------------------------------------------------------
SELECT *
FROM fn_centros_con_mas_servicios();


-- ------------------------------------------------------------
-- Consulta E: Diez pacientes con mayor cantidad de ingresos a
-- centros de salud durante el último mes.
-- Se consideran los ingresos registrados en internacion.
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
-- Consulta F: Cantidad de pacientes actualmente internados que
-- tuvieron menos de cinco atenciones en los últimos seis meses.
-- Se considera internación activa aquella sin fecha de egreso.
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

