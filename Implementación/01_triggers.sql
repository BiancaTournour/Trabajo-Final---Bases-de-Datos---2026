-- TRIGGERS - CENTRO DE SALUD

-- -------------------------------------------------------------
-- 1. HORARIOS DE CENTROS: impedir superposiciones semanales,
--    incluyendo horarios que continúan durante la madrugada.
-- -------------------------------------------------------------
CREATE OR REPLACE FUNCTION horario_centro_sin_superposicion()
RETURNS TRIGGER AS $$
DECLARE
    v_inicio_nuevo INTEGER;
    v_fin_nuevo INTEGER;
BEGIN
    -- Serializa las validaciones concurrentes del mismo centro.
    PERFORM pg_advisory_xact_lock(hashtext('horariocentro'), NEW.id_centro);

    -- obtenemos los minutos desde el inicio de la semana del horario nuevo
    v_inicio_nuevo :=
        (array_position(enum_range(NULL::dias), NEW.dia) - 1) * 1440
        + EXTRACT(EPOCH FROM NEW.horario_apertura)::INTEGER / 60;

    -- La duración se calcula módulo 24 horas: si el cierre es menor
    -- que la apertura, el intervalo continúa al día siguiente.
   -- estamos obteniendo los minutos desde el inicio de la semana al nuevo horario de cierre
    v_fin_nuevo := v_inicio_nuevo + MOD( -- usamos MOD para que si el horario de cierre es menor al de apertura, se sume 1440 minutos (24 horas) y así obtener el horario correcto
        -- a los minutos del horario de apertura le sumamos la diferencia entre el horario de cierre y el de apertura
        (EXTRACT(EPOCH FROM NEW.horario_cierre)::INTEGER / 60)
        - (EXTRACT(EPOCH FROM NEW.horario_apertura)::INTEGER / 60)
        + 1440, -- sumamos 1440 para que el resultado sea positivo y luego aplicamos MOD para obtener el valor correcto
        1440
    );

    IF EXISTS (
        -- calculamos los intervalos de horarios existentes para el mismo centro, excluyendo el horario que se está insertando o actualizando
        WITH horarios_existentes AS (
            SELECT
                (array_position(enum_range(NULL::dias), h.dia) - 1) * 1440
                    + EXTRACT(EPOCH FROM h.horario_apertura)::INTEGER / 60 AS inicio,
                (array_position(enum_range(NULL::dias), h.dia) - 1) * 1440
                    + EXTRACT(EPOCH FROM h.horario_apertura)::INTEGER / 60
                    + MOD(
                        (EXTRACT(EPOCH FROM h.horario_cierre)::INTEGER / 60)
                        - (EXTRACT(EPOCH FROM h.horario_apertura)::INTEGER / 60)
                        + 1440,
                        1440
                    ) AS fin
            FROM horariocentro h
            WHERE h.id_centro = NEW.id_centro
              AND h.id_horario_centro IS DISTINCT FROM NEW.id_horario_centro
        )
        -- verificamos si el nuevo horario se superpone con alguno de los horarios existentes, considerando desplazamientos de una semana completa hacia adelante o hacia atrás
        SELECT 1
        FROM horarios_existentes e
        CROSS JOIN generate_series(-10080, 10080, 10080) AS desplazamiento
        WHERE e.inicio + desplazamiento < v_fin_nuevo
          AND e.fin + desplazamiento > v_inicio_nuevo
    ) THEN
        RAISE EXCEPTION
            'El horario se superpone con otro existente para el mismo centro.';
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS tgr_horario_centro_sin_superposicion ON horariocentro;
CREATE TRIGGER tgr_horario_centro_sin_superposicion
BEFORE INSERT OR UPDATE ON horariocentro
FOR EACH ROW EXECUTE FUNCTION horario_centro_sin_superposicion();


-- -------------------------------------------------------------
-- 2. HORARIOS DE SERVICIOS: misma validación semanal.
-- -------------------------------------------------------------
CREATE OR REPLACE FUNCTION horario_servicio_sin_superposicion()
RETURNS TRIGGER AS $$
DECLARE
    v_inicio_nuevo INTEGER;
    v_fin_nuevo INTEGER;
BEGIN
    PERFORM pg_advisory_xact_lock(hashtext('horarioservicio'), NEW.id_servicio);

    v_inicio_nuevo :=
        (array_position(enum_range(NULL::dias), NEW.dia) - 1) * 1440
        + EXTRACT(EPOCH FROM NEW.horario_apertura)::INTEGER / 60;

    v_fin_nuevo := v_inicio_nuevo + MOD(
        (EXTRACT(EPOCH FROM NEW.horario_cierre)::INTEGER / 60)
        - (EXTRACT(EPOCH FROM NEW.horario_apertura)::INTEGER / 60)
        + 1440,
        1440
    );

    IF EXISTS (
        WITH horarios_existentes AS (
            SELECT
                (array_position(enum_range(NULL::dias), h.dia) - 1) * 1440
                    + EXTRACT(EPOCH FROM h.horario_apertura)::INTEGER / 60 AS inicio,
                (array_position(enum_range(NULL::dias), h.dia) - 1) * 1440
                    + EXTRACT(EPOCH FROM h.horario_apertura)::INTEGER / 60
                    + MOD(
                        (EXTRACT(EPOCH FROM h.horario_cierre)::INTEGER / 60)
                        - (EXTRACT(EPOCH FROM h.horario_apertura)::INTEGER / 60)
                        + 1440,
                        1440
                    ) AS fin
            FROM horarioservicio h
            WHERE h.id_servicio = NEW.id_servicio
              AND h.id_horario_servicio IS DISTINCT FROM NEW.id_horario_servicio
        )
        SELECT 1
        FROM horarios_existentes e
        CROSS JOIN generate_series(-10080, 10080, 10080) AS desplazamiento
        WHERE e.inicio + desplazamiento < v_fin_nuevo
          AND e.fin + desplazamiento > v_inicio_nuevo
    ) THEN
        RAISE EXCEPTION
            'El horario se superpone con otro existente para el mismo servicio.';
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS tgr_horario_servicio_sin_superposicion ON horarioservicio;
CREATE TRIGGER tgr_horario_servicio_sin_superposicion
BEFORE INSERT OR UPDATE ON horarioservicio
FOR EACH ROW EXECUTE FUNCTION horario_servicio_sin_superposicion();


-- -------------------------------------------------------------
-- 3. SERVICIO: validar médico a cargo.
--    Si la especialización requerida es NULL, cualquier médico
--    puede estar a cargo (caso del servicio de Internación).
-- -------------------------------------------------------------
CREATE OR REPLACE FUNCTION servicio_medico_a_cargo_valido()
RETURNS TRIGGER AS $$
DECLARE
    v_especializacion INTEGER;
BEGIN
    -- verifica que el profesional a cargo sea un medico
    IF NOT EXISTS (
        SELECT 1
        FROM proveedor p
        WHERE p.nro_matricula = NEW.medico_a_cargo_matricula
          AND p.tipo_profesional = 'Medico'
    ) THEN
        RAISE EXCEPTION
            'El profesional a cargo (matrícula %) debe ser un médico.',
            NEW.medico_a_cargo_matricula;
    END IF;

    -- obtiene la especializacion requerida segun el tipo de servicio
    SELECT ts.id_especializacion_requerida
    INTO v_especializacion
    FROM tipo_servicio ts
    WHERE ts.id_tipo_servicio = NEW.id_tipo_servicio;

    -- si la especializacion requerida no es NULL, verifica que el medico a cargo tenga vigente esa especializacion
    -- puede no requerir especializacion, entonces solo se valida que sea medico
    IF v_especializacion IS NOT NULL AND NOT EXISTS (
        SELECT 1
        FROM proveedor_especializacion pe
        WHERE pe.nro_matricula = NEW.medico_a_cargo_matricula
          AND pe.id_especializacion = v_especializacion
          AND pe.fecha_alta <= CURRENT_DATE
          AND (pe.fecha_baja IS NULL OR pe.fecha_baja >= CURRENT_DATE)
    ) THEN
        RAISE EXCEPTION
            'El médico a cargo (matrícula %) no posee vigente la especialización requerida.',
            NEW.medico_a_cargo_matricula;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS tgr_servicio_medico_a_cargo_valido ON servicio;
CREATE TRIGGER tgr_servicio_medico_a_cargo_valido
BEFORE INSERT OR UPDATE ON servicio
FOR EACH ROW EXECUTE FUNCTION servicio_medico_a_cargo_valido();


-- -------------------------------------------------------------
-- 4. TIPO DE SERVICIO: conservar la protección de cambios que
--    podrían alterar la interpretación de servicios existentes.
-- -------------------------------------------------------------
CREATE OR REPLACE FUNCTION tipo_servicio_impedir_cambios()
RETURNS TRIGGER AS $$
BEGIN
    IF (
           NEW.cant_medicos_asist IS DISTINCT FROM OLD.cant_medicos_asist
        OR NEW.cant_enferm_asist IS DISTINCT FROM OLD.cant_enferm_asist
        OR NEW.id_especializacion_requerida IS DISTINCT FROM OLD.id_especializacion_requerida
        OR NEW.es_internacion IS DISTINCT FROM OLD.es_internacion
    )
    AND EXISTS (
        SELECT 1 FROM servicio s
        WHERE s.id_tipo_servicio = OLD.id_tipo_servicio
    ) THEN
        RAISE EXCEPTION
            'No se puede modificar la dotación, especialización requerida ni condición de internación del tipo de servicio %: ya tiene servicios creados.',
            OLD.id_tipo_servicio;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS tgr_tipo_servicio_impedir_cambios ON tipo_servicio;
CREATE TRIGGER tgr_tipo_servicio_impedir_cambios
BEFORE UPDATE ON tipo_servicio
FOR EACH ROW EXECUTE FUNCTION tipo_servicio_impedir_cambios();


-- -------------------------------------------------------------
-- 5. ASIGNACIONES: validar tipo de profesional, rol y especialidad.
--    No se controla cupo: la consigna no establece un máximo.
-- -------------------------------------------------------------


CREATE OR REPLACE FUNCTION asignacion_servicio_profesional_valido()
RETURNS TRIGGER AS $$
DECLARE
    -- variables de: tipo de profesional (medico o enfermero), medico a cargo del servicio y especializacion del servicio
    v_tipo_profesional tipoprofesional;
    v_medico_a_cargo INTEGER;
    v_especializacion INTEGER;

-- busca el tipo de profesional (medico o enfermero) del proveedor que se está asignando
BEGIN
    SELECT p.tipo_profesional
    INTO v_tipo_profesional -- guarda el tipo en la variable
    FROM proveedor p
    WHERE p.nro_matricula = NEW.nro_matricula;

    -- si no encuentra el proveedor, lanza una excepcion
    IF NOT FOUND THEN
        RAISE EXCEPTION
            'El profesional con matrícula % no existe.',
            NEW.nro_matricula;
    END IF;

    -- comprueba que el rol asignado corresponda al tipo de profesional
    IF (NEW.rol = 'Medico_Asistente' AND v_tipo_profesional <> 'Medico')
       OR (NEW.rol = 'Enfermero_Asistente' AND v_tipo_profesional <> 'Enfermero') THEN
        RAISE EXCEPTION
            'El rol % no corresponde al tipo de profesional % (matrícula %).',
            NEW.rol, v_tipo_profesional, NEW.nro_matricula;
    END IF;

    -- obtiene el médico a cargo y la especialización requerida del servicio
    -- luego los guarda en ls variables correspondientes
    SELECT s.medico_a_cargo_matricula, ts.id_especializacion_requerida
    INTO v_medico_a_cargo, v_especializacion
    FROM servicio s
    JOIN tipo_servicio ts
      ON ts.id_tipo_servicio = s.id_tipo_servicio
    WHERE s.id_servicio = NEW.id_servicio;
    -- si no encuentra el servicio, lanza una excepcion
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El servicio % no existe.', NEW.id_servicio;
    END IF;

    -- evita reasginar al mismo profesional que ya estaba a cargo del servicio
    IF v_medico_a_cargo = NEW.nro_matricula THEN
        RAISE EXCEPTION
            'El profesional (matrícula %) ya es el médico a cargo del servicio %.',
            NEW.nro_matricula, NEW.id_servicio;
    END IF;

    -- si hay especializacion requerida, verifica que el profesional asignado la tenga
    IF v_especializacion IS NOT NULL THEN
        IF NOT EXISTS (
            SELECT 1
            FROM proveedor_especializacion pe
            WHERE pe.nro_matricula = NEW.nro_matricula
              AND pe.id_especializacion = v_especializacion
        ) THEN
            RAISE EXCEPTION
                'El profesional (matrícula %) no tiene la especialización requerida.',
                NEW.nro_matricula;
        END IF;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;


DROP TRIGGER IF EXISTS tgr_asignacion_servicio_profesional_valido ON asignacionservicio;
CREATE TRIGGER tgr_asignacion_servicio_profesional_valido
BEFORE INSERT OR UPDATE ON asignacionservicio
FOR EACH ROW EXECUTE FUNCTION asignacion_servicio_profesional_valido();


DROP TRIGGER IF EXISTS tgr_asignacion_servicio_cupo ON asignacionservicio;
DROP FUNCTION IF EXISTS asignacion_servicio_cupo();
DROP TRIGGER IF EXISTS tgr_asignacion_servicio_impedir_baja ON asignacionservicio;
DROP FUNCTION IF EXISTS asignacion_servicio_impedir_baja();


DROP TRIGGER IF EXISTS tgr_proveedor_especializacion_impedir_baja ON proveedor_especializacion;
DROP FUNCTION IF EXISTS proveedor_especializacion_impedir_baja();


-- -------------------------------------------------------------
-- 6. PROFESIONALES: impedir su eliminación cuando tengan datos
--    relacionados. La baja de una vinculación no elimina al profesional.
-- -------------------------------------------------------------
CREATE OR REPLACE FUNCTION proveedor_impedir_eliminacion_con_historial()
RETURNS TRIGGER AS $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM historiaclinica h
        WHERE h.medico_matricula = OLD.nro_matricula
    ) OR EXISTS (
        SELECT 1 FROM servicio s
        WHERE s.medico_a_cargo_matricula = OLD.nro_matricula
    ) OR EXISTS (
        SELECT 1 FROM asignacionservicio a
        WHERE a.nro_matricula = OLD.nro_matricula
    ) OR EXISTS (
        SELECT 1 FROM proveedor_especializacion pe
        WHERE pe.nro_matricula = OLD.nro_matricula
    ) THEN
        RAISE EXCEPTION
            'No se puede eliminar al profesional (matrícula %): posee vinculaciones o información histórica. Registre la fecha de baja correspondiente.',
            OLD.nro_matricula;
    END IF;

    RETURN OLD;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS tgr_proveedor_impedir_eliminacion_con_historial ON proveedor;
CREATE TRIGGER tgr_proveedor_impedir_eliminacion_con_historial
BEFORE DELETE ON proveedor
FOR EACH ROW EXECUTE FUNCTION proveedor_impedir_eliminacion_con_historial();


-- -------------------------------------------------------------
-- 7. HISTORIA CLÍNICA: validar médico y vínculo con el servicio.
--    Para asignaciones, se verifica que estuvieran vigentes en
--    la fecha de la visita, no necesariamente en la fecha actual.
-- -------------------------------------------------------------


CREATE OR REPLACE FUNCTION public.historia_clinica_medico_valido()
RETURNS TRIGGER
LANGUAGE plpgsql
-- permite que el trigger se ejecute con los privilegios del propietario de la función, no del usuario que realiza la operación
SECURITY DEFINER 
-- establece el esquema de búsqueda para la función, asegurando que se utilicen las tablas y funciones correctas
SET search_path TO 'public', 'pg_temp' 
-- SECURITY DEFINER se ejecuta con los privilegios de su propietario, 
-- search path evita que se utilicen objetos de otros esquemas que puedan tener el mismo nombre
AS $function$
BEGIN
    -- Verificar que el profesional sea médico.
    IF NOT EXISTS (
        SELECT 1
        FROM proveedor p
        WHERE p.nro_matricula = NEW.medico_matricula
          AND p.tipo_profesional = 'Medico'
    ) THEN
        RAISE EXCEPTION
            'El profesional que atiende (matrícula %) debe ser un médico.',
            NEW.medico_matricula;
    END IF;

    -- Verificar que sea médico a cargo o médico asistente
    -- con una asignación vigente en la fecha de la visita.
    IF NOT EXISTS (
        SELECT 1
        FROM servicio s
        WHERE s.id_servicio = NEW.id_servicio
          AND s.medico_a_cargo_matricula = NEW.medico_matricula
    ) AND NOT EXISTS (
        SELECT 1
        FROM asignacionservicio a
        WHERE a.id_servicio = NEW.id_servicio
          AND a.nro_matricula = NEW.medico_matricula
          AND a.rol = 'Medico_Asistente'
          AND a.fecha_alta <= NEW.dia_visita
          AND (
              a.fecha_baja IS NULL
              OR a.fecha_baja >= NEW.dia_visita
          )
    ) THEN
        RAISE EXCEPTION
            'El médico (matrícula %) no está a cargo ni tiene una asignación vigente como asistente en el servicio % para la fecha de visita %.',
            NEW.medico_matricula, NEW.id_servicio, NEW.dia_visita;
    END IF;

    RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS tgr_historia_clinica_medico_valido
ON historiaclinica;

CREATE TRIGGER tgr_historia_clinica_medico_valido
BEFORE INSERT OR UPDATE ON historiaclinica
FOR EACH ROW
EXECUTE FUNCTION historia_clinica_medico_valido();


-- -------------------------------------------------------------
-- 8. INTERNACIÓN: la historia clínica debe pertenecer a un
--    servicio cuyo tipo esté marcado como internación.
-- -------------------------------------------------------------
CREATE OR REPLACE FUNCTION internacion_servicio_valido()
RETURNS TRIGGER
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM historiaclinica h
        JOIN servicio s ON s.id_servicio = h.id_servicio
        JOIN tipo_servicio ts ON ts.id_tipo_servicio = s.id_tipo_servicio
        WHERE h.id_historia_clinica = NEW.id_historia_clinica
          AND ts.es_internacion = TRUE
    ) THEN
        RAISE EXCEPTION
            'La historia clínica % no corresponde a un servicio de internación.',
            NEW.id_historia_clinica;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS tgr_internacion_servicio_valido ON internacion;
CREATE TRIGGER tgr_internacion_servicio_valido
BEFORE INSERT OR UPDATE ON internacion
FOR EACH ROW EXECUTE FUNCTION internacion_servicio_valido();


-- -------------------------------------------------------------
-- 9. INTERNACIONES: impedir períodos superpuestos para un paciente.
-- -------------------------------------------------------------
CREATE OR REPLACE FUNCTION internacion_sin_superposicion()
RETURNS TRIGGER
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_dni INTEGER;
    v_id_excluir INTEGER := NULL;
BEGIN
    -- obtiene el DNI del paciente a traves de su historia clinica asociada a la internacion
    SELECT h.paciente_dni
    INTO v_dni
    FROM historiaclinica h
    WHERE h.id_historia_clinica = NEW.id_historia_clinica;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'No existe la historia clínica %.', NEW.id_historia_clinica;
    END IF;

    -- si es una actualizacion, se excluye la internacion que se está modificando de la verificación de superposición
    IF TG_OP = 'UPDATE' THEN
        v_id_excluir := OLD.id_internacion;
    END IF;

    -- Bloquea al paciente para serializar altas de internación simultáneas.
    -- PERFORM permite ejecutar una consulta sin recuperar sus resultados en una variable ni mostrarlos.
    PERFORM 1 -- ejecuta la consulta y descarta el resultado
    FROM paciente p
    WHERE p.dni = v_dni -- busca al paciente por su DNI
    FOR UPDATE; -- solicita un bloqueo sobre la fila del paciente

    IF NOT FOUND THEN
        RAISE EXCEPTION 'No existe el paciente con DNI %.', v_dni;
    END IF;

    IF EXISTS (
        SELECT 1
        FROM internacion i
        JOIN historiaclinica h ON h.id_historia_clinica = i.id_historia_clinica
        WHERE h.paciente_dni = v_dni
          AND i.id_internacion IS DISTINCT FROM v_id_excluir
          -- compara la fecha de ingreso de una internación existente con la fecha de egreso de la nueva internación.
          -- infinity se utiliza para representar una fecha futura indefinida, lo que permite que la comparación funcione incluso si la fecha de egreso es NULL (es decir, la internación aún está en curso).
          AND i.fecha_ingreso <= COALESCE(NEW.fecha_egreso, 'infinity'::date)
          -- compara la fecha de egreso de una internación existente con la fecha de ingreso de la nueva internación.
          AND COALESCE(i.fecha_egreso, 'infinity'::date) >= NEW.fecha_ingreso
          -- COALESCE se utiliza para manejar casos en los que la fecha de egreso es NULL, lo que indica que la internación aún está en curso.
    ) THEN
        RAISE EXCEPTION
            'El paciente (DNI %) ya tiene una internación que se superpone con el período indicado.',
            v_dni;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS tgr_internacion_sin_superposicion ON internacion;
CREATE TRIGGER tgr_internacion_sin_superposicion
BEFORE INSERT OR UPDATE ON internacion
FOR EACH ROW EXECUTE FUNCTION internacion_sin_superposicion();


-- -------------------------------------------------------------
-- 10. SERVICIO: impedir cambios de centro o tipo cuando ya tiene
--     horarios, asignaciones o historias clínicas relacionadas.
-- -------------------------------------------------------------
CREATE OR REPLACE FUNCTION servicio_impedir_cambios()
RETURNS TRIGGER AS $$
BEGIN
    IF (
           NEW.id_centro IS DISTINCT FROM OLD.id_centro
        OR NEW.id_tipo_servicio IS DISTINCT FROM OLD.id_tipo_servicio
    )
    AND (
           EXISTS (SELECT 1 FROM horarioservicio hs WHERE hs.id_servicio = OLD.id_servicio)
        OR EXISTS (SELECT 1 FROM asignacionservicio a WHERE a.id_servicio = OLD.id_servicio)
        OR EXISTS (SELECT 1 FROM historiaclinica h WHERE h.id_servicio = OLD.id_servicio)
    ) THEN
        RAISE EXCEPTION
            'No se puede cambiar el centro ni el tipo del servicio %: ya tiene horarios, asignaciones o historias clínicas.',
            OLD.id_servicio;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS tgr_servicio_impedir_cambios ON servicio;
CREATE TRIGGER tgr_servicio_impedir_cambios
BEFORE UPDATE ON servicio
FOR EACH ROW EXECUTE FUNCTION servicio_impedir_cambios();
