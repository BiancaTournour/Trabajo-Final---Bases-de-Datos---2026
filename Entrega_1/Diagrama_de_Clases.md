``` mermaid

classDiagram
    direction TB

    class tipoprofesional {
        <<enumeration>>
        Medico
        Enfermero
    }

    class dias {
        <<enumeration>>
        Lunes
        Martes
        Miercoles
        Jueves
        Viernes
        Sabado
        Domingo
    }

    class rolasignacion {
        <<enumeration>>
        Medico_Asistente
        Enfermero_Asistente
    }

    class Provincia {
        +id_provincia: INTEGER PK
        +nombre: VARCHAR
    }

    class Departamento {
        +id_departamento: INTEGER PK
        +nombre: VARCHAR
        +id_provincia: INTEGER FK
    }

    class Ciudad {
        +id_ciudad: INTEGER PK
        +nombre: VARCHAR
        +codigo_postal: INTEGER
        +id_departamento: INTEGER FK
    }

    class Barrio {
        +id_barrio: INTEGER PK
        +nombre: VARCHAR
        +id_ciudad: INTEGER FK
    }

    class Obra_Social {
        +id_obra_social: INTEGER PK
        +nombre: VARCHAR
    }

    class Paciente {
        +dni: INTEGER PK
        +nombre: VARCHAR
        +apellido: VARCHAR
        +domicilio: VARCHAR
        +fecha_nacimiento: DATE
        +id_barrio: INTEGER FK
        +id_obra_social: INTEGER FK
        +nro_afiliado: INTEGER
    }

    class Centro {
        +id_centro: INTEGER PK
        +nombre: VARCHAR
        +direccion: VARCHAR
        +fecha_inauguracion: DATE
        +id_barrio: INTEGER FK
    }

    class HorarioCentro {
        +id_horario_centro: INTEGER PK
        +dia: dias
        +horario_apertura: TIME
        +horario_cierre: TIME
        +id_centro: INTEGER FK
    }

    class Proveedor {
        +nro_matricula: INTEGER PK
        +tipo_profesional: tipoprofesional
        +nombre: VARCHAR
        +apellido: VARCHAR
        +telefono: VARCHAR
        +email: VARCHAR
        +fecha_nacimiento: DATE
    }

    class Especializacion {
        +id_especializacion: INTEGER PK
        +nombre: VARCHAR
    }

    class Proveedor_Especializacion {
        +nro_matricula: INTEGER PK, FK
        +id_especializacion: INTEGER PK, FK
        +fecha_alta: DATE PK
        +fecha_baja: DATE
    }

    class Tipo_Servicio {
        +id_tipo_servicio: INTEGER PK
        +nombre: VARCHAR
        +cant_medicos_asist: INTEGER
        +cant_enferm_asist: INTEGER
        +id_especializacion_requerida: INTEGER FK
        +es_internacion: BOOLEAN
    }

    class Servicio {
        +id_servicio: INTEGER PK
        +id_centro: INTEGER FK
        +id_tipo_servicio: INTEGER FK
        +medico_a_cargo_matricula: INTEGER FK
    }

    class HorarioServicio {
        +id_horario_servicio: INTEGER PK
        +dia: dias
        +horario_apertura: TIME
        +horario_cierre: TIME
        +id_servicio: INTEGER FK
    }

    class AsignacionServicio {
        +id_servicio: INTEGER PK, FK
        +nro_matricula: INTEGER PK, FK
        +rol: rolasignacion
        +fecha_alta: DATE PK
        +fecha_baja: DATE
    }

    class HistoriaClinica {
        +id_historia_clinica: INTEGER PK
        +dia_visita: DATE
        +diagnostico: TEXT
        +tratamiento: TEXT
        +paciente_dni: INTEGER FK
        +id_servicio: INTEGER FK
        +medico_matricula: INTEGER FK
    }

    class Internacion {
        +id_internacion: INTEGER PK
        +fecha_ingreso: DATE
        +fecha_egreso: DATE
        +id_historia_clinica: INTEGER UNIQUE, FK
    }

    Provincia "1" -- "0..*" Departamento
    Departamento "1" -- "0..*" Ciudad
    Ciudad "1" -- "0..*" Barrio

    Barrio "1" -- "0..*" Centro
    Barrio "1" -- "0..*" Paciente

    Obra_Social "0..1" -- "0..*" Paciente

    Centro "1" -- "0..*" HorarioCentro
    Centro "1" -- "0..*" Servicio

    Especializacion "0..1" -- "0..*" Tipo_Servicio : requerida
    Tipo_Servicio "1" -- "0..*" Servicio

    Proveedor "1" -- "0..*" Servicio : medico a cargo

    Servicio "1" -- "0..*" HorarioServicio

    Proveedor "1" -- "0..*" Proveedor_Especializacion
    Especializacion "1" -- "0..*" Proveedor_Especializacion

    Servicio "1" -- "0..*" AsignacionServicio
    Proveedor "1" -- "0..*" AsignacionServicio

    Paciente "1" -- "0..*" HistoriaClinica
    Servicio "1" -- "0..*" HistoriaClinica
    Proveedor "1" -- "0..*" HistoriaClinica : medico

    HistoriaClinica "1" -- "0..1" Internacion

```
