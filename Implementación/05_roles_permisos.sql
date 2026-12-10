-- Creación de roles y permisos para la base de datos "Centro-de-Salud"

-- 1. CREACION DE ROLES (permite volver a ejecutar el script)
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_admin') THEN
        EXECUTE 'CREATE ROLE rol_admin';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_medico') THEN
        EXECUTE 'CREATE ROLE rol_medico';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_administrativo') THEN
        EXECUTE 'CREATE ROLE rol_administrativo';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_auditor') THEN
        EXECUTE 'CREATE ROLE rol_auditor';
    END IF;
END $$;

-- 2. CREACION DE USUARIOS (si ya existen, no se recrean ni se cambia su clave)
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'usr_admin_db') THEN
        EXECUTE 'CREATE USER usr_admin_db WITH PASSWORD ''admin123''';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'usr_medico') THEN
        EXECUTE 'CREATE USER usr_medico WITH PASSWORD ''medico123''';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'usr_recepcion') THEN
        EXECUTE 'CREATE USER usr_recepcion WITH PASSWORD ''recepcion123''';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'usr_auditoria') THEN
        EXECUTE 'CREATE USER usr_auditoria WITH PASSWORD ''auditoria123''';
    END IF;
END $$;

-- 3. ASIGNACION DE ROLES A USUARIOS
GRANT rol_admin TO usr_admin_db;
GRANT rol_medico TO usr_medico;
GRANT rol_administrativo TO usr_recepcion;
GRANT rol_auditor TO usr_auditoria;

-- 4. PERMISOS SOBRE LA BASE DE DATOS
GRANT ALL PRIVILEGES ON DATABASE "Centro-de-Salud" TO rol_admin;
GRANT CONNECT ON DATABASE "Centro-de-Salud"
TO rol_medico, rol_administrativo, rol_auditor;

-- 5. PERMISOS SOBRE EL ESQUEMA
GRANT ALL PRIVILEGES ON SCHEMA public TO rol_admin;
GRANT USAGE ON SCHEMA public
TO rol_medico, rol_administrativo, rol_auditor;

-- 6. PROPIEDAD DE LOS OBJETOS
-- Se cambia primero el propietario. Luego se conceden los permisos
-- sobre las tablas y rutinas ya bajo propiedad de rol_admin.
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT c.relname, c.relkind
        FROM pg_class c
        JOIN pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'public'
          AND c.relkind IN ('r', 'p', 'v', 'm', 'S')
    LOOP
        IF r.relkind = 'v' THEN
            EXECUTE format('ALTER VIEW %I OWNER TO rol_admin', r.relname);
        ELSIF r.relkind = 'm' THEN
            EXECUTE format('ALTER MATERIALIZED VIEW %I OWNER TO rol_admin', r.relname);
        ELSIF r.relkind = 'S' THEN
            EXECUTE format('ALTER SEQUENCE %I OWNER TO rol_admin', r.relname);
        ELSIF r.relkind = 'p' THEN
            EXECUTE format('ALTER TABLE %I OWNER TO rol_admin', r.relname);
        ELSE
            EXECUTE format('ALTER TABLE %I OWNER TO rol_admin', r.relname);
        END IF;
    END LOOP;

    FOR r IN
        SELECT p.oid::regprocedure AS firma, p.prokind
        FROM pg_proc p
        JOIN pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = 'public'
    LOOP
        EXECUTE format('ALTER %s %s OWNER TO rol_admin',
            CASE r.prokind WHEN 'p' THEN 'PROCEDURE' ELSE 'FUNCTION' END,
            r.firma);
    END LOOP;
END $$;

ALTER TYPE dias OWNER TO rol_admin;
ALTER TYPE tipoprofesional OWNER TO rol_admin;
ALTER TYPE rolasignacion OWNER TO rol_admin;

-- 7. B.1. ADMINISTRADOR DE BASE DE DATOS
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO rol_admin;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO rol_admin;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO rol_admin;
GRANT EXECUTE ON ALL PROCEDURES IN SCHEMA public TO rol_admin;
GRANT USAGE ON TYPE dias, tipoprofesional, rolasignacion TO rol_admin;

-- 8. B.2. PERSONAL MEDICO
GRANT SELECT, INSERT, UPDATE ON TABLE paciente, historiaclinica TO rol_medico;
GRANT SELECT ON TABLE centro, servicio, tipo_servicio, horarioservicio TO rol_medico;
GRANT EXECUTE ON FUNCTION fn_centros_abiertos_por_servicio(INTEGER) TO rol_medico;
GRANT EXECUTE ON PROCEDURE sp_registrar_alta_paciente(INTEGER, DATE) TO rol_medico;
GRANT USAGE ON TYPE dias TO rol_medico;

-- 9. B.3. PERSONAL ADMINISTRATIVO / RECEPCION
GRANT SELECT, INSERT, UPDATE ON TABLE paciente, internacion TO rol_administrativo;
GRANT SELECT ON TABLE barrio, ciudad, centro, servicio, horarioservicio TO rol_administrativo;
GRANT SELECT ON TABLE vista_pacientes_internados_actuales,
                  vista_oferta_servicios_centro TO rol_administrativo;

-- 10. B.4. AUDITOR / ANALISTA ESTADISTICO
GRANT SELECT ON TABLE vista_pacientes_internados_actuales,
                  vista_oferta_servicios_centro TO rol_auditor;

-- 11. SEGURIDAD: quitar ejecucion publica de las rutinas existentes.
-- Luego se conceden los permisos especificos anteriores y los del administrador.
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS firma, p.prokind
        FROM pg_proc p
        JOIN pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = 'public'
    LOOP
        IF r.prokind = 'p' THEN
            EXECUTE format('REVOKE ALL ON PROCEDURE %s FROM PUBLIC', r.firma);
        ELSE
            EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC', r.firma);
        END IF;
    END LOOP;
END $$;

-- Reafirmar los permisos de ejecucion del administrador despues de la revocacion.
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO rol_admin;
GRANT EXECUTE ON ALL PROCEDURES IN SCHEMA public TO rol_admin;

-- 12. PERMISOS POR DEFECTO PARA OBJETOS FUTUROS CREADOS POR rol_admin
ALTER DEFAULT PRIVILEGES FOR ROLE rol_admin IN SCHEMA public
GRANT ALL PRIVILEGES ON TABLES TO rol_admin;
ALTER DEFAULT PRIVILEGES FOR ROLE rol_admin IN SCHEMA public
GRANT ALL PRIVILEGES ON SEQUENCES TO rol_admin;

-- NOTA DE EJECUCION:
-- Para operaciones administrativas posteriores, usr_admin_db puede ejecutar:
-- SET ROLE rol_admin;
-- y al finalizar:
-- RESET ROLE;
