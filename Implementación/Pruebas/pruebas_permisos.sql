-- PRUEBAS DE ROLES Y PERMISOS
-- Ejecutar como postgres, después de 00 a 05, en una sola sesión.
-- El ROLLBACK final revierte los cambios de prueba.

BEGIN;

CREATE TEMP TABLE resultados (
    nro SERIAL,
    usuario TEXT,
    prueba TEXT,
    esperado TEXT,
    resultado TEXT,
    detalle TEXT
);

CREATE FUNCTION pg_temp.probar(
    p_usuario TEXT,
    p_prueba TEXT,
    p_sql TEXT,
    p_esperado TEXT,
    p_rol_efectivo TEXT DEFAULT NULL
)
RETURNS VOID AS $$
DECLARE
    v_ok BOOLEAN;
    v_detalle TEXT;
BEGIN
    EXECUTE format('SET LOCAL ROLE %I', p_usuario);

    IF p_rol_efectivo IS NOT NULL THEN
        EXECUTE format('SET LOCAL ROLE %I', p_rol_efectivo);
    END IF;

    BEGIN
        EXECUTE p_sql;
        v_ok := (p_esperado = 'PERMITIDO');
        v_detalle := CASE WHEN v_ok
            THEN 'La sentencia se ejecutó correctamente.'
            ELSE 'La sentencia se ejecutó, pero debía ser denegada.'
        END;
    EXCEPTION
        WHEN insufficient_privilege THEN
            v_ok := (p_esperado = 'DENEGADO');
            v_detalle := SQLERRM;

        WHEN OTHERS THEN
            v_ok := FALSE;
            v_detalle := 'Error distinto al esperado: ' || SQLERRM;
    END;

    RESET ROLE;

    INSERT INTO resultados(usuario, prueba, esperado, resultado, detalle)
    VALUES (
        p_usuario, p_prueba, p_esperado,
        CASE WHEN v_ok THEN 'OK' ELSE 'FALLO' END,
        v_detalle
    );
END;
$$ LANGUAGE plpgsql;

DO $$
DECLARE
    v_id_internacion INTEGER;
    v_sql TEXT;
BEGIN
    -- B.1 Administrador: DML, DDL y DCL.
    PERFORM pg_temp.probar('usr_admin_db', 'SELECT sobre historiaclinica',
        'SELECT * FROM historiaclinica', 'PERMITIDO');

    PERFORM pg_temp.probar('usr_admin_db', 'INSERT sobre paciente',
        'INSERT INTO paciente (dni, nombre, apellido, domicilio, fecha_nacimiento, id_barrio)
         SELECT 99999998, ''Prueba'', ''Admin'', ''Calle de prueba'',
                DATE ''1990-01-01'', MIN(id_barrio) FROM barrio',
        'PERMITIDO', 'rol_admin');

    PERFORM pg_temp.probar('usr_admin_db', 'UPDATE sobre paciente',
        'UPDATE paciente SET domicilio = domicilio WHERE false',
        'PERMITIDO', 'rol_admin');

    PERFORM pg_temp.probar('usr_admin_db', 'DELETE sobre paciente',
        'DELETE FROM paciente WHERE false',
        'PERMITIDO', 'rol_admin');

    PERFORM pg_temp.probar('usr_admin_db', 'CREATE TABLE',
        'CREATE TABLE prueba_admin (id INTEGER)',
        'PERMITIDO', 'rol_admin');

    PERFORM pg_temp.probar('usr_admin_db', 'ALTER TABLE de prueba',
        'ALTER TABLE prueba_admin ADD COLUMN descripcion TEXT',
        'PERMITIDO', 'rol_admin');

    PERFORM pg_temp.probar('usr_admin_db', 'DROP TABLE de prueba',
        'DROP TABLE prueba_admin',
        'PERMITIDO', 'rol_admin');


    -- B.2 Personal médico.
    PERFORM pg_temp.probar('usr_medico', 'SELECT sobre paciente',
        'SELECT * FROM paciente', 'PERMITIDO');

    PERFORM pg_temp.probar('usr_medico', 'INSERT sobre historiaclinica',
        'INSERT INTO historiaclinica
         (id_historia_clinica, dia_visita, diagnostico, tratamiento,
          paciente_dni, id_servicio, medico_matricula)
         SELECT 99999998, dia_visita, diagnostico, tratamiento,
                paciente_dni, id_servicio, medico_matricula
         FROM historiaclinica WHERE false',
        'PERMITIDO');

    PERFORM pg_temp.probar('usr_medico', 'UPDATE sobre historiaclinica',
        'UPDATE historiaclinica SET tratamiento = tratamiento WHERE false',
        'PERMITIDO');

    PERFORM pg_temp.probar('usr_medico', 'UPDATE sobre paciente',
        'UPDATE paciente SET domicilio = domicilio WHERE false',
        'PERMITIDO');

    PERFORM pg_temp.probar('usr_medico', 'SELECT sobre centro',
        'SELECT * FROM centro', 'PERMITIDO');

    PERFORM pg_temp.probar('usr_medico', 'SELECT sobre servicio',
        'SELECT * FROM servicio', 'PERMITIDO');

    PERFORM pg_temp.probar('usr_medico', 'SELECT sobre tipo_servicio',
        'SELECT * FROM tipo_servicio', 'PERMITIDO');

    PERFORM pg_temp.probar('usr_medico', 'SELECT sobre horarioservicio',
        'SELECT * FROM horarioservicio', 'PERMITIDO');

    PERFORM pg_temp.probar('usr_medico', 'Ejecutar fn_centros_abiertos_por_servicio',
        'SELECT * FROM fn_centros_abiertos_por_servicio(11)', 'PERMITIDO');

    SELECT MIN(id_internacion)
    INTO v_id_internacion
    FROM internacion
    WHERE fecha_egreso IS NULL
      AND fecha_ingreso <= CURRENT_DATE;

    IF v_id_internacion IS NOT NULL THEN
        v_sql := format(
            'CALL sp_registrar_alta_paciente(%s, CURRENT_DATE)',
            v_id_internacion
        );
        PERFORM pg_temp.probar(
            'usr_medico', 'Ejecutar sp_registrar_alta_paciente',
            v_sql, 'PERMITIDO'
        );
    ELSE
        INSERT INTO resultados(usuario, prueba, esperado, resultado, detalle)
        VALUES ('usr_medico', 'Ejecutar sp_registrar_alta_paciente',
                'PERMITIDO', 'FALLO',
                'No hay internaciones activas para probar el procedimiento.');
    END IF;

    PERFORM pg_temp.probar('usr_medico', 'DELETE sobre historiaclinica',
        'DELETE FROM historiaclinica WHERE false', 'DENEGADO');

    PERFORM pg_temp.probar('usr_medico', 'SELECT directo sobre horariocentro',
        'SELECT * FROM horariocentro', 'DENEGADO');

    PERFORM pg_temp.probar('usr_medico', 'Ejecutar sp_registrar_atencion_paciente',
        'CALL sp_registrar_atencion_paciente(
            99999999, CURRENT_DATE, ''Prueba'', ''Prueba'',
            30000001, 1, 1001
        )',
        'DENEGADO');


    -- B.3 Personal administrativo / recepción.
    PERFORM pg_temp.probar('usr_recepcion', 'SELECT sobre paciente',
        'SELECT * FROM paciente', 'PERMITIDO');

    PERFORM pg_temp.probar('usr_recepcion', 'INSERT sobre paciente',
        'INSERT INTO paciente (dni, nombre, apellido, domicilio, fecha_nacimiento, id_barrio)
         SELECT 99999996, ''Prueba'', ''Recepcion'', ''Calle de prueba'',
                DATE ''1990-01-01'', MIN(id_barrio) FROM barrio',
        'PERMITIDO');

    PERFORM pg_temp.probar('usr_recepcion', 'UPDATE sobre paciente',
        'UPDATE paciente SET domicilio = domicilio WHERE false',
        'PERMITIDO');

    PERFORM pg_temp.probar('usr_recepcion', 'SELECT sobre internacion',
        'SELECT * FROM internacion', 'PERMITIDO');

    PERFORM pg_temp.probar('usr_recepcion', 'INSERT sobre internacion',
        'INSERT INTO internacion
         (id_internacion, fecha_ingreso, fecha_egreso, id_historia_clinica)
         SELECT 99999996, CURRENT_DATE, NULL, 1 WHERE false',
        'PERMITIDO');

    PERFORM pg_temp.probar('usr_recepcion', 'UPDATE sobre internacion',
        'UPDATE internacion SET fecha_egreso = fecha_egreso WHERE false',
        'PERMITIDO');

    PERFORM pg_temp.probar('usr_recepcion', 'SELECT sobre barrio',
        'SELECT * FROM barrio', 'PERMITIDO');

    PERFORM pg_temp.probar('usr_recepcion', 'SELECT sobre ciudad',
        'SELECT * FROM ciudad', 'PERMITIDO');

    PERFORM pg_temp.probar('usr_recepcion', 'SELECT sobre centro',
        'SELECT * FROM centro', 'PERMITIDO');

    PERFORM pg_temp.probar('usr_recepcion', 'SELECT sobre servicio',
        'SELECT * FROM servicio', 'PERMITIDO');

    PERFORM pg_temp.probar('usr_recepcion', 'SELECT sobre horarioservicio',
        'SELECT * FROM horarioservicio', 'PERMITIDO');

    PERFORM pg_temp.probar('usr_recepcion', 'SELECT sobre vista_pacientes_internados_actuales',
        'SELECT * FROM vista_pacientes_internados_actuales', 'PERMITIDO');

    PERFORM pg_temp.probar('usr_recepcion', 'SELECT sobre vista_oferta_servicios_centro',
        'SELECT * FROM vista_oferta_servicios_centro', 'PERMITIDO');

    PERFORM pg_temp.probar('usr_recepcion', 'SELECT sobre historiaclinica',
        'SELECT * FROM historiaclinica', 'DENEGADO');


    -- B.4 Auditor.
    PERFORM pg_temp.probar('usr_auditoria', 'SELECT sobre vista_pacientes_internados_actuales',
        'SELECT * FROM vista_pacientes_internados_actuales', 'PERMITIDO');

    PERFORM pg_temp.probar('usr_auditoria', 'SELECT sobre vista_oferta_servicios_centro',
        'SELECT * FROM vista_oferta_servicios_centro', 'PERMITIDO');

    PERFORM pg_temp.probar('usr_auditoria', 'SELECT directo sobre paciente',
        'SELECT * FROM paciente', 'DENEGADO');

    PERFORM pg_temp.probar('usr_auditoria', 'SELECT directo sobre internacion',
        'SELECT * FROM internacion', 'DENEGADO');

    PERFORM pg_temp.probar('usr_auditoria', 'INSERT sobre paciente',
        'INSERT INTO paciente
         (dni, nombre, apellido, domicilio, fecha_nacimiento, id_barrio)
         SELECT 99999997, ''Prueba'', ''Auditor'', ''Calle de prueba'',
                DATE ''1990-01-01'', MIN(id_barrio) FROM barrio',
        'DENEGADO');

    PERFORM pg_temp.probar('usr_auditoria', 'UPDATE sobre paciente',
        'UPDATE paciente SET domicilio = domicilio WHERE false', 'DENEGADO');

    PERFORM pg_temp.probar('usr_auditoria', 'DELETE sobre paciente',
        'DELETE FROM paciente WHERE false', 'DENEGADO');


    -- DCL del administrador al final: así no altera las pruebas
    -- anteriores que verifican que el auditor no accede a tablas.
    PERFORM pg_temp.probar('usr_admin_db', 'GRANT SELECT a rol_auditor',
    $q$
        DO $bloque$
        BEGIN
            EXECUTE 'GRANT SELECT ON paciente TO rol_auditor';

            IF NOT has_table_privilege(
                'rol_auditor', 'paciente', 'SELECT'
            ) THEN
                RAISE EXCEPTION 'El GRANT no tuvo efecto'
                    USING ERRCODE = '42501';
            END IF;
        END;
        $bloque$;
    $q$,
    'PERMITIDO', 'rol_admin');
END $$;

SELECT nro, usuario, prueba, esperado, resultado, detalle
FROM resultados
ORDER BY nro;

SELECT
    COUNT(*) AS total_pruebas,
    COUNT(*) FILTER (WHERE resultado = 'OK') AS pruebas_correctas,
    COUNT(*) FILTER (WHERE resultado = 'FALLO') AS pruebas_fallidas
FROM resultados;

ROLLBACK;
