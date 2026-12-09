-- definición de vistas

-- Vista_Pacientes_Internados_Actuales: muestra pacientes internados actualmente
CREATE OR REPLACE VIEW vista_pacientes_internados_actuales AS
SELECT
  p.nombre AS nombre_paciente,
  p.apellido AS apellido_paciente,
  p.dni AS documento,
  i.fecha_ingreso,
  c.nombre AS centro,
  b.nombre AS barrio
FROM internacion i
JOIN historiaclinica hc ON hc.id_historia_clinica = i.id_historia_clinica
JOIN paciente p ON p.dni = hc.paciente_dni
JOIN servicio s ON s.id_servicio = hc.id_servicio
JOIN centro c ON c.id_centro = s.id_centro
JOIN barrio b ON b.id_barrio = c.id_barrio
WHERE i.fecha_egreso IS NULL;

-- Vista_Oferta_Servicios_Centro: muestra los servicios ofrecidos por cada centro de salud, junto con su ubicación y tipo de servicio
CREATE OR REPLACE VIEW vista_oferta_servicios_centro AS
SELECT
  c.nombre AS centro,
  b.nombre AS barrio,
  ci.nombre AS ciudad,
  ts.nombre AS tipo_servicio
FROM centro c
JOIN servicio s ON s.id_centro = c.id_centro
JOIN tipo_servicio ts ON ts.id_tipo_servicio = s.id_tipo_servicio
JOIN barrio b ON b.id_barrio = c.id_barrio
JOIN ciudad ci ON ci.id_ciudad = b.id_ciudad;

-- Vista_Profesionales_Por_Servicio: muestra los profesionales asignados a cada servicio
CREATE OR REPLACE VIEW vista_profesionales_por_servicio AS
SELECT
    c.nombre AS centro,
    s.id_servicio,
    ts.nombre AS tipo_servicio,

    medico.nro_matricula AS matricula_medico_responsable,
    medico.nombre AS nombre_medico_responsable,
    medico.apellido AS apellido_medico_responsable,

    asignado.nro_matricula AS matricula_profesional_asignado,
    asignado.nombre AS nombre_profesional_asignado,
    asignado.apellido AS apellido_profesional_asignado,
    asignado.tipo_profesional,
    a.rol AS rol_asignacion,

    CASE
        WHEN a.nro_matricula IS NULL THEN 'Solo medico responsable'
        ELSE 'Profesional asignado'
    END AS tipo_vinculacion

FROM servicio s
JOIN centro c
    ON c.id_centro = s.id_centro
JOIN tipo_servicio ts
    ON ts.id_tipo_servicio = s.id_tipo_servicio
JOIN proveedor medico
    ON medico.nro_matricula = s.medico_a_cargo_matricula
LEFT JOIN asignacionservicio a
    ON a.id_servicio = s.id_servicio
   AND a.fecha_baja IS NULL
LEFT JOIN proveedor asignado
    ON asignado.nro_matricula = a.nro_matricula;