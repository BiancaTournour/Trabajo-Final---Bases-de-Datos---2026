-- Definición de funciones y procedimientos

-- ------------------------------------------------------------
-- 1. FN_Centros_Abiertos_Por_Servicio
-- Devuelve los centros que ofrecen el tipo de servicio solicitado
-- y cuyo centro y servicio se encuentran abiertos en este momento.
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_centros_abiertos_por_servicio(
    p_id_tipo_servicio INTEGER
)
RETURNS TABLE (centro VARCHAR(50))
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_dia_actual dias;
    v_hora_actual TIME;
BEGIN
    -- El orden del ENUM dias coincide con EXTRACT(ISODOW):
    -- 1 = Lunes, ..., 7 = Domingo.
    v_dia_actual := (enum_range(NULL::dias))[EXTRACT(ISODOW FROM CURRENT_DATE)::INTEGER];
    v_hora_actual := CURRENT_TIME;

    RETURN QUERY
    SELECT DISTINCT c.nombre
    FROM centro c
    JOIN servicio s
        ON s.id_centro = c.id_centro
    JOIN horarioservicio hs
        ON hs.id_servicio = s.id_servicio
    JOIN horariocentro hc
        ON hc.id_centro = c.id_centro
    WHERE s.id_tipo_servicio = p_id_tipo_servicio
      AND hs.dia = v_dia_actual
      AND hc.dia = v_dia_actual
      AND v_hora_actual >= hs.horario_apertura
      AND v_hora_actual < hs.horario_cierre
      AND v_hora_actual >= hc.horario_apertura
      AND v_hora_actual < hc.horario_cierre
    ORDER BY c.nombre;
END;
$$;


-- ------------------------------------------------------------
-- 2. FN_Cantidad_Pacientes_Por_Diagnostico
-- Devuelve la cantidad de pacientes distintos por ciudad para
-- el diagnóstico recibido como parámetro.
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_cantidad_pacientes_por_diagnostico(
    p_diagnostico TEXT
)
RETURNS TABLE (
    ciudad VARCHAR(45),
    cantidad_pacientes BIGINT
)
LANGUAGE SQL
AS $$
    SELECT
        ci.nombre,
        COUNT(DISTINCT p.dni)
    FROM historiaclinica hc
    JOIN paciente p
        ON p.dni = hc.paciente_dni
    JOIN barrio b
        ON b.id_barrio = p.id_barrio
    JOIN ciudad ci
        ON ci.id_ciudad = b.id_ciudad
    WHERE hc.diagnostico = p_diagnostico
    GROUP BY ci.id_ciudad, ci.nombre
    ORDER BY ci.nombre;
$$;


-- ------------------------------------------------------------
-- 3. FN_Medicos_Con_Mas_Atenciones
-- Devuelve el/los médicos con mayor cantidad de pacientes
-- distintos atendidos en cada centro. Conserva los empates.
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_medicos_con_mas_atenciones()
RETURNS TABLE (
    barrio VARCHAR(45),
    centro VARCHAR(50),
    medico TEXT,
    cantidad_pacientes BIGINT
)
LANGUAGE SQL
AS $$
    WITH pacientes_por_medico AS (
        SELECT
            c.id_centro,
            b.nombre AS nombre_barrio,
            c.nombre AS nombre_centro,
            p.nombre || ' ' || p.apellido AS nombre_medico,
            p.nro_matricula,
            COUNT(DISTINCT hc.paciente_dni) AS total_pacientes
        FROM historiaclinica hc
        JOIN proveedor p
            ON p.nro_matricula = hc.medico_matricula
        JOIN servicio s
            ON s.id_servicio = hc.id_servicio
        JOIN centro c
            ON c.id_centro = s.id_centro
        JOIN barrio b
            ON b.id_barrio = c.id_barrio
        WHERE p.tipo_profesional = 'Medico'
        GROUP BY
            c.id_centro,
            b.nombre,
            c.nombre,
            p.nombre,
            p.apellido,
            p.nro_matricula
    ),
    ranking_medicos AS (
        SELECT
            *,
            RANK() OVER (
                PARTITION BY id_centro
                ORDER BY total_pacientes DESC
            ) AS posicion
        FROM pacientes_por_medico
    )
    SELECT
        nombre_barrio,
        nombre_centro,
        nombre_medico,
        total_pacientes
    FROM ranking_medicos
    WHERE posicion = 1
    ORDER BY nombre_barrio, nombre_centro, nombre_medico;
$$;


-- ------------------------------------------------------------
-- 4. FN_Centros_Con_Mas_Servicios
-- Devuelve el/los centros con mayor cantidad de servicios por
-- barrio. Conserva los empates e incluye centros sin servicios.
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_centros_con_mas_servicios()
RETURNS TABLE (
    barrio VARCHAR(45),
    centro VARCHAR(50),
    cantidad_servicios BIGINT
)
LANGUAGE SQL
AS $$
    WITH servicios_por_centro AS (
        SELECT
            b.id_barrio,
            b.nombre AS nombre_barrio,
            c.id_centro,
            c.nombre AS nombre_centro,
            COUNT(s.id_servicio) AS total_servicios
        FROM centro c
        JOIN barrio b
            ON b.id_barrio = c.id_barrio
        LEFT JOIN servicio s
            ON s.id_centro = c.id_centro
        GROUP BY
            b.id_barrio,
            b.nombre,
            c.id_centro,
            c.nombre
    ),
    maximos_por_barrio AS (
        SELECT
            id_barrio,
            MAX(total_servicios) AS max_servicios
        FROM servicios_por_centro
        GROUP BY id_barrio
    )
    SELECT
        sc.nombre_barrio,
        sc.nombre_centro,
        sc.total_servicios
    FROM servicios_por_centro sc
    JOIN maximos_por_barrio mb
        ON mb.id_barrio = sc.id_barrio
       AND mb.max_servicios = sc.total_servicios
    ORDER BY sc.nombre_barrio, sc.nombre_centro;
$$;


-- ------------------------------------------------------------
-- 5. SP_Registrar_Alta_Paciente
-- Registra la fecha de egreso de una internación activa.
-- ------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_registrar_alta_paciente(
    p_id_internacion INTEGER,
    p_fecha_egreso DATE
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_fecha_ingreso DATE;
    v_fecha_egreso_actual DATE;
BEGIN
    IF p_fecha_egreso IS NULL THEN
        RAISE EXCEPTION 'La fecha de egreso es obligatoria.';
    END IF;

    -- Bloquea la internación para evitar que dos operaciones
    -- registren simultáneamente el alta del mismo ingreso.
    SELECT i.fecha_ingreso, i.fecha_egreso
    INTO v_fecha_ingreso, v_fecha_egreso_actual
    FROM internacion i
    WHERE i.id_internacion = p_id_internacion
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'La internación % no existe.', p_id_internacion;
    END IF;

    IF v_fecha_egreso_actual IS NOT NULL THEN
        RAISE EXCEPTION 'La internación % ya tiene un alta registrada (%).',
            p_id_internacion, v_fecha_egreso_actual;
    END IF;

    IF p_fecha_egreso < v_fecha_ingreso THEN
        RAISE EXCEPTION 'La fecha de egreso (%) no puede ser anterior a la fecha de ingreso (%).',
            p_fecha_egreso, v_fecha_ingreso;
    END IF;

    IF p_fecha_egreso > CURRENT_DATE THEN
        RAISE EXCEPTION 'La fecha de egreso no puede ser futura.';
    END IF;

    UPDATE internacion
    SET fecha_egreso = p_fecha_egreso
    WHERE id_internacion = p_id_internacion;
END;
$$;


-- ------------------------------------------------------------
-- 6. SP_Registrar_Atencion_Paciente
-- Registra una visita en la historia clínica.
-- El trigger historia_clinica_medico_valido comprueba que el
-- profesional sea médico y esté habilitado para ese servicio.
-- ------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_registrar_atencion_paciente(
    p_id_historia_clinica INTEGER,
    p_dia_visita DATE,
    p_diagnostico TEXT,
    p_tratamiento TEXT,
    p_paciente_dni INTEGER,
    p_id_servicio INTEGER,
    p_medico_matricula INTEGER
)
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_dia_visita IS NULL THEN
        RAISE EXCEPTION 'La fecha de visita es obligatoria.';
    END IF;

    IF p_dia_visita > CURRENT_DATE THEN
        RAISE EXCEPTION 'La fecha de visita no puede ser futura.';
    END IF;

    IF p_diagnostico IS NULL OR LENGTH(TRIM(p_diagnostico)) = 0 THEN
        RAISE EXCEPTION 'El diagnóstico es obligatorio.';
    END IF;

    IF p_tratamiento IS NULL OR LENGTH(TRIM(p_tratamiento)) = 0 THEN
        RAISE EXCEPTION 'El tratamiento es obligatorio.';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM paciente p WHERE p.dni = p_paciente_dni
    ) THEN
        RAISE EXCEPTION 'No existe el paciente con DNI %.', p_paciente_dni;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM servicio s WHERE s.id_servicio = p_id_servicio
    ) THEN
        RAISE EXCEPTION 'No existe el servicio %.', p_id_servicio;
    END IF;

    INSERT INTO historiaclinica (
        id_historia_clinica,
        dia_visita,
        diagnostico,
        tratamiento,
        paciente_dni,
        id_servicio,
        medico_matricula
    )
    VALUES (
        p_id_historia_clinica,
        p_dia_visita,
        p_diagnostico,
        p_tratamiento,
        p_paciente_dni,
        p_id_servicio,
        p_medico_matricula
    );
END;
$$;


-- ------------------------------------------------------------
-- 7. SP_Registrar_Internacion
-- Registra una internación asociada a una historia clínica.
-- El trigger internacion_servicio_valido comprueba que la historia
-- corresponda a un servicio cuyo tipo sea de internación.
-- ------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_registrar_internacion(
    p_id_internacion INTEGER,
    p_fecha_ingreso DATE,
    p_id_historia_clinica INTEGER
)
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_fecha_ingreso IS NULL THEN
        RAISE EXCEPTION 'La fecha de ingreso es obligatoria.';
    END IF;

    IF p_fecha_ingreso > CURRENT_DATE THEN
        RAISE EXCEPTION 'La fecha de ingreso no puede ser futura.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM historiaclinica hc
        WHERE hc.id_historia_clinica = p_id_historia_clinica
    ) THEN
        RAISE EXCEPTION 'No existe la historia clínica %.', p_id_historia_clinica;
    END IF;

    INSERT INTO internacion (
        id_internacion,
        fecha_ingreso,
        fecha_egreso,
        id_historia_clinica
    )
    VALUES (
        p_id_internacion,
        p_fecha_ingreso,
        NULL,
        p_id_historia_clinica
    );
END;
$$;
