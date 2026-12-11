# Diccionario de Datos – BBDD TPFI

---

## Provincia

| Atributo | Descripción | Dominio | Rango | Restricciones | Valor por defecto | PK | FK (tabla referida) |
| :--- | :--- | :--- | :--- | :--- | :--- | :---: | :--- |
| `id_provincia` | Identificador de la provincia | INTEGER | - | PRIMARY KEY | - | X | - |
| `nombre` | Nombre de la provincia | VARCHAR(45) | - | UNIQUE, NOT NULL | - | - | - |

**Restricciones CHECK**

- `CHECK (length(trim(nombre)) > 0)`: rechaza nombres vacíos o con solo espacios.

**Triggers asociados:** ninguno.

---

## Departamento

| Atributo | Descripción | Dominio | Rango | Restricciones | Valor por defecto | PK | FK (tabla referida) |
| :--- | :--- | :--- | :--- | :--- | :--- | :---: | :--- |
| `id_departamento` | Identificador del departamento | INTEGER | - | PRIMARY KEY | - | X | - |
| `nombre` | Nombre del departamento | VARCHAR(45) | - | NOT NULL | - | - | - |
| `id_provincia` | Provincia a la que pertenece | INTEGER | - | NOT NULL | - | - | X (`Provincia`) |

**Restricciones CHECK**

- `CHECK (length(trim(nombre)) > 0)`: rechaza nombres vacíos o con solo espacios.

**Triggers asociados:** ninguno.

---

## Ciudad

| Atributo | Descripción | Dominio | Rango | Restricciones | Valor por defecto | PK | FK (tabla referida) |
| :--- | :--- | :--- | :--- | :--- | :--- | :---: | :--- |
| `id_ciudad` | Identificador de la ciudad | INTEGER | - | PRIMARY KEY | - | X | - |
| `nombre` | Nombre de la ciudad | VARCHAR(45) | - | NOT NULL | - | - | - |
| `codigo_postal` | Código postal identificador de la ciudad | INTEGER | 1000 < x < 9432 | UNIQUE, NOT NULL | - | - | - |
| `id_departamento` | Departamento al que pertenece | INTEGER | - | NOT NULL | - | - | X (`Departamento`) |

**Restricciones CHECK**

- `CHECK (length(trim(nombre)) > 0)`: rechaza nombres vacíos o con solo espacios.
- `CHECK (codigo_postal > 1000 AND codigo_postal < 9432)`: limita el código postal al rango establecido.

**Triggers asociados:** ninguno.

---

## Barrio

| Atributo | Descripción | Dominio | Rango | Restricciones | Valor por defecto | PK | FK (tabla referida) |
| :--- | :--- | :--- | :--- | :--- | :--- | :---: | :--- |
| `id_barrio` | Identificador del barrio | INTEGER | - | PRIMARY KEY | - | X | - |
| `nombre` | Nombre del barrio | VARCHAR(45) | - | NOT NULL | - | - | - |
| `id_ciudad` | Ciudad a la que pertenece | INTEGER | - | NOT NULL | - | - | X (`Ciudad`) |

**Restricciones CHECK**

- `CHECK (length(trim(nombre)) > 0)`: rechaza nombres vacíos o con solo espacios.

**Triggers asociados:** ninguno.

---

## Obra_Social

| Atributo | Descripción | Dominio | Rango | Restricciones | Valor por defecto | PK | FK (tabla referida) |
| :--- | :--- | :--- | :--- | :--- | :--- | :---: | :--- |
| `id_obra_social` | Identificador de la obra social | INTEGER | - | PRIMARY KEY | - | X | - |
| `nombre` | Nombre de la obra social | VARCHAR(20) | - | UNIQUE, NOT NULL | - | - | - |

**Restricciones CHECK**

- `CHECK (length(trim(nombre)) > 0)`: rechaza nombres vacíos o con solo espacios.

**Triggers asociados:** ninguno.

---

## Paciente

| Atributo | Descripción | Dominio | Rango | Restricciones | Valor por defecto | PK | FK (tabla referida) |
| :--- | :--- | :--- | :--- | :--- | :--- | :---: | :--- |
| `dni` | Documento nacional de identidad | INTEGER | 1.000.000 a 99.999.999 | PRIMARY KEY | - | X | - |
| `nombre` | Nombre del paciente | VARCHAR(50) | - | NOT NULL | - | - | - |
| `apellido` | Apellido del paciente | VARCHAR(30) | - | NOT NULL | - | - | - |
| `domicilio` | Domicilio del paciente | VARCHAR(50) | - | NOT NULL | - | - | - |
| `fecha_nacimiento` | Fecha de nacimiento del paciente | DATE | <= fecha actual | NOT NULL | - | - | - |
| `id_barrio` | Barrio del paciente | INTEGER | - | NOT NULL | - | - | X (`Barrio`) |
| `id_obra_social` | Obra social del paciente | INTEGER | - | NULL permitido | NULL | - | X (`Obra_Social`) |
| `nro_afiliado` | Número de afiliado a la obra social | INTEGER | - | NULL permitido; obligatorio si hay obra social | NULL | - | - |

**Restricciones CHECK**

- `CHECK (dni BETWEEN 1000000 AND 99999999)`: restringe el DNI al rango establecido.
- `CHECK (fecha_nacimiento <= CURRENT_DATE)`: impide registrar fechas de nacimiento futuras.
- `CHECK ((id_obra_social IS NULL AND nro_afiliado IS NULL) OR (id_obra_social IS NOT NULL AND nro_afiliado IS NOT NULL))`: si no hay obra social, `nro_afiliado` debe ser NULL; si la hay, es obligatorio.

**Triggers asociados:** ninguno.

---

## Centro

| Atributo | Descripción | Dominio | Rango | Restricciones | Valor por defecto | PK | FK (tabla referida) |
| :--- | :--- | :--- | :--- | :--- | :--- | :---: | :--- |
| `id_centro` | Identificador del centro de salud | INTEGER | - | PRIMARY KEY | - | X | - |
| `nombre` | Nombre del centro de salud | VARCHAR(50) | - | NOT NULL | - | - | - |
| `direccion` | Dirección del centro de salud | VARCHAR(30) | - | NOT NULL | - | - | - |
| `fecha_inauguracion` | Fecha de inauguración del centro | DATE | <= fecha actual | NOT NULL | - | - | - |
| `id_barrio` | Barrio al que pertenece | INTEGER | - | NOT NULL | - | - | X (`Barrio`) |

**Restricciones CHECK**

- `CHECK (length(trim(nombre)) > 0 AND length(trim(direccion)) > 0)`: rechaza nombres o direcciones vacíos.
- `CHECK (fecha_inauguracion <= CURRENT_DATE)`: impide registrar fechas de inauguración futuras.

**Triggers asociados:** ninguno.

---

## HorarioCentro

| Atributo | Descripción | Dominio | Rango | Restricciones | Valor por defecto | PK | FK (tabla referida) |
| :--- | :--- | :--- | :--- | :--- | :--- | :---: | :--- |
| `id_horario_centro` | Identificador del horario del centro | INTEGER | - | PRIMARY KEY | - | X | - |
| `dia` | Día de la semana | dias (`<<Enum>>`) | Lunes a Domingo | NOT NULL | - | - | - |
| `horario_apertura` | Horario de apertura del día | TIME | 00:00:00 a 23:59:59 | NOT NULL | - | - | - |
| `horario_cierre` | Horario de cierre del día | TIME | 00:00:00 a 23:59:59 | NOT NULL | - | - | - |
| `id_centro` | Centro al que pertenece el horario | INTEGER | - | NOT NULL | - | - | X (`Centro`) |

**Restricciones CHECK**

- `CHECK (horario_apertura <> horario_cierre)`: impide registrar horarios cuya apertura y cierre sean iguales. Se permiten franjas que atraviesan la medianoche.

**Triggers asociados**

| Trigger | Descripción | Operaciones vinculadas |
| :--- | :--- | :--- |
| `tgr_horario_centro_sin_superposicion` | Impide registrar franjas horarias que se superpongan con otras del mismo centro. La validación contempla horarios que continúan durante la madrugada y cruces entre días consecutivos, incluido el paso de domingo a lunes. | INSERT, UPDATE |

---

## HorarioServicio

| Atributo | Descripción | Dominio | Rango | Restricciones | Valor por defecto | PK | FK (tabla referida) |
| :--- | :--- | :--- | :--- | :--- | :--- | :---: | :--- |
| `id_horario_servicio` | Identificador del horario del servicio | INTEGER | - | PRIMARY KEY | - | X | - |
| `dia` | Día de la semana | dias (`<<Enum>>`) | Lunes a Domingo | NOT NULL | - | - | - |
| `horario_apertura` | Horario de apertura del servicio | TIME | 00:00:00 a 23:59:59 | NOT NULL | - | - | - |
| `horario_cierre` | Horario de cierre del servicio | TIME | 00:00:00 a 23:59:59 | NOT NULL | - | - | - |
| `id_servicio` | Servicio al que pertenece el horario | INTEGER | - | NOT NULL | - | - | X (`Servicio`) |

**Restricciones CHECK**

- `CHECK (horario_apertura <> horario_cierre)`: impide registrar horarios cuya apertura y cierre sean iguales. Se permiten franjas que atraviesan la medianoche.

**Triggers asociados**

| Trigger | Descripción | Operaciones vinculadas |
| :--- | :--- | :--- |
| `tgr_horario_servicio_sin_superposicion` | Impide registrar franjas horarias que se superpongan con otras del mismo servicio. La validación contempla horarios que continúan durante la madrugada y cruces entre días consecutivos, incluido el paso de domingo a lunes. | INSERT, UPDATE |

---

## Proveedor

| Atributo | Descripción | Dominio | Rango | Restricciones | Valor por defecto | PK | FK (tabla referida) |
| :--- | :--- | :--- | :--- | :--- | :--- | :---: | :--- |
| `nro_matricula` | Número de matrícula del profesional | INTEGER | > 0 | PRIMARY KEY | - | X | - |
| `tipo_profesional` | Título del profesional (médico o enfermero) | tipoprofesional (`<<Enum>>`) | Médico, Enfermero | NOT NULL | - | - | - |
| `nombre` | Nombre del profesional | VARCHAR(30) | - | NOT NULL | - | - | - |
| `apellido` | Apellido del profesional | VARCHAR(30) | - | NOT NULL | - | - | - |
| `telefono` | Teléfono del profesional | VARCHAR(20) | - | NOT NULL | - | - | - |
| `email` | Email del profesional | VARCHAR(30) | Formato usuario@dominio | NOT NULL | - | - | - |
| `fecha_nacimiento` | Fecha de nacimiento del profesional | DATE | <= fecha actual | NOT NULL | - | - | - |

**Restricciones CHECK**

- `CHECK (nro_matricula > 0)`: exige que la matrícula sea un número positivo.
- `CHECK (length(trim(nombre)) > 0 AND length(trim(apellido)) > 0)`: rechaza nombres y apellidos vacíos.
- `CHECK (email LIKE '%@%.%')`: exige que el email contenga el formato básico de usuario, arroba y dominio.
- `CHECK (fecha_nacimiento <= CURRENT_DATE)`: impide registrar fechas de nacimiento futuras.

**Triggers asociados**

| Trigger | Descripción | Operaciones vinculadas |
| :--- | :--- | :--- |
| `tgr_proveedor_impedir_eliminacion_con_historial` | Impide eliminar un profesional que tenga historias clínicas registradas como médico, servicios a su cargo, asignaciones a servicios o especializaciones registradas. | DELETE |

---

## Especializacion

| Atributo | Descripción | Dominio | Rango | Restricciones | Valor por defecto | PK | FK (tabla referida) |
| :--- | :--- | :--- | :--- | :--- | :--- | :---: | :--- |
| `id_especializacion` | Identificador de la especialización | INTEGER | - | PRIMARY KEY | - | X | - |
| `nombre` | Nombre de la especialización | VARCHAR(40) | - | UNIQUE, NOT NULL | - | - | - |

**Restricciones CHECK**

- `CHECK (length(trim(nombre)) > 0)`: rechaza nombres vacíos o con solo espacios.

**Triggers asociados:** ninguno.

---

## Proveedor_Especializacion

| Atributo | Descripción | Dominio | Rango | Restricciones | Valor por defecto | PK | FK (tabla referida) |
| :--- | :--- | :--- | :--- | :--- | :--- | :---: | :--- |
| `nro_matricula` | Matrícula del profesional que posee la especialización | INTEGER | - | NOT NULL | - | X | X (`Proveedor`) |
| `id_especializacion` | Especialización que posee el profesional | INTEGER | - | NOT NULL | - | X | X (`Especializacion`) |
| `fecha_alta` | Fecha desde la que el profesional posee la especialización | DATE | - | NOT NULL | CURRENT_DATE | X | - |
| `fecha_baja` | Fecha en que finaliza la vigencia de la especialización | DATE | NULL permitido; si tiene valor, debe ser >= fecha_alta | NULL permitido | NULL | - | - |

La clave primaria compuesta `PRIMARY KEY (nro_matricula, id_especializacion, fecha_alta)` permite registrar distintos períodos de vigencia para una misma especialización y profesional.

**Restricciones CHECK**

- `CHECK (fecha_baja IS NULL OR fecha_baja >= fecha_alta)`: garantiza que la fecha de baja no sea anterior a la fecha de alta.

**Triggers asociados:** ninguno.

---

## Tipo_Servicio

| Atributo | Descripción | Dominio | Rango | Restricciones | Valor por defecto | PK | FK (tabla referida) |
| :--- | :--- | :--- | :--- | :--- | :--- | :---: | :--- |
| `id_tipo_servicio` | Identificador del tipo de servicio | INTEGER | - | PRIMARY KEY | - | X | - |
| `nombre` | Nombre del tipo de servicio | VARCHAR(50) | - | UNIQUE, NOT NULL | - | - | - |
| `cant_medicos_asist` | Cantidad prevista de médicos asistentes para el tipo de servicio | INTEGER | >= 0 | NOT NULL | - | - | - |
| `cant_enferm_asist` | Cantidad prevista de enfermeros asistentes para el tipo de servicio | INTEGER | >= 0 | NOT NULL | - | - | - |
| `id_especializacion_requerida` | Especialización requerida para el tipo de servicio | INTEGER | - | NULL permitido | NULL | - | X (`Especializacion`) |
| `es_internacion` | Indica si el tipo de servicio corresponde a internación | BOOLEAN | TRUE / FALSE | NOT NULL | FALSE | - | - |

**Restricciones CHECK**

- `CHECK (length(trim(nombre)) > 0)`: rechaza nombres vacíos o con solo espacios.
- `CHECK (cant_medicos_asist >= 0 AND cant_enferm_asist >= 0)`: impide registrar cantidades negativas de profesionales asistentes.

**Triggers asociados**

| Trigger | Descripción | Operaciones vinculadas |
| :--- | :--- | :--- |
| `tgr_tipo_servicio_impedir_cambios` | Impide modificar la cantidad prevista de médicos asistentes, la cantidad prevista de enfermeros asistentes, la especialización requerida o la condición de internación cuando ya existen servicios creados para ese tipo de servicio. | UPDATE |

**Aclaración:** Las cantidades de médicos y enfermeros asistentes se conservan como datos descriptivos de la dotación prevista. No se utiliza un trigger para imponer un límite máximo de profesionales asignados.

---

## Servicio

| Atributo | Descripción | Dominio | Rango | Restricciones | Valor por defecto | PK | FK (tabla referida) |
| :--- | :--- | :--- | :--- | :--- | :--- | :---: | :--- |
| `id_servicio` | Identificador del servicio | INTEGER | - | PRIMARY KEY | - | X | - |
| `id_centro` | Centro donde funciona el servicio | INTEGER | - | NOT NULL | - | - | X (`Centro`) |
| `id_tipo_servicio` | Identificador del tipo de servicio | INTEGER | - | NOT NULL | - | - | X (`Tipo_Servicio`) |
| `medico_a_cargo_matricula` | Matrícula del médico a cargo | INTEGER | - | NOT NULL | - | - | X (`Proveedor`) |

**Restricciones CHECK:** ninguna.

**Triggers asociados**

| Trigger | Descripción | Operaciones vinculadas |
| :--- | :--- | :--- |
| `tgr_servicio_medico_a_cargo_valido` | Verifica que el profesional designado como médico a cargo sea de tipo Médico. Además, cuando el tipo de servicio requiere una especialización, comprueba que el médico posea dicha especialización vigente a la fecha actual. | INSERT, UPDATE |
| `tgr_servicio_impedir_cambios` | Impide modificar el centro o el tipo de servicio cuando existen horarios, asignaciones o historias clínicas relacionadas con el servicio. | UPDATE |

---

## AsignacionServicio

| Atributo | Descripción | Dominio | Rango | Restricciones | Valor por defecto | PK | FK (tabla referida) |
| :--- | :--- | :--- | :--- | :--- | :--- | :---: | :--- |
| `id_servicio` | Servicio al que se asigna el profesional | INTEGER | - | NOT NULL | - | X | X (`Servicio`) |
| `nro_matricula` | Matrícula del profesional asignado | INTEGER | - | NOT NULL | - | X | X (`Proveedor`) |
| `rol` | Rol que cumple el profesional en el servicio | rolasignacion (`<<Enum>>`) | Medico_Asistente, Enfermero_Asistente | NOT NULL | - | - | - |
| `fecha_alta` | Fecha desde la que comienza la asignación | DATE | - | NOT NULL | CURRENT_DATE | X | - |
| `fecha_baja` | Fecha en que finaliza la asignación | DATE | NULL permitido; si tiene valor, debe ser >= fecha_alta | NULL permitido | NULL | - | - |

La clave primaria compuesta `PRIMARY KEY (id_servicio, nro_matricula, fecha_alta)` permite registrar distintos períodos de asignación para un mismo profesional y servicio.

**Restricciones CHECK**

- `CHECK (fecha_baja IS NULL OR fecha_baja >= fecha_alta)`: garantiza que la fecha de baja no sea anterior a la fecha de alta.

**Triggers asociados**

| Trigger | Descripción | Operaciones vinculadas |
| :--- | :--- | :--- |
| `tgr_asignacion_servicio_profesional_valido` | Verifica que el rol coincida con el tipo de profesional, que el profesional no sea simultáneamente el médico a cargo del servicio y que posea registrada la especialización requerida por el tipo de servicio, cuando corresponda. | INSERT, UPDATE |

**Aclaración:** Se eliminaron los triggers que imponían cupos máximos de profesionales y los que impedían registrar bajas de asignaciones. La finalización de una asignación se representa mediante `fecha_baja`.

---

## HistoriaClinica

| Atributo | Descripción | Dominio | Rango | Restricciones | Valor por defecto | PK | FK (tabla referida) |
| :--- | :--- | :--- | :--- | :--- | :--- | :---: | :--- |
| `id_historia_clinica` | Identificador de la historia clínica | INTEGER | - | PRIMARY KEY | - | X | - |
| `dia_visita` | Día en que el paciente visitó el centro | DATE | <= fecha actual | NOT NULL | - | - | - |
| `diagnostico` | Diagnóstico indicado al paciente | TEXT | - | NOT NULL | - | - | - |
| `tratamiento` | Tratamiento indicado al paciente | TEXT | - | NOT NULL | - | - | - |
| `paciente_dni` | Paciente atendido | INTEGER | 1.000.000 a 99.999.999 | NOT NULL | - | - | X (`Paciente`) |
| `id_servicio` | Servicio utilizado en la visita | INTEGER | - | NOT NULL | - | - | X (`Servicio`) |
| `medico_matricula` | Matrícula del médico que atendió al paciente | INTEGER | - | NOT NULL | - | - | X (`Proveedor`) |

**Restricciones CHECK**

- `CHECK (dia_visita <= CURRENT_DATE)`: impide registrar visitas con fechas futuras.
- `CHECK (length(trim(diagnostico)) > 0 AND length(trim(tratamiento)) > 0)`: rechaza diagnósticos o tratamientos vacíos.

**Triggers asociados**

| Trigger | Descripción | Operaciones vinculadas |
| :--- | :--- | :--- |
| `tgr_historia_clinica_medico_valido` | Verifica que el profesional que atiende sea de tipo Médico y que esté a cargo del servicio o tenga una asignación vigente como médico asistente en la fecha de la visita. | INSERT, UPDATE |

---

## Internacion

| Atributo | Descripción | Dominio | Rango | Restricciones | Valor por defecto | PK | FK (tabla referida) |
| :--- | :--- | :--- | :--- | :--- | :--- | :---: | :--- |
| `id_internacion` | Identificador de la internación | INTEGER | - | PRIMARY KEY | - | X | - |
| `fecha_ingreso` | Fecha de ingreso al establecimiento | DATE | <= fecha actual | NOT NULL | - | - | - |
| `fecha_egreso` | Fecha de egreso (NULL mientras el paciente siga internado) | DATE | >= fecha_ingreso y <= fecha actual | NULL permitido | NULL | - | - |
| `id_historia_clinica` | Historia clínica que originó la internación | INTEGER | - | UNIQUE, NOT NULL | - | - | X (`HistoriaClinica`) |

**Restricciones CHECK**

- `CHECK (fecha_ingreso <= CURRENT_DATE AND (fecha_egreso IS NULL OR (fecha_egreso >= fecha_ingreso AND fecha_egreso <= CURRENT_DATE)))`: impide registrar fechas de ingreso futuras y garantiza que la fecha de egreso no sea anterior al ingreso ni posterior a la fecha actual.

**Restricciones UNIQUE**

- `UNIQUE (id_historia_clinica)`: garantiza que una historia clínica no pueda estar asociada a más de una internación.

**Triggers asociados**

| Trigger | Descripción | Operaciones vinculadas |
| :--- | :--- | :--- |
| `tgr_internacion_servicio_valido` | Verifica que la historia clínica asociada corresponda a un servicio cuyo tipo tenga `es_internacion = TRUE`. | INSERT, UPDATE |
| `tgr_internacion_sin_superposicion` | Impide que un mismo paciente tenga dos internaciones cuyos períodos se superpongan, incluyendo internaciones que continúan abiertas (`fecha_egreso IS NULL`). | INSERT, UPDATE |