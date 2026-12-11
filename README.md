# Sistema de Gestión de Centros de Salud

**Materia:** Bases de Datos 2026  
**Grupo:** 13  

**Integrantes:**
- Poggio Joaquin
- Schaab Valentina
- Tournour Bianca

## Descripción del proyecto

El proyecto consiste en el diseño y desarrollo de una base de datos para un sistema de administración de centros de salud.

El sistema contempla la información de los centros de salud, su ubicación geográfica, los horarios de atención, los servicios que ofrecen, los profesionales de la salud, sus especializaciones, los pacientes y sus historias clínicas. También contempla el registro de internaciones, incluyendo las fechas de ingreso y egreso.

La base de datos busca organizar la información de manera consistente y permitir la realización de consultas sobre la atención de pacientes y el funcionamiento de los centros de salud.

## Entregas del proyecto

### Entrega 1 — Modelo de datos y normalización

Incluye:
- Modelo lógico de la base de datos, con claves primarias, dominios, restricciones de los atributos y cardinalidades de las relaciones.
- Modelo relacional normalizado hasta la Tercera Forma Normal (3FN).

### Entrega 2 — Diccionario de datos y reglas de la base de datos

Incluye:
- Diccionario de datos.
- Triggers.
- Descripción y propiedades correspondientes.

### Entrega 3 — Entrega final

Incluye los siguientes puntos:

**A. Definición de consultas, vistas, restricciones, triggers y procedimientos almacenados (SP) o funciones a realizar.**  
Se incorpora una descripción de cada elemento.

**B. Definición de usuarios y permisos.**

**C. Plan de poblado de la base de datos.**

**D. Plan de testing.**

## Consultas principales

A partir de los requerimientos iniciales, se implementaron las siguientes consultas:

1. Cantidad de pacientes con un diagnóstico determinado en cada ciudad.
2. Centros de salud que cuenten con un servicio determinado y estén abiertos en el día y horario de consulta.
3. Médico con mayor cantidad de pacientes atendidos en cada centro, organizados por barrio.
4. Centro de salud con mayor cantidad de servicios de cada barrio.
5. Los 10 pacientes con mayor cantidad de ingresos a centros de salud durante el último mes.
6. Cantidad de pacientes con menos de 5 atenciones en los últimos 6 meses que se encuentren actualmente internados en algún centro.

## Organización del repositorio

La estructura del repositorio se organiza de la siguiente manera:

- `README.md`: descripción general y documentación del proyecto.
- **Entrega 1:** modelo lógico, modelo relacional y normalización.
- **Entrega 2:** diccionario de datos, triggers, descripción y propiedades.
- **Entrega 3:** consultas, vistas, restricciones, triggers, SP/funciones, usuarios y permisos, plan de poblado y plan de testing.
- `Implementación/`: archivos SQL para crear, configurar, poblar y consultar la base de datos.
- `Implementación/Pruebas/`: archivos SQL para probar los triggers, las consultas y los permisos.

## Estado del proyecto

- [x] Entrega 1: modelo relacional y normalización.
- [x] Entrega 2: diccionario de datos, triggers, descripción y propiedades.
- [x] Entrega 3: definición de consultas, vistas, restricciones, triggers, SP/funciones, usuarios y permisos, plan de poblado y plan de testing.

---

# Guía de uso e implementación

## Requisitos previos

- Tener instalado **PostgreSQL**.
- Contar con una herramienta para ejecutar scripts SQL, por ejemplo **pgAdmin 4** o `psql`.
- Disponer de un usuario con permisos suficientes para crear tablas, tipos, funciones, triggers, roles y usuarios (por ejemplo, el usuario administrador de PostgreSQL).
- Para ejecutar los comandos de esta guía desde la terminal, tener `psql` disponible en el PATH de Windows.

## 1. Crear la base de datos

Antes de ejecutar los archivos del proyecto, crear una base de datos llamada:

```sql
CREATE DATABASE "Centro-de-Salud";
```

**Importante:** el nombre debe escribirse entre comillas dobles porque contiene guiones. PostgreSQL interpreta los nombres sin comillas como identificadores y los guiones no son válidos en ellos.

Luego, conectarse a `Centro-de-Salud`. Todos los archivos SQL del proyecto deben ejecutarse sobre esa misma base de datos.

En pgAdmin, seleccionar la base de datos `Centro-de-Salud` y abrir una ventana de Query Tool para ejecutar los scripts.

## 2. Orden de ejecución de los archivos

Los archivos SQL ubicados en `Implementación/` deben ejecutarse en el siguiente orden. Es importante respetarlo porque algunos componentes dependen de tablas, funciones o vistas creadas previamente.

| Orden | Archivo | Descripción |
|:--:|---|---|
| 1 | `00_tablas.sql` | Crea los tipos enumerados, las tablas, las claves primarias y foráneas, y las restricciones `CHECK`. |
| 2 | `01_triggers.sql` | Crea las funciones disparadoras y los triggers que validan las reglas de integridad del sistema. |
| 3 | `02_vistas.sql` | Crea las vistas `vista_pacientes_internados_actuales` y `vista_oferta_servicios_centro`. |
| 4 | `03_funciones_procedimientos.sql` | Crea cuatro funciones y tres procedimientos almacenados para realizar consultas y registrar operaciones del sistema. |
| 5 | `04_poblado.sql` | Inserta los datos de prueba en las tablas. Debe ejecutarse después de crear la estructura y los componentes que validan los datos. |
| 6 | `05_roles_permisos.sql` | Crea los roles y usuarios del sistema, asigna los permisos correspondientes y establece los propietarios de los objetos. |
| 7 | `06_consultas.sql` | Contiene las seis consultas principales del proyecto. Se ejecuta para consultar los resultados sobre la base de datos poblada. |

### Ejecución desde la terminal de Windows

Ubicarse en la carpeta raíz del repositorio, donde se encuentra el directorio `Implementación`.

Ejecutar los siguientes comandos **en orden**, uno por uno:

```powershell
psql -h localhost -p 5432 -U postgres -d "Centro-de-Salud" -v ON_ERROR_STOP=1 -P pager=off -f "Implementación/00_tablas.sql"
```

```powershell
psql -h localhost -p 5432 -U postgres -d "Centro-de-Salud" -v ON_ERROR_STOP=1 -P pager=off -f "Implementación/01_triggers.sql"
```

```powershell
psql -h localhost -p 5432 -U postgres -d "Centro-de-Salud" -v ON_ERROR_STOP=1 -P pager=off -f "Implementación/02_vistas.sql"
```

```powershell
psql -h localhost -p 5432 -U postgres -d "Centro-de-Salud" -v ON_ERROR_STOP=1 -P pager=off -f "Implementación/03_funciones_procedimientos.sql"
```

```powershell
psql -h localhost -p 5432 -U postgres -d "Centro-de-Salud" -v ON_ERROR_STOP=1 -P pager=off -f "Implementación/04_poblado.sql"
```

```powershell
psql -h localhost -p 5432 -U postgres -d "Centro-de-Salud" -v ON_ERROR_STOP=1 -P pager=off -f "Implementación/05_roles_permisos.sql"
```

```powershell
psql -h localhost -p 5432 -U postgres -d "Centro-de-Salud" -v ON_ERROR_STOP=1 -P pager=off -f "Implementación/06_consultas.sql"
```

El parámetro `-v ON_ERROR_STOP=1` hace que la ejecución del archivo se detenga si se produce un error SQL. El parámetro `-P pager=off` evita que la salida se abra en un paginador interactivo.

Al ejecutar los comandos, PostgreSQL solicitará la contraseña del usuario `postgres`.

**Importante:** los archivos de creación de estructura (`00` a `05`) están pensados para una instalación inicial. No deben ejecutarse nuevamente sobre una base de datos que ya contenga esos objetos, porque algunas instrucciones pueden producir errores si las tablas, tipos, funciones, roles o usuarios ya existen.

Si se necesita comenzar desde cero, crear una nueva base de datos vacía o eliminar y recrear la existente. Esta última operación elimina todos sus datos y objetos.

## 3. Usuarios, roles y contraseñas

El archivo `05_roles_permisos.sql` crea los siguientes usuarios y les asigna sus roles:

| Usuario | Rol asignado | Contraseña inicial |
|---|---|---|
| `usr_admin_db` | `rol_admin` | `admin123` |
| `usr_medico` | `rol_medico` | `medico123` |
| `usr_recepcion` | `rol_administrativo` | `recepcion123` |
| `usr_auditoria` | `rol_auditor` | `auditoria123` |

**Advertencia de seguridad:** las contraseñas incluidas en el script son valores ficticios y se utilizan exclusivamente con fines académicos y de prueba. No deben utilizarse en un entorno real ni en sistemas productivos.

El script crea los usuarios únicamente si todavía no existen. Por lo tanto, si se ejecuta nuevamente después de haberlos creado, no reemplazará sus contraseñas.

El archivo de permisos debe ejecutarse con un usuario que tenga autorización para crear roles y usuarios y conceder privilegios. Además, el script otorga permisos sobre la base de datos `"Centro-de-Salud"`, por lo que ese nombre debe coincidir con el creado en el paso 1.

## 4. Consultas principales

Una vez ejecutados los scripts anteriores, se puede ejecutar `06_consultas.sql` para revisar las consultas A a F.

Algunas consultas utilizan valores de ejemplo que pueden modificarse para probar otros escenarios. En particular:

- La consulta A filtra por el diagnóstico `Ansiedad`.
- La consulta B invoca `fn_centros_abiertos_por_servicio` con el identificador de un tipo de servicio. El resultado depende del día, la hora y la zona horaria configurada en la sesión. Para que se utilice el horario local esperado, la zona horaria de PostgreSQL debe estar configurada correctamente.
- Las consultas C y D utilizan las funciones que calculan los máximos por centro y barrio, conservando los empates.
- La consulta E obtiene los diez pacientes con más internaciones durante el último mes.
- La consulta F calcula la cantidad de pacientes actualmente internados que registraron menos de cinco atenciones en los últimos seis meses.

Que la consulta B no devuelva filas no implica necesariamente un error: puede significar que ningún centro y servicio se encuentran abiertos en ese momento para el tipo de servicio indicado.

## 5. Pruebas del sistema

Los archivos de pruebas se encuentran en `Implementación/Pruebas/`.

La ejecución de las pruebas debe realizarse después de completar la instalación y el poblado de la base de datos. Se organizan en tres grupos:

1. **`pruebas_triggers.sql`:** prueba las restricciones `CHECK` y los triggers, incluyendo operaciones que deben aceptarse y operaciones inválidas que deben ser rechazadas.
2. **`pruebas_consultas.sql`:** prueba las consultas principales y las funciones utilizadas.
3. **`pruebas_permisos.sql`:** comprueba los permisos asignados a cada usuario y rol.

### Comandos para ejecutar las pruebas

Desde la carpeta raíz del repositorio, ejecutar cada comando por separado:

**1. Pruebas de triggers y restricciones**

```powershell
psql -h localhost -p 5432 -U postgres -d "Centro-de-Salud" -v ON_ERROR_STOP=1 -P pager=off -f "Implementación/Pruebas/pruebas_triggers.sql"
```

**2. Pruebas de consultas**

```powershell
psql -h localhost -p 5432 -U postgres -d "Centro-de-Salud" -v ON_ERROR_STOP=1 -P pager=off -f "Implementación/Pruebas/pruebas_consultas.sql"
```

**3. Pruebas de permisos**

```powershell
psql -h localhost -p 5432 -U postgres -d "Centro-de-Salud" -v ON_ERROR_STOP=1 -P pager=off -f "Implementación/Pruebas/pruebas_permisos.sql"
```

Los tres archivos se ejecutan como `postgres`. En particular, `pruebas_permisos.sql` utiliza internamente cambios de rol para comprobar los privilegios de cada usuario.

Las pruebas de triggers y permisos utilizan transacciones que finalizan con `ROLLBACK`, por lo que las operaciones realizadas durante esas pruebas no quedan almacenadas en la base de datos. Las pruebas de consultas no modifican los datos.

**Importante:** ejecutar los archivos de pruebas sobre una base de datos previamente poblada con `04_poblado.sql`, ya que utilizan identificadores y registros incluidos en ese conjunto de datos.

## 6. Consideraciones importantes

- Mantener el orden de ejecución indicado para evitar errores por dependencias entre objetos.
- Ejecutar todos los scripts sobre la base de datos `"Centro-de-Salud"`.
- El archivo `04_poblado.sql` contiene datos ficticios para pruebas; no representa información real de pacientes ni profesionales.
- Si se vuelve a ejecutar el poblado sobre tablas que ya contienen esos registros, pueden producirse errores por claves primarias o restricciones `UNIQUE`.
- Las consultas que dependen de fechas, horarios o de la hora actual pueden devolver resultados diferentes según el momento de ejecución.
- Los nombres de usuarios y contraseñas del script son exclusivamente de prueba.
- Para ejecutar nuevamente la instalación desde cero, utilizar una base de datos vacía y respetar el orden de los archivos.