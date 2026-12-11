-- ============================================================
-- PRUEBAS DE VALIDACION: TRIGGERS Y RESTRICCIONES
-- Proyecto: Centro de Salud - Bases de Datos 2026
--
-- Requisitos:
--   1. Ejecutar previamente 00_tablas.sql
--   2. Ejecutar 01_triggers.sql
--   3. Ejecutar 04_poblado.sql
--
-- Todas las pruebas se ejecutan dentro de una transaccion que
-- termina con ROLLBACK. Los datos originales no quedan modificados.
--
-- IMPORTANTE:
--   Las pruebas utilizan los identificadores incluidos en 04_poblado.sql.
--   Ejecutar el archivo completo en una base de pruebas ya poblada.
-- ============================================================

BEGIN;

DO $$
DECLARE
    v_rechazado BOOLEAN;
    v_mensaje TEXT;
BEGIN
    RAISE NOTICE 'INICIO: pruebas de CHECK y triggers';

    
    -- --------------------------------------------------------
    -- 1. CHECK de Internacion: fecha de egreso anterior al ingreso
    -- Se crea un paciente sin internaciones y una historia clínica
    -- nueva para aislar la validación del CHECK.
    -- --------------------------------------------------------

    INSERT INTO paciente
        (dni, nombre, apellido, domicilio, fecha_nacimiento, id_barrio)
    VALUES
        (39999999, 'Paciente', 'Prueba', 'Domicilio de prueba',
         DATE '1990-01-01', 1);

    INSERT INTO historiaclinica
        (id_historia_clinica, dia_visita, diagnostico, tratamiento,
         paciente_dni, id_servicio, medico_matricula)
    VALUES
        (900000, CURRENT_DATE, 'Diagnóstico de prueba',
         'Tratamiento de prueba', 39999999, 1, 1001);

    v_rechazado := FALSE;

    BEGIN
        INSERT INTO internacion
            (id_internacion, fecha_ingreso, fecha_egreso, id_historia_clinica)
        VALUES
            (900001, CURRENT_DATE - 10, CURRENT_DATE - 11, 900000);
    EXCEPTION
        WHEN check_violation THEN
            v_rechazado := TRUE;
    END;

    IF NOT v_rechazado THEN
        RAISE EXCEPTION
            'FALLO prueba 1: se aceptó una fecha de egreso anterior al ingreso.';
    END IF;

    RAISE NOTICE
        'OK 1: CHECK de fechas de Internacion rechazó el registro inválido.';



    -- --------------------------------------------------------
    -- 2. Trigger HorarioServicio: permitir horario nocturno válido
    -- El servicio 1 tiene los lunes de 08:00 a 18:00.
    -- El nuevo horario comienza a las 18:00 y termina el martes
    -- a las 08:00. No existe superposición.
    -- --------------------------------------------------------

INSERT INTO horarioservicio (
    id_horario_servicio,
    id_servicio,
    dia,
    horario_apertura,
    horario_cierre
)
VALUES (
    900001,
    1,
    'Lunes',
    '18:00',
    '20:00'
);


    -- --------------------------------------------------------
    -- 3. Trigger HorarioServicio: INSERT superpuesto
    -- El servicio 1 ya tiene los lunes de 08:00 a 18:00.
    -- --------------------------------------------------------

    v_rechazado := FALSE;
    v_mensaje := NULL;

    BEGIN
        INSERT INTO horarioservicio
            (id_horario_servicio, dia, horario_apertura, horario_cierre, id_servicio)
        VALUES
            (900002, 'Lunes', '10:00', '12:00', 1);
    EXCEPTION
        WHEN OTHERS THEN
            GET STACKED DIAGNOSTICS v_mensaje = MESSAGE_TEXT;
            v_rechazado := POSITION('se superpone' IN LOWER(v_mensaje)) > 0;
    END;

    IF NOT v_rechazado THEN
        RAISE EXCEPTION 'FALLO prueba 3: no se rechazó el horario superpuesto de HorarioServicio. Mensaje: %', v_mensaje;
    END IF;

    RAISE NOTICE 'OK 3: el trigger de HorarioServicio rechazó el INSERT superpuesto.';


    -- --------------------------------------------------------
    -- 4. Trigger HorarioCentro: INSERT superpuesto
    -- El centro 1 ya tiene los lunes de 08:00 a 20:00.
    -- --------------------------------------------------------

    v_rechazado := FALSE;
    v_mensaje := NULL;

    BEGIN
        INSERT INTO horariocentro
            (id_horario_centro, dia, horario_apertura, horario_cierre, id_centro)
        VALUES
            (900001, 'Lunes', '09:00', '11:00', 1);
    EXCEPTION
        WHEN OTHERS THEN
            GET STACKED DIAGNOSTICS v_mensaje = MESSAGE_TEXT;
            v_rechazado := POSITION('se superpone' IN LOWER(v_mensaje)) > 0;
    END;

    IF NOT v_rechazado THEN
        RAISE EXCEPTION 'FALLO prueba 4: no se rechazó el horario superpuesto de HorarioCentro. Mensaje: %', v_mensaje;
    END IF;

    RAISE NOTICE 'OK 4: el trigger de HorarioCentro rechazó el INSERT superpuesto.';


    -- --------------------------------------------------------
    -- 5. Trigger HorarioServicio: UPDATE superpuesto
    -- Se crea primero un horario válido para el martes y luego
    -- se intenta modificarlo para que se superponga el lunes.
    -- --------------------------------------------------------

    INSERT INTO horarioservicio
        (id_horario_servicio, dia, horario_apertura, horario_cierre, id_servicio)
    VALUES
        (900003, 'Martes', '08:00', '10:00', 1);

    v_rechazado := FALSE;
    v_mensaje := NULL;

    BEGIN
        UPDATE horarioservicio
        SET dia = 'Lunes',
            horario_apertura = '09:00',
            horario_cierre = '11:00'
        WHERE id_horario_servicio = 900003;
    EXCEPTION
        WHEN OTHERS THEN
            GET STACKED DIAGNOSTICS v_mensaje = MESSAGE_TEXT;
            v_rechazado := POSITION('se superpone' IN LOWER(v_mensaje)) > 0;
    END;

    IF NOT v_rechazado THEN
        RAISE EXCEPTION 'FALLO prueba 5: no se rechazó el UPDATE superpuesto de HorarioServicio. Mensaje: %', v_mensaje;
    END IF;

    RAISE NOTICE 'OK 5: el trigger de HorarioServicio rechazó el UPDATE superpuesto.';


    -- --------------------------------------------------------
    -- 6. Trigger HorarioCentro: UPDATE superpuesto
    -- --------------------------------------------------------

    INSERT INTO horariocentro
        (id_horario_centro, dia, horario_apertura, horario_cierre, id_centro)
    VALUES
        (900002, 'Martes', '08:00', '10:00', 1);

    v_rechazado := FALSE;
    v_mensaje := NULL;

    BEGIN
        UPDATE horariocentro
        SET dia = 'Lunes',
            horario_apertura = '09:00',
            horario_cierre = '11:00'
        WHERE id_horario_centro = 900002;
    EXCEPTION
        WHEN OTHERS THEN
            GET STACKED DIAGNOSTICS v_mensaje = MESSAGE_TEXT;
            v_rechazado := POSITION('se superpone' IN LOWER(v_mensaje)) > 0;
    END;

    IF NOT v_rechazado THEN
        RAISE EXCEPTION 'FALLO prueba 6: no se rechazó el UPDATE superpuesto de HorarioCentro. Mensaje: %', v_mensaje;
    END IF;

    RAISE NOTICE 'OK 6: el trigger de HorarioCentro rechazó el UPDATE superpuesto.';


    -- --------------------------------------------------------
    -- 7. Trigger Proveedor: impedir DELETE de profesional
    -- El médico 1001 posee historias clínicas, es médico a cargo
    -- de un servicio y tiene especializaciones relacionadas.
    -- --------------------------------------------------------

    v_rechazado := FALSE;
    v_mensaje := NULL;

    BEGIN
        DELETE FROM proveedor
        WHERE nro_matricula = 1001;
    EXCEPTION
        WHEN OTHERS THEN
            GET STACKED DIAGNOSTICS v_mensaje = MESSAGE_TEXT;
            v_rechazado := POSITION('no se puede eliminar al profesional' IN LOWER(v_mensaje)) > 0;
    END;

    IF NOT v_rechazado THEN
        RAISE EXCEPTION 'FALLO prueba 7: se permitió eliminar un profesional con historial. Mensaje: %', v_mensaje;
    END IF;

    RAISE NOTICE 'OK 7: se impidió eliminar un profesional con información relacionada.';


    -- --------------------------------------------------------
    -- 8. Trigger TipoServicio: impedir cambios si tiene servicios
    -- El tipo 1 tiene servicios asociados.
    -- --------------------------------------------------------

    v_rechazado := FALSE;
    v_mensaje := NULL;

    BEGIN
        UPDATE tipo_servicio
        SET cant_enferm_asist = cant_enferm_asist + 1
        WHERE id_tipo_servicio = 1;
    EXCEPTION
        WHEN OTHERS THEN
            GET STACKED DIAGNOSTICS v_mensaje = MESSAGE_TEXT;
            v_rechazado := POSITION('no se puede modificar' IN LOWER(v_mensaje)) > 0;
    END;

    IF NOT v_rechazado THEN
        RAISE EXCEPTION 'FALLO prueba 8: se permitió modificar un Tipo_Servicio con servicios asociados. Mensaje: %', v_mensaje;
    END IF;

    RAISE NOTICE 'OK 8: se impidió modificar un Tipo_Servicio que ya tiene servicios.';


    -- --------------------------------------------------------
    -- 9. Trigger Servicio: médico a cargo de tipo incorrecto
    -- La matrícula 2001 corresponde a un enfermero.
    -- --------------------------------------------------------

    v_rechazado := FALSE;
    v_mensaje := NULL;

    BEGIN
        UPDATE servicio
        SET medico_a_cargo_matricula = 2001
        WHERE id_servicio = 1;
    EXCEPTION
        WHEN OTHERS THEN
            GET STACKED DIAGNOSTICS v_mensaje = MESSAGE_TEXT;
            v_rechazado := POSITION('debe ser un' IN LOWER(v_mensaje)) > 0;
    END;

    IF NOT v_rechazado THEN
        RAISE EXCEPTION 'FALLO prueba 9: se permitió asignar un enfermero como médico a cargo. Mensaje: %', v_mensaje;
    END IF;

    RAISE NOTICE 'OK 9: se rechazó un profesional que no es médico como médico a cargo.';


    -- --------------------------------------------------------
    -- 10. Trigger Servicio: impedir cambio de centro/tipo con
    -- dependencias existentes. El servicio 1 tiene horarios,
    -- asignaciones e historias clínicas.
    -- --------------------------------------------------------

    v_rechazado := FALSE;
    v_mensaje := NULL;

    BEGIN
        UPDATE servicio
        SET id_centro = 2
        WHERE id_servicio = 1;
    EXCEPTION
        WHEN OTHERS THEN
            GET STACKED DIAGNOSTICS v_mensaje = MESSAGE_TEXT;
            v_rechazado := POSITION('no se puede cambiar' IN LOWER(v_mensaje)) > 0;
    END;

    IF NOT v_rechazado THEN
        RAISE EXCEPTION 'FALLO prueba 10: se permitió cambiar el centro de un servicio con dependencias. Mensaje: %', v_mensaje;
    END IF;

    RAISE NOTICE 'OK 10: se impidió modificar un servicio con dependencias.';


    -- --------------------------------------------------------
    -- 11. Trigger AsignacionServicio: rol no compatible
    -- La matrícula 2002 es Enfermero, pero se intenta asignar
    -- como Medico_Asistente.
    -- --------------------------------------------------------

    v_rechazado := FALSE;
    v_mensaje := NULL;

    BEGIN
        INSERT INTO asignacionservicio (id_servicio, nro_matricula, rol)
        VALUES (1, 2002, 'Medico_Asistente');
    EXCEPTION
        WHEN OTHERS THEN
            GET STACKED DIAGNOSTICS v_mensaje = MESSAGE_TEXT;
            v_rechazado := POSITION('no corresponde' IN LOWER(v_mensaje)) > 0;
    END;

    IF NOT v_rechazado THEN
        RAISE EXCEPTION 'FALLO prueba 11: no se rechazó el rol incompatible. Mensaje: %', v_mensaje;
    END IF;

    RAISE NOTICE 'OK 11: se rechazó una asignación con rol incompatible.';


    -- --------------------------------------------------------
    -- 12. Trigger AsignacionServicio: permitir asignación válida
    -- El servicio 1 ya tiene un enfermero asistente (2001).
    -- --------------------------------------------------------

    INSERT INTO asignacionservicio (id_servicio, nro_matricula, rol)
    VALUES (1, 2002, 'Enfermero_Asistente');

    IF NOT EXISTS (
        SELECT 1
        FROM asignacionservicio
        WHERE id_servicio = 1
          AND nro_matricula = 2002
          AND rol = 'Enfermero_Asistente'
    ) THEN
        RAISE EXCEPTION 'FALLO prueba 12: no se registró la asignación válida.';
    END IF;

    RAISE NOTICE 'OK 12: se permitió una asignación válida sin aplicar un límite de cupo.';


    -- --------------------------------------------------------
    -- 13. Trigger HistoriaClinica: profesional no habilitado
    -- El profesional 2001 es enfermero, no puede registrar
    -- una atención como médico.
    -- --------------------------------------------------------

    v_rechazado := FALSE;
    v_mensaje := NULL;

    BEGIN
        INSERT INTO historiaclinica
            (id_historia_clinica, dia_visita, diagnostico, tratamiento,
             paciente_dni, id_servicio, medico_matricula)
        VALUES
            (900001, CURRENT_DATE, 'Diagnóstico de prueba',
             'Tratamiento de prueba', 30000001, 1, 2001);
    EXCEPTION
        WHEN OTHERS THEN
            GET STACKED DIAGNOSTICS v_mensaje = MESSAGE_TEXT;
            v_rechazado := POSITION('debe ser un' IN LOWER(v_mensaje)) > 0;
    END;

    IF NOT v_rechazado THEN
        RAISE EXCEPTION 'FALLO prueba 13: se permitió registrar una historia con un enfermero como médico. Mensaje: %', v_mensaje;
    END IF;

    RAISE NOTICE 'OK 13: se rechazó una historia clínica con profesional no médico.';


    -- --------------------------------------------------------
    -- 13A. HistoriaClinica: médico asistente con asignación vigente
    -- Se asigna al médico 1002 al servicio 1 durante un período
    -- pasado. Se prueba una visita dentro de ese período.
    -- --------------------------------------------------------

    INSERT INTO asignacionservicio
        (id_servicio, nro_matricula, rol, fecha_alta, fecha_baja)
    VALUES
        (1, 1002, 'Medico_Asistente',
         CURRENT_DATE - 10, CURRENT_DATE - 5);

    INSERT INTO historiaclinica
        (id_historia_clinica, dia_visita, diagnostico, tratamiento,
         paciente_dni, id_servicio, medico_matricula)
    VALUES
        (900004, CURRENT_DATE - 7, 'Consulta de prueba',
         'Tratamiento de prueba', 30000001, 1, 1002);

    RAISE NOTICE
        'OK 13A: se permitió una visita durante la vigencia de la asignación.';


    -- --------------------------------------------------------
    -- 13B. HistoriaClinica: visita anterior a fecha_alta
    -- El médico todavía no estaba asignado al servicio.
    -- --------------------------------------------------------

    v_rechazado := FALSE;
    v_mensaje := NULL;

    BEGIN
        INSERT INTO historiaclinica
            (id_historia_clinica, dia_visita, diagnostico, tratamiento,
             paciente_dni, id_servicio, medico_matricula)
        VALUES
            (900005, CURRENT_DATE - 11, 'Consulta de prueba',
             'Tratamiento de prueba', 30000002, 1, 1002);
    EXCEPTION
        WHEN OTHERS THEN
            GET STACKED DIAGNOSTICS v_mensaje = MESSAGE_TEXT;
            v_rechazado :=
                v_mensaje IS NOT NULL
                AND POSITION('1002' IN v_mensaje) > 0
                AND POSITION('servicio 1' IN v_mensaje) > 0
                AND POSITION('vigente' IN LOWER(v_mensaje)) > 0;
    END;

    IF NOT v_rechazado THEN
        RAISE EXCEPTION
            'FALLO prueba 13B: se permitió una visita anterior a la fecha de alta. Mensaje: %',
            v_mensaje;
    END IF;

    RAISE NOTICE
        'OK 13B: se rechazó una visita anterior a la fecha de alta.';


    -- --------------------------------------------------------
    -- 13C. HistoriaClinica: visita posterior a fecha_baja
    -- El médico ya no estaba asignado al servicio.
    -- --------------------------------------------------------

    v_rechazado := FALSE;
    v_mensaje := NULL;

    BEGIN
        INSERT INTO historiaclinica
            (id_historia_clinica, dia_visita, diagnostico, tratamiento,
             paciente_dni, id_servicio, medico_matricula)
        VALUES
            (900006, CURRENT_DATE - 4, 'Consulta de prueba',
             'Tratamiento de prueba', 30000003, 1, 1002);
    EXCEPTION
        WHEN OTHERS THEN
            GET STACKED DIAGNOSTICS v_mensaje = MESSAGE_TEXT;
            v_rechazado :=
                v_mensaje IS NOT NULL
                AND POSITION('1002' IN v_mensaje) > 0
                AND POSITION('servicio 1' IN v_mensaje) > 0
                AND POSITION('vigente' IN LOWER(v_mensaje)) > 0;
    END;

    IF NOT v_rechazado THEN
        RAISE EXCEPTION
            'FALLO prueba 13C: se permitió una visita posterior a la fecha de baja. Mensaje: %',
            v_mensaje;
    END IF;

    RAISE NOTICE
        'OK 13C: se rechazó una visita posterior a la fecha de baja.';


    -- --------------------------------------------------------
    -- 13D. HistoriaClinica: visita en la fecha exacta de baja
    -- La fecha de baja se considera parte del período de vigencia.
    -- --------------------------------------------------------

    INSERT INTO historiaclinica
        (id_historia_clinica, dia_visita, diagnostico, tratamiento,
         paciente_dni, id_servicio, medico_matricula)
    VALUES
        (900007, CURRENT_DATE - 5, 'Consulta de prueba',
         'Tratamiento de prueba', 30000004, 1, 1002);

    RAISE NOTICE
        'OK 13D: se permitió una visita en la fecha exacta de baja.';



    -- --------------------------------------------------------
    -- 14. Trigger Internacion: la historia no pertenece a un
    -- servicio de internación. La historia 31 corresponde al
    -- servicio 6, de tipo Cardiología (no internación).
    -- --------------------------------------------------------

    v_rechazado := FALSE;
    v_mensaje := NULL;

    BEGIN
        INSERT INTO internacion
            (id_internacion, fecha_ingreso, fecha_egreso, id_historia_clinica)
        VALUES
            (900002, CURRENT_DATE, NULL, 31);
    EXCEPTION
        WHEN OTHERS THEN
            GET STACKED DIAGNOSTICS v_mensaje = MESSAGE_TEXT;
            v_rechazado :=
                v_mensaje IS NOT NULL
                AND POSITION('31' IN v_mensaje) > 0
                AND POSITION('servicio' IN LOWER(v_mensaje)) > 0
                AND POSITION('internaci' IN LOWER(v_mensaje)) > 0;
    END;

    IF NOT v_rechazado THEN
        RAISE EXCEPTION 'FALLO prueba 14: se permitió internar desde un servicio que no es de internación. Mensaje: %', v_mensaje;
    END IF;

    RAISE NOTICE 'OK 14: se rechazó una internación originada en un servicio no habilitado.';


    -- --------------------------------------------------------
    -- 15. Trigger Internacion: impedir internaciones superpuestas
    -- El paciente 30000001 ya tiene una internación activa (id 1).
    -- Se intenta crear otra internación usando una nueva historia
    -- clínica del mismo paciente y un servicio de internación.
    -- --------------------------------------------------------

    INSERT INTO historiaclinica
        (id_historia_clinica, dia_visita, diagnostico, tratamiento,
         paciente_dni, id_servicio, medico_matricula)
    VALUES
        (900003, CURRENT_DATE, 'Control para prueba de internación',
         'Tratamiento de prueba', 30000001, 1, 1001);

    v_rechazado := FALSE;
    v_mensaje := NULL;

    BEGIN
        INSERT INTO internacion
            (id_internacion, fecha_ingreso, fecha_egreso, id_historia_clinica)
        VALUES
            (900003, CURRENT_DATE, NULL, 900003);
    EXCEPTION
        WHEN OTHERS THEN
            GET STACKED DIAGNOSTICS v_mensaje = MESSAGE_TEXT;
            v_rechazado := POSITION('se superpone' IN LOWER(v_mensaje)) > 0;
    END;

    IF NOT v_rechazado THEN
        RAISE EXCEPTION 'FALLO prueba 15: se permitió una internación superpuesta. Mensaje: %', v_mensaje;
    END IF;

    RAISE NOTICE 'OK 15: se rechazó una internación superpuesta para el mismo paciente.';


    -- --------------------------------------------------------
    -- 16. Internacion: permitir actualizar el egreso de una
    -- internación activa con una fecha válida.
    -- --------------------------------------------------------

    UPDATE internacion
    SET fecha_egreso = CURRENT_DATE
    WHERE id_internacion = 1
      AND fecha_egreso IS NULL;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'FALLO prueba 16: no se encontró la internación activa 1 para actualizar.';
    END IF;

    RAISE NOTICE 'OK 16: se permitió actualizar la fecha de egreso con una fecha válida.';


    -- --------------------------------------------------------
    -- 17. Internacion: rechazar UPDATE con egreso anterior
    -- al ingreso.
    -- --------------------------------------------------------

    v_rechazado := FALSE;

    BEGIN
        UPDATE internacion
        SET fecha_egreso = fecha_ingreso - 1
        WHERE id_internacion = 1;
    EXCEPTION
        WHEN check_violation THEN
            v_rechazado := TRUE;
    END;

    IF NOT v_rechazado THEN
        RAISE EXCEPTION 'FALLO prueba 17: se permitió actualizar una fecha de egreso anterior al ingreso.';
    END IF;

    RAISE NOTICE 'OK 17: CHECK rechazó un UPDATE con fecha de egreso inválida.';

    RAISE NOTICE 'FINALIZADO: todas las pruebas de validación finalizaron correctamente.';
END;
$$;

-- Se revierten tanto las inserciones de prueba como la actualización
-- de la internación utilizada en el caso 16.
ROLLBACK;
