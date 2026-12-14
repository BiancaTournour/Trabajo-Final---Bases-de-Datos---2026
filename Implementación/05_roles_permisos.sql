-- Roles y permisos - Centro de Salud
-- Ejecutar como postgres luego de crear tablas, vistas, funciones y poblado.

-- 1. Roles
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_admin') THEN
        CREATE ROLE rol_admin;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_medico') THEN
        CREATE ROLE rol_medico;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_administrativo') THEN
        CREATE ROLE rol_administrativo;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_auditor') THEN
        CREATE ROLE rol_auditor;
    END IF;
END $$;

-- 2. Usuarios
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'usr_admin_db') THEN
        CREATE USER usr_admin_db WITH PASSWORD 'admin123';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'usr_medico') THEN
        CREATE USER usr_medico WITH PASSWORD 'medico123';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'usr_recepcion') THEN
        CREATE USER usr_recepcion WITH PASSWORD 'recepcion123';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'usr_auditoria') THEN
        CREATE USER usr_auditoria WITH PASSWORD 'auditoria123';
    END IF;
END $$;

-- 3. Asignación de roles
GRANT rol_admin TO usr_admin_db;
GRANT rol_medico TO usr_medico;
GRANT rol_administrativo TO usr_recepcion;
GRANT rol_auditor TO usr_auditoria;

-- 4. Permisos de base de datos y esquema
GRANT ALL PRIVILEGES ON DATABASE "Centro-de-Salud" TO rol_admin;
GRANT CONNECT ON DATABASE "Centro-de-Salud"
TO rol_medico, rol_administrativo, rol_auditor;

GRANT ALL PRIVILEGES ON SCHEMA public TO rol_admin;
GRANT USAGE ON SCHEMA public
TO rol_medico, rol_administrativo, rol_auditor;

-- 5. Revocar EXECUTE a PUBLIC antes de conceder permisos particulares.
-- hacemos esto para evitar que cualquier usuario pueda ejecutar funciones y procedimientos sin autorización.
DO $$
DECLARE
-- r RECORD es una variable que se utiliza para iterar sobre los resultados de la consulta que obtiene todas las funciones y procedimientos en el esquema público.
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS firma, p.prokind
        -- catalogo del sistema de postgres, 
        -- Contiene información sobre las funciones, procedimientos y otras rutinas registradas en la base de datos.
        FROM pg_proc p
        -- pg_namespace es otro catálogo del sistema. 
        -- Contiene información sobre los esquemas.
        -- El JOIN permite relacionar cada función o procedimiento con el esquema al que pertenece.
        JOIN pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = 'public' -- solo rutinas que pertenecen al esquema public
    LOOP
        IF r.prokind = 'p' THEN
            EXECUTE format('REVOKE ALL ON PROCEDURE %s FROM PUBLIC', r.firma);
        ELSE
            EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC', r.firma);
        END IF;
    END LOOP;
END $$;

-- 6. Cambiar propietarios a rol_admin
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT c.relname, c.relkind
        -- contiene información sobre relaciones y objetos como tablas, vistas, secuencias, etc.
        FROM pg_class c
        -- permite identificar a qué esquema pertenece cada objeto.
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
        EXECUTE format(
            'ALTER %s %s OWNER TO rol_admin',
            CASE r.prokind WHEN 'p' THEN 'PROCEDURE' ELSE 'FUNCTION' END,
            r.firma
        );
    END LOOP;
END $$;

ALTER TYPE dias OWNER TO rol_admin;
ALTER TYPE tipoprofesional OWNER TO rol_admin;
ALTER TYPE rolasignacion OWNER TO rol_admin;

-- 7. B.1 Administrador
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO rol_admin;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO rol_admin;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO rol_admin;
GRANT EXECUTE ON ALL PROCEDURES IN SCHEMA public TO rol_admin;
GRANT USAGE ON TYPE dias, tipoprofesional, rolasignacion TO rol_admin;

-- 8. B.2 Personal médico
GRANT SELECT, INSERT, UPDATE ON TABLE paciente, historiaclinica TO rol_medico;
GRANT SELECT ON TABLE centro, servicio, tipo_servicio, horarioservicio TO rol_medico;
GRANT EXECUTE ON FUNCTION fn_centros_abiertos_por_servicio(INTEGER) TO rol_medico;
GRANT EXECUTE ON PROCEDURE sp_registrar_alta_paciente(INTEGER, DATE) TO rol_medico;
GRANT USAGE ON TYPE dias TO rol_medico;

-- 9. B.3 Personal administrativo / recepción
GRANT SELECT, INSERT, UPDATE ON TABLE paciente, internacion TO rol_administrativo;
GRANT SELECT ON TABLE barrio, ciudad, centro, servicio, horarioservicio TO rol_administrativo;
GRANT SELECT ON TABLE vista_pacientes_internados_actuales,
                  vista_oferta_servicios_centro TO rol_administrativo;

-- 10. B.4 Auditor
GRANT SELECT ON TABLE vista_pacientes_internados_actuales,
                  vista_oferta_servicios_centro TO rol_auditor;

-- 11. Privilegios por defecto para objetos futuros creados por rol_admin.
ALTER DEFAULT PRIVILEGES FOR ROLE rol_admin IN SCHEMA public
GRANT ALL PRIVILEGES ON TABLES TO rol_admin;

ALTER DEFAULT PRIVILEGES FOR ROLE rol_admin IN SCHEMA public
GRANT ALL PRIVILEGES ON SEQUENCES TO rol_admin;

ALTER DEFAULT PRIVILEGES FOR ROLE rol_admin IN SCHEMA public
REVOKE EXECUTE ON ROUTINES FROM PUBLIC;

-- Para administrar objetos posteriormente:
-- SET ROLE rol_admin;
-- RESET ROLE;
