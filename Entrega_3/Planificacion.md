# Planificación

## Proyecto: Centro de Salud

Esta entrega define la tercera sección del Trabajo Final del proyecto **Centro de Salud**, correspondiente a la materia **Bases de Datos 2026**. Se detallan las consultas, vistas, restricciones, triggers, procedimientos almacenados y funciones implementados, junto con la definición de roles y permisos, el plan de poblado de la base de datos y el plan de testing.

## A. Consultas, vistas, restricciones, triggers y procedimientos almacenados/funciones

### A.1. Consultas

#### Consulta A: Cantidad de pacientes con un diagnóstico determinado por ciudad

**Objetivo:** obtener la cantidad de pacientes que presentan un diagnóstico específico en cada ciudad.

**Implementación:** se implementó mediante la función `FN_Cantidad_Pacientes_Por_Diagnostico(p_diagnostico TEXT)`. Recibe como parámetro el diagnóstico buscado y relaciona las tablas `HistoriaClinica → Paciente → Barrio → Ciudad` mediante `JOIN`. Se utiliza `COUNT(DISTINCT p.dni)` para contar pacientes únicos, evitando contabilizar varias veces a un mismo paciente que tenga más de una historia clínica con ese diagnóstico. Los resultados se agrupan por ciudad y se ordenan alfabéticamente.

#### Consulta B: Centros de salud que ofrecen un servicio determinado y están abiertos al momento de la consulta

**Objetivo:** identificar los centros que ofrecen un tipo de servicio específico y se encuentran abiertos en el momento de ejecución de la consulta.

**Implementación:** se implementó mediante la función `FN_Centros_Abiertos_Por_Servicio(p_id_tipo_servicio INTEGER)`. Recibe como parámetro el identificador del tipo de servicio buscado. Se relacionan las tablas `Tipo_Servicio → Servicio → Centro → HorarioServicio` y `HorarioCentro` mediante `JOIN`.

La función comprueba que el tipo de servicio coincida con el parámetro recibido y que tanto el horario del servicio como el horario del centro incluyan el día y la hora actuales. La hora de apertura es inclusiva y la de cierre exclusiva. Se utiliza `DISTINCT` para evitar repetir centros cuando existan varias combinaciones de horarios. Los resultados se ordenan por nombre del centro.

La función utiliza `CURRENT_DATE` y `CURRENT_TIME`, por lo que la interpretación del día y la hora depende de la zona horaria configurada para la sesión de PostgreSQL. Para obtener resultados correspondientes a Argentina, la sesión debe utilizar la zona horaria correspondiente.

#### Consulta C: Médico con mayor cantidad de pacientes atendidos en cada centro, organizado por barrio

**Objetivo:** determinar qué médico atendió a más pacientes distintos en cada centro de salud, organizando los resultados por barrio.

**Implementación:** se implementó mediante la función `FN_Medicos_Con_Mas_Atenciones()`. Se relacionan las tablas `HistoriaClinica → Proveedor → Servicio → Centro → Barrio`, utilizando `HistoriaClinica.medico_matricula`, `HistoriaClinica.id_servicio`, `Servicio.id_centro` y `Centro.id_barrio`.

Se filtran los profesionales cuyo `tipo_profesional` sea `Medico` y se utiliza `COUNT(DISTINCT hc.paciente_dni)` para contar pacientes únicos por médico y centro. Mediante una consulta auxiliar y la función de ventana `RANK()` se determina el máximo de cada centro, conservando los empates. Los resultados incluyen el barrio, el centro, el nombre del médico y la cantidad de pacientes atendidos.

#### Consulta D: Centro de salud con mayor cantidad de servicios en cada barrio

**Objetivo:** identificar el centro o los centros que ofrecen la mayor cantidad de servicios dentro de cada barrio.

**Implementación:** se implementó mediante la función `FN_Centros_Con_Mas_Servicios()`. Se relacionan las tablas `Centro → Barrio` y `Centro → Servicio` mediante `JOIN` y `LEFT JOIN`, respectivamente. El uso de `LEFT JOIN` permite incluir también los centros que no tengan servicios asociados.

Se utiliza `COUNT` y `GROUP BY` para contar los servicios de cada centro. Luego, mediante una consulta auxiliar con `MAX`, se obtiene la cantidad máxima de servicios por barrio. Finalmente, se conservan los centros cuya cantidad coincide con ese máximo, incluyendo todos los casos de empate. Los resultados se ordenan por barrio y centro.

#### Consulta E: Diez pacientes con mayor cantidad de ingresos a centros de salud durante el último mes

**Objetivo:** listar los diez pacientes con más ingresos a centros de salud durante el último mes.

**Implementación:** se relacionan las tablas `Paciente → HistoriaClinica → Internacion` mediante `JOIN`. Se filtran las internaciones cuya `fecha_ingreso` se encuentre dentro del último mes, tomando como referencia `CURRENT_DATE`.

Se utiliza `COUNT(i.id_internacion)` para contar los ingresos por paciente y `GROUP BY` para agrupar los resultados por DNI, nombre y apellido. Finalmente, se ordena de forma descendente por cantidad de ingresos y se limita el resultado a diez registros mediante `LIMIT 10`.

#### Consulta F: Cantidad de pacientes con menos de cinco atenciones en los últimos seis meses que están actualmente internados

**Objetivo:** contar los pacientes que se encuentran internados actualmente y registran menos de cinco atenciones durante los últimos seis meses.

**Implementación:** se utilizan dos consultas auxiliares mediante una expresión `WITH` (CTE). En primer lugar, se identifican los pacientes actualmente internados mediante las tablas `Internacion` e `HistoriaClinica`, filtrando con `WHERE fecha_egreso IS NULL`.

Luego, se relaciona ese conjunto con `HistoriaClinica` mediante `LEFT JOIN`, para contar las atenciones de cada paciente durante los últimos seis meses. Se utiliza `COUNT` y `GROUP BY` por paciente, considerando también a quienes no tengan atenciones en ese período. Finalmente, se filtran los pacientes cuya cantidad de atenciones sea menor que cinco y se realiza un conteo global para obtener el total.

### A.2. Vistas

#### `Vista_Pacientes_Internados_Actuales`

**Objetivo:** consolidar la información de los pacientes que se encuentran internados actualmente.

**Implementación:** relaciona las tablas `Internacion → HistoriaClinica → Paciente → Servicio → Centro → Barrio` mediante `JOIN` y filtra los registros con `WHERE fecha_egreso IS NULL`. La vista muestra el nombre y apellido del paciente, su documento, la fecha de ingreso, el nombre del centro de salud y el barrio. Permite consultar la ocupación activa sin repetir las uniones en cada consulta.

#### `Vista_Oferta_Servicios_Centro`

**Objetivo:** listar los servicios ofrecidos por cada centro de salud junto con su ubicación.

**Implementación:** relaciona las tablas `Centro → Servicio → Tipo_Servicio` y `Centro → Barrio → Ciudad` mediante `JOIN`. Muestra el nombre del centro, barrio, ciudad y tipo de servicio ofrecido.

#### `Vista_Profesionales_Por_Servicio`

**Objetivo:** consultar los profesionales vinculados a cada servicio, identificando al médico responsable y a los profesionales asignados.

**Implementación:** relaciona las tablas `Servicio`, `Centro`, `Tipo_Servicio`, `Proveedor` y `AsignacionServicio`. Se utiliza `LEFT JOIN` para incluir los servicios aunque no tengan profesionales asignados. Se consideran las asignaciones sin fecha de baja (`fecha_baja IS NULL`) y se muestra el centro, identificador del servicio, tipo de servicio, datos del médico responsable, datos del profesional asignado, tipo de profesional, rol y tipo de vinculación.

### A.3. Restricciones (constraints)

#### Restricción CHECK de Internacion

Se implementa como una restricción `CHECK` sobre la tabla `Internacion`. Valida que la fecha de ingreso no sea futura y que, cuando exista una fecha de egreso, esta sea posterior o igual a la fecha de ingreso y no sea futura.

La condición permite que `fecha_egreso` sea `NULL` mientras la internación continúe activa.

#### Restricción CHECK de HorarioServicio

Se implementa como una restricción `CHECK` sobre la tabla `HorarioServicio`. Verifica que `horario_apertura` sea distinto de `horario_cierre` (`horario_apertura <> horario_cierre`).

Se permite que una franja horaria continúe durante la madrugada del día siguiente. La validación de superposiciones entre franjas se realiza mediante el trigger correspondiente.

#### Restricción CHECK de HorarioCentro

Se implementa como una restricción `CHECK` sobre la tabla `HorarioCentro`. Verifica que `horario_apertura` sea distinto de `horario_cierre` (`horario_apertura <> horario_cierre`).

Al igual que en los horarios de servicios, se permiten franjas que atraviesan la medianoche. La detección de superposiciones se realiza mediante un trigger.

### A.4. Triggers (disparadores)

#### `tgr_horario_servicio_sin_superposicion`

Se ejecuta antes de insertar o actualizar registros en `HorarioServicio`. Verifica que no existan franjas horarias superpuestas para el mismo servicio. La validación contempla horarios que continúan durante la madrugada y cruces entre días consecutivos, incluido el paso de domingo a lunes. Si detecta una superposición, cancela la operación.

#### `tgr_horario_centro_sin_superposicion`

Se ejecuta antes de insertar o actualizar registros en `HorarioCentro`. Verifica que no existan franjas horarias superpuestas para el mismo centro. La validación contempla horarios que continúan durante la madrugada y cruces entre días consecutivos, incluido el paso de domingo a lunes. Si detecta una superposición, cancela la operación.

#### `tgr_servicio_medico_a_cargo_valido`

Se ejecuta antes de insertar o actualizar registros de `Servicio`. Verifica que el profesional designado como médico a cargo exista y sea de tipo Médico. Además, cuando el tipo de servicio requiere una especialización, comprueba que el médico tenga registrada dicha especialización y que se encuentre vigente en la fecha actual.

#### `tgr_tipo_servicio_impedir_cambios`

Se ejecuta antes de actualizar registros de `Tipo_Servicio`. Impide modificar la cantidad de médicos asistentes, la cantidad de enfermeros asistentes, la especialización requerida o la condición de internación cuando el tipo de servicio ya tenga servicios asociados.

#### `tgr_asignacion_servicio_profesional_valido`

Se ejecuta antes de insertar o actualizar registros de `AsignacionServicio`. Verifica que el profesional exista, que el rol asignado coincida con su tipo de profesional y que no sea simultáneamente el médico a cargo del servicio. Cuando el tipo de servicio requiere una especialización, comprueba que el profesional tenga registrada dicha especialización.

#### `tgr_proveedor_impedir_eliminacion_con_historial`

Se ejecuta antes de eliminar registros de `Proveedor`. Impide eliminar un profesional cuando tenga historias clínicas registradas como médico, servicios a su cargo, asignaciones a servicios o especializaciones registradas. De esta manera, se preserva la información histórica y las relaciones existentes.

#### `tgr_historia_clinica_medico_valido`

Se ejecuta antes de insertar o actualizar registros de `HistoriaClinica`. Verifica que el profesional interviniente sea de tipo Médico y que esté habilitado para atender en el servicio, ya sea como médico a cargo o como médico asistente mediante una asignación vigente en la fecha de la visita.

#### `tgr_internacion_servicio_valido`

Se ejecuta antes de insertar o actualizar registros de `Internacion`. Verifica que la historia clínica asociada corresponda a una atención realizada en un servicio cuyo tipo tenga `es_internacion = TRUE`.

#### `tgr_internacion_sin_superposicion`

Se ejecuta antes de insertar o actualizar registros de `Internacion`. Impide que un mismo paciente tenga dos internaciones cuyos períodos se superpongan. También contempla las internaciones que todavía no tengan fecha de egreso. Para evitar inconsistencias ante operaciones simultáneas, bloquea el registro del paciente durante la validación.

#### `tgr_servicio_impedir_cambios`

Se ejecuta antes de actualizar registros de `Servicio`. Impide modificar el centro o el tipo de servicio cuando existan horarios, asignaciones o historias clínicas asociadas que dependan de esa configuración.

### A.5. Procedimientos almacenados y funciones

#### `FN_Centros_Abiertos_Por_Servicio(p_id_tipo_servicio INTEGER)`

Esta función recibe como argumento el identificador del tipo de servicio y retorna los centros que ofrecen ese tipo de servicio y cuyos horarios registrados en `HorarioServicio` y `HorarioCentro` incluyen el día y la hora actuales. Compara los días y horarios de ambas tablas con los valores actuales obtenidos mediante `CURRENT_DATE` y `CURRENT_TIME`. Los resultados se devuelven sin duplicados y ordenados por nombre del centro.

#### `FN_Cantidad_Pacientes_Por_Diagnostico(p_diagnostico TEXT)`

Esta función recibe como argumento un diagnóstico y retorna la cantidad de pacientes distintos que presentan ese diagnóstico, agrupados por ciudad. Relaciona `HistoriaClinica`, `Paciente`, `Barrio` y `Ciudad`, utilizando `COUNT(DISTINCT)` para evitar contar varias veces a un mismo paciente.

#### `FN_Medicos_Con_Mas_Atenciones()`

Esta función retorna el médico o los médicos con mayor cantidad de pacientes distintos atendidos en cada centro. Incluye el barrio, el centro, el nombre del médico y la cantidad de pacientes. Utiliza una consulta auxiliar y la función de ventana `RANK()` para determinar los máximos por centro y conservar los empates.

#### `FN_Centros_Con_Mas_Servicios()`

Esta función retorna el centro o los centros con mayor cantidad de servicios en cada barrio. Utiliza `LEFT JOIN` para incluir centros sin servicios, `COUNT` para obtener la cantidad de servicios y `MAX` para determinar el máximo por barrio. Conserva los empates.

#### `SP_Registrar_Alta_Paciente(p_id_internacion INTEGER, p_fecha_egreso DATE)`

Este procedimiento almacenado gestiona el egreso de una internación. Recibe el identificador de la internación y la fecha de egreso. Verifica que la internación exista, que todavía no tenga una fecha de egreso registrada y que la fecha recibida no sea anterior al ingreso ni posterior a la fecha actual. Finalmente, actualiza `Internacion.fecha_egreso`. También bloquea el registro durante la operación para evitar que dos operaciones simultáneas registren el alta de la misma internación.

#### `SP_Registrar_Atencion_Paciente(p_id_historia_clinica INTEGER, p_dia_visita DATE, p_diagnostico TEXT, p_tratamiento TEXT, p_paciente_dni INTEGER, p_id_servicio INTEGER, p_medico_matricula INTEGER)`

Este procedimiento almacenado registra una atención en `HistoriaClinica`. Recibe los datos de la visita, diagnóstico, tratamiento, paciente, servicio y médico interviniente. Verifica que la fecha no sea futura, que el diagnóstico y el tratamiento no estén vacíos y que existan el paciente y el servicio indicados. Luego inserta el registro en `HistoriaClinica`. El trigger `tgr_historia_clinica_medico_valido` verifica que el profesional sea un médico habilitado para atender en ese servicio.

#### `SP_Registrar_Internacion(p_id_internacion INTEGER, p_fecha_ingreso DATE, p_id_historia_clinica INTEGER)`

Este procedimiento almacenado registra una internación asociada a una historia clínica. Recibe el identificador de la internación, la fecha de ingreso y la historia clínica correspondiente. Verifica que la fecha de ingreso no sea futura y que exista la historia clínica indicada. Luego inserta la internación con `fecha_egreso` en `NULL`, indicando que permanece activa. Los triggers `tgr_internacion_servicio_valido` y `tgr_internacion_sin_superposicion` realizan las validaciones adicionales correspondientes.

## B. Definición de roles, usuarios y permisos

Se definen cuatro roles con responsabilidades diferenciadas. Cada usuario se vincula con su rol correspondiente mediante `GRANT`. Los permisos se otorgan sobre la base de datos, el esquema, las tablas, las vistas, las funciones y los procedimientos según las tareas asignadas.

### B.1. Administrador de base de datos

- **Rol:** `rol_admin`
- **Usuario asociado:** `usr_admin_db`
- **Responsabilidad:** administración de los objetos de la base de datos, mantenimiento de tablas y vistas, gestión de funciones y procedimientos, y administración de permisos sobre los objetos.
- **Permisos implementados:**
  - `ALL PRIVILEGES` sobre la base de datos `"Centro-de-Salud"`.
  - `ALL PRIVILEGES` sobre el esquema `public`.
  - `ALL PRIVILEGES` sobre las tablas y vistas existentes.
  - `ALL PRIVILEGES` sobre las secuencias existentes.
  - `EXECUTE` sobre todas las funciones y procedimientos existentes.
  - Propiedad de las tablas, vistas, secuencias, funciones, procedimientos y tipos definidos en el esquema `public`.

**Aclaración:** el rol administra los objetos de esta base de datos, pero no equivale a un superusuario de PostgreSQL ni recibe automáticamente permisos globales para administrar otros roles.

### B.2. Personal médico

- **Rol:** `rol_medico`
- **Usuario asociado:** `usr_medico`
- **Responsabilidad:** consultar información necesaria para la atención de pacientes, registrar historias clínicas y gestionar el alta de internaciones.
- **Permisos implementados:**
  - `SELECT`, `INSERT` y `UPDATE` sobre `Paciente` e `HistoriaClinica`.
  - `SELECT` sobre `Centro`, `Servicio`, `Tipo_Servicio` y `HorarioServicio`.
  - Ejecución de la función `FN_Centros_Abiertos_Por_Servicio`.
  - Ejecución del procedimiento `SP_Registrar_Alta_Paciente`.
  - Uso del tipo enumerado `dias`.

**Restricciones:** no tiene permisos directos de eliminación (`DELETE`) sobre los registros ni permisos para modificar la estructura de las tablas. Tampoco tiene concedida la ejecución de los demás procedimientos y funciones.

### B.3. Personal administrativo / recepción

- **Rol:** `rol_administrativo`
- **Usuario asociado:** `usr_recepcion`
- **Responsabilidad:** registrar y actualizar datos de pacientes y gestionar los ingresos y egresos de internaciones.
- **Permisos implementados:**
  - `SELECT`, `INSERT` y `UPDATE` sobre `Paciente` e `Internacion`.
  - `SELECT` sobre `Barrio`, `Ciudad`, `Centro`, `Servicio` y `HorarioServicio`.
  - `SELECT` sobre `Vista_Pacientes_Internados_Actuales` y `Vista_Oferta_Servicios_Centro`.

**Restricciones:** no tiene permisos directos sobre `HistoriaClinica` ni permisos de eliminación sobre los registros. Tampoco tiene concedida la ejecución de los procedimientos almacenados.

### B.4. Auditor / analista estadístico

- **Rol:** `rol_auditor`
- **Usuario asociado:** `usr_auditoria`
- **Responsabilidad:** consultar información consolidada sobre ocupación de centros y oferta de servicios para tareas de análisis y control.
- **Permisos implementados:**
  - `SELECT` sobre `Vista_Pacientes_Internados_Actuales`.
  - `SELECT` sobre `Vista_Oferta_Servicios_Centro`.

**Restricciones:** tiene acceso de lectura únicamente sobre las dos vistas autorizadas. No posee permisos de `INSERT`, `UPDATE` o `DELETE`, ni acceso directo concedido a las tablas base.

## C. Plan de poblado de la base de datos

Se ingresará una cantidad de información suficiente para probar las consultas, vistas, triggers, restricciones y roles de usuario. Para mantener la integridad referencial y evitar violaciones de claves foráneas (`FOREIGN KEY`), la carga se organiza de acuerdo con las dependencias entre tablas.

### C.1. Fases de inserción

#### Nivel 1 — Tablas catálogo y geográficas iniciales

Tablas sin dependencias:

- `Provincia`: catálogo de provincias.
- `Obra_Social`: catálogo de obras sociales.
- `Especializacion`: catálogo de especializaciones.

#### Nivel 2 — Entidades geográficas y principales

- `Departamento`, vinculado con `Provincia`.
- `Ciudad`, vinculada con `Departamento`.
- `Barrio`, vinculado con `Ciudad`.
- `Centro` y `Paciente`, vinculados con `Barrio`.
- `Proveedor`, con los datos de médicos y enfermeros.

#### Nivel 3 — Tablas de configuración y relación

- `Tipo_Servicio`, vinculado con `Especializacion` cuando corresponda.
- `Proveedor_Especializacion`, que relaciona profesionales y especializaciones.
- `Servicio`, que relaciona `Centro`, `Tipo_Servicio` y el médico a cargo.
- `HorarioCentro`, vinculado con los centros.
- `HorarioServicio`, vinculado con los servicios.
- `AsignacionServicio`, que relaciona profesionales con servicios y registra sus períodos de asignación.

#### Nivel 4 — Tablas transaccionales e históricas

- `HistoriaClinica`: registro de atenciones, diagnósticos, pacientes, servicios y profesionales intervinientes.
- `Internacion`: registro de ingresos y egresos vinculado con la historia clínica que originó la internación.

### C.2. Cantidad mínima estimada de datos

- **Pacientes:** al menos 30.
- **Centros de salud:** al menos 3.
- **Proveedores (médicos y enfermeros):** al menos 30.
- **Servicios:** al menos 5.
- **Ubicación (barrios, ciudades, departamentos y provincias):** al menos 5 registros por cada nivel relacional.
- **Historias clínicas:** una cantidad suficiente para probar diagnósticos repetidos, pacientes atendidos por distintos médicos y diferentes centros.
- **Internaciones:** una cantidad suficiente para probar ingresos dentro y fuera del último mes, internaciones activas, internaciones finalizadas y períodos superpuestos.

La cantidad y variedad de los datos permitirá comprobar agregaciones (`COUNT`, `DISTINCT`, `MAX`), filtros por fechas y horarios, internaciones activas, empates en los resultados y restricciones asociadas a los roles. Para que las pruebas cubran los distintos escenarios planteados, los datos deberán incluir casos que satisfagan y que no satisfagan las condiciones de las consultas y validaciones.

## D. Plan de testing

Una vez poblada la base de datos, se ejecutará una batería de pruebas dividida en tres etapas secuenciales.

### D.1. Pruebas de validación de datos: triggers y restricciones

Se realizarán inserciones, actualizaciones y eliminaciones con datos no válidos para comprobar que el sistema mantenga la integridad de la información y cancele correctamente las operaciones que no cumplan las reglas definidas.

#### Pruebas de restricciones (`CHECK`)

- Intentar registrar una internación con fecha de ingreso futura y verificar que se rechace.
- Intentar registrar una internación con fecha de egreso anterior a la fecha de ingreso (`fecha_egreso < fecha_ingreso`) y verificar el rechazo.
- Intentar registrar una internación con fecha de egreso futura y verificar el rechazo.
- Intentar registrar un horario de centro cuya hora de apertura sea igual a la hora de cierre (`horario_apertura = horario_cierre`) y verificar el rechazo.
- Intentar registrar un horario de servicio cuya hora de apertura sea igual a la hora de cierre (`horario_apertura = horario_cierre`) y verificar el rechazo.

#### Pruebas de triggers

- Insertar o actualizar franjas horarias superpuestas en `HorarioCentro` para un mismo centro. Verificar que `tgr_horario_centro_sin_superposicion` rechace las operaciones.
- Insertar o actualizar franjas horarias superpuestas en `HorarioServicio` para un mismo servicio. Verificar que `tgr_horario_servicio_sin_superposicion` rechace las operaciones.
- Probar horarios que atraviesen la medianoche y horarios que se extiendan entre días consecutivos, incluyendo el cruce de domingo a lunes. Verificar que los triggers detecten correctamente las superposiciones.
- Insertar o actualizar un `Servicio` con un profesional a cargo que no sea de tipo Médico. Verificar que `tgr_servicio_medico_a_cargo_valido` rechace la operación.
- Insertar o actualizar un `Servicio` cuyo médico a cargo no posea la especialización requerida vigente. Verificar que `tgr_servicio_medico_a_cargo_valido` rechace la operación.
- Intentar modificar un `Tipo_Servicio` que ya tenga servicios asociados, alterando su dotación, especialización requerida o condición de internación. Verificar que `tgr_tipo_servicio_impedir_cambios` rechace la modificación.
- Insertar o actualizar una `AsignacionServicio` con un profesional cuyo tipo no corresponda al rol asignado. Verificar que `tgr_asignacion_servicio_profesional_valido` rechace la operación.
- Intentar asignar como asistente al mismo profesional que ya es médico a cargo del servicio. Verificar que `tgr_asignacion_servicio_profesional_valido` rechace la operación.
- Intentar asignar un profesional que no tenga registrada la especialización requerida por el tipo de servicio. Verificar que `tgr_asignacion_servicio_profesional_valido` rechace la operación.
- Intentar eliminar un `Proveedor` que tenga historias clínicas, servicios a cargo, asignaciones o especializaciones relacionadas. Verificar que `tgr_proveedor_impedir_eliminacion_con_historial` impida la eliminación.
- Insertar o actualizar una `HistoriaClinica` con un profesional que no sea de tipo Médico o que no esté habilitado para atender en el servicio en la fecha de la visita. Verificar que `tgr_historia_clinica_medico_valido` rechace la operación.
- Insertar o actualizar una `Internacion` cuya historia clínica no corresponda a un servicio de tipo Internación. Verificar que `tgr_internacion_servicio_valido` rechace la operación.
- Intentar registrar internaciones superpuestas para un mismo paciente, incluyendo internaciones sin fecha de egreso. Verificar que `tgr_internacion_sin_superposicion` rechace la operación.
- Modificar el período de una internación para que se superponga con otra del mismo paciente. Verificar que `tgr_internacion_sin_superposicion` rechace la actualización.
- Intentar modificar el centro o el tipo de un `Servicio` que tenga horarios, asignaciones o historias clínicas asociadas. Verificar que `tgr_servicio_impedir_cambios` impida la modificación.

### D.2. Pruebas funcionales de consultas principales, funciones y vistas

Se ejecutarán las seis consultas principales y las tres vistas sobre los datos cargados. Los resultados obtenidos se compararán con los resultados esperados.

- **Consulta A y función `FN_Cantidad_Pacientes_Por_Diagnostico`:** verificar el conteo exacto de pacientes únicos agrupados por ciudad para un diagnóstico determinado. Comprobar que un paciente con varias historias clínicas del mismo diagnóstico no se cuente más de una vez.
- **Consulta B y función `FN_Centros_Abiertos_Por_Servicio`:** evaluar que se devuelvan los centros que ofrecen el tipo de servicio solicitado y cuyos horarios de centro y servicio incluyan el día y la hora de ejecución.
- **Consulta C y función `FN_Medicos_Con_Mas_Atenciones`:** comprobar la identificación del médico o los médicos con mayor cantidad de pacientes distintos atendidos en cada centro, organizada por barrio. Verificar que se conserven los empates.
- **Consulta D y función `FN_Centros_Con_Mas_Servicios`:** verificar qué centro o centros tienen la mayor cantidad de servicios en cada barrio. Comprobar la inclusión de centros sin servicios y la conservación de empates.
- **Consulta E:** validar el listado de los diez pacientes con más ingresos durante el último mes, considerando la fecha de ingreso de las internaciones y verificando el límite de diez registros.
- **Consulta F:** verificar el conteo de pacientes actualmente internados (`fecha_egreso IS NULL`) que registren menos de cinco atenciones durante los últimos seis meses. Comprobar que también se consideren pacientes sin atenciones en ese período.
- **Vista `Vista_Pacientes_Internados_Actuales`:** verificar que muestre únicamente pacientes con internaciones activas y que incluya correctamente sus datos, centro y barrio.
- **Vista `Vista_Oferta_Servicios_Centro`:** comprobar que muestre los centros, su ubicación y los tipos de servicios ofrecidos.
- **Vista `Vista_Profesionales_Por_Servicio`:** comprobar que muestre al médico responsable y los profesionales con asignaciones activas, incluyendo sus roles y tipos de vinculación.

También se probarán los tres procedimientos almacenados:

- **`SP_Registrar_Alta_Paciente`:** comprobar que permita registrar el egreso de una internación activa y que rechace internaciones inexistentes, internaciones que ya tengan fecha de egreso y fechas de egreso inválidas.
- **`SP_Registrar_Atencion_Paciente`:** comprobar que permita registrar una atención válida y que rechace fechas futuras, diagnósticos o tratamientos vacíos, pacientes inexistentes y servicios inexistentes. Verificar también la validación del médico mediante el trigger correspondiente.
- **`SP_Registrar_Internacion`:** comprobar que permita registrar una internación con una historia clínica existente y fecha de ingreso válida. Verificar que rechace fechas futuras e historias clínicas inexistentes, y que los triggers validen el tipo de servicio y la ausencia de superposiciones.

### D.3. Pruebas de roles, permisos y control de acceso (DCL)

Se probarán distintos caminos de interacción según el perfil de usuario para comprobar que la matriz de seguridad permita o limite el acceso según lo previsto.

- **Administrador (`usr_admin_db`):** confirmar los permisos de administración sobre la base de datos, el esquema y los objetos existentes, incluyendo tablas, vistas, secuencias, funciones y procedimientos. Comprobar que pueda realizar operaciones de mantenimiento sobre los objetos de los que es propietario.
- **Personal médico (`usr_medico`):** confirmar los permisos de lectura, inserción y actualización sobre `Paciente` e `HistoriaClinica`; la lectura de `Centro`, `Servicio`, `Tipo_Servicio` y `HorarioServicio`; y la ejecución de `FN_Centros_Abiertos_Por_Servicio` y `SP_Registrar_Alta_Paciente`. Verificar que no pueda eliminar registros ni modificar la estructura de las tablas.
- **Personal administrativo (`usr_recepcion`):** confirmar la posibilidad de consultar, registrar y actualizar pacientes e internaciones, y consultar las tablas geográficas y de servicios autorizadas. Comprobar el acceso de lectura a `Vista_Pacientes_Internados_Actuales` y `Vista_Oferta_Servicios_Centro`, y el rechazo del acceso directo a `HistoriaClinica`.
- **Auditor (`usr_auditoria`):** confirmar el acceso exclusivo de lectura (`SELECT`) sobre `Vista_Pacientes_Internados_Actuales` y `Vista_Oferta_Servicios_Centro`. Verificar que no pueda consultar directamente las tablas base ni realizar operaciones de inserción, actualización o eliminación.

Además, se comprobará que las funciones y procedimientos no tengan ejecución pública heredada de `PUBLIC` y que cada rol pueda ejecutar únicamente las rutinas que le fueron concedidas.