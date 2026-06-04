# Contexto del Proyecto — CRM Innovacion, S.A. (Base de Datos II)

Documento de contexto para todo el equipo. Resume **qué se construyo**, **como esta
organizado**, **como se ejecuta** y **como se monto la alta disponibilidad (mirroring +
failover)**. Sirve para que cualquier integrante entienda el proyecto sin tener que leer
todo el codigo.

> Motor: **Microsoft SQL Server 2022 Developer Edition** (Windows + SSMS).
> Alcance: **solo la capa de base de datos** (sin frontend/API). La parte web/CRM es
> un agregado de otros companeros; lo que califica el curso (SPs, triggers, consultas,
> ETL/DW, alta disponibilidad, video, documento) es **todo de base de datos**.

---

## 1. Que es el proyecto

Sistema CRM para el departamento comercial de **Innovacion, S.A.**: da seguimiento a
**oportunidades de venta** desde la primera etapa hasta determinar si la negociacion fue
**Ganada, Perdida o Abierta**. Gestiona clientes/contactos, oportunidades con etapas,
actividades del gestor comercial y reportes para gerencia.

---

## 2. Estructura del repositorio

```
/proyecto-bdii
  /sql    -> scripts numerados 00..12 (se ejecutan en orden en SSMS)
  /docs   -> documentacion (MER, diccionario, guias de HA, guion de video)
  README.md
  CONTEXTO_PROYECTO.md   (este archivo)
  .gitignore
```

---

## 3. Los scripts SQL (que hace cada uno)

| # | Archivo | Que hace |
|---|---------|----------|
| 00 | `00_crear_base.sql` | Crea/recrea la base `Innovacion` en modelo de recuperacion **FULL** |
| 01 | `01_tablas_constraints.sql` | Esquema `Comercial`, **catalogos**, tablas maestras (Empleado, Cliente), Oportunidad, HistorialEtapa, Actividad + subtipos (Tarea/Reunion), Auditoria, secuencias. PK/FK/CHECK/UNIQUE/DEFAULT |
| 02 | `02_catalogos_datos_iniciales.sql` | Pobla los catalogos (etapas con %, tipos, estados, prioridades, etc.) |
| 03 | `03_stored_procedures_crud.sql` | **SPs CRUD** de Empleado, Cliente, Oportunidad y Actividad, con transacciones (`BEGIN TRAN/COMMIT/ROLLBACK` + `TRY...CATCH`) y validaciones de negocio |
| 04 | `04_triggers_auditoria.sql` | **Triggers**: auditoria (Cliente/Oportunidad/Actividad) + trigger de negocio que recalcula % y monto ponderado al cambiar de etapa |
| 05 | `05_consultas_informes.sql` | Vista `vw_OportunidadDetalle` + los **3 informes** (por fecha, por gestor, ganadas/perdidas) |
| 06 | `06_indices_optimizacion.sql` | Indices que soportan los informes + ejemplo de **plan de ejecucion** |
| 07 | `07_datawarehouse_esquema.sql` | Crea el **Data Warehouse** `DW_Ventas` (esquema estrella) |
| 08 | `08_etl_stored_procedure.sql` | SP de **ETL** `sp_ETL_CargarDW` (extrae de `Innovacion`, transforma y carga el DW) |
| 09 | `09_backup_restore.sql` | Respaldos **FULL + DIFF + LOG** y comandos de RESTORE |
| 10 | `10_datos_prueba.sql` | Datos de prueba realistas (incluye el ejemplo de **Sandra Aroche** del enunciado) |
| 11 | `11_replicacion_transaccional.sql` | Alta disponibilidad por **replicacion** (ALTERNATIVA; NO se uso finalmente). Requiere 2 instancias |
| 12 | `12_mirroring.sql` | Alta disponibilidad por **MIRRORING** (LA QUE SE USO). Requiere 2 instancias |

### Orden de ejecucion
Ejecutar `00` -> `10` en orden en SSMS (F5). Al final, ejecutar el ETL:
```sql
EXEC DW_Ventas.dbo.sp_ETL_CargarDW;
```
Los scripts `11` y `12` son de alta disponibilidad y **no** se corren en la pasada normal
(necesitan una segunda instancia). El que se monto fue el **12 (mirroring)**.

---

## 4. Modelo de datos (resumen)

- **Catalogos** (enumerados normalizados): `DivisionCliente`, `TipoOportunidad`,
  `EstadoOportunidad`, `ResultadoOportunidad`, `Etapa` (con su %), `UnidadCierre`,
  `RolEmpleado`, `TipoActividad`, `AsuntoActividad`, `Prioridad`, `EstadoTarea`,
  `EstadoReunion`, `FinalizacionActividad`.
- **Maestras**: `Empleado` (gestor/asistente/gerente), `Cliente`.
- **Negocio**: `Oportunidad` (con % de avance, monto potencial y ponderado, fechas),
  `HistorialEtapa` (trazabilidad de cambios de etapa).
- **Actividades**: `Actividad` (supertipo) + subtipos `ActividadTarea` y `ActividadReunion`
  (la Nota no necesita tabla extra).
- **Auditoria**: `Auditoria` (la llenan los triggers; guarda datos antes/despues en JSON).

Las **etapas** y su porcentaje (catalogo del enunciado): Toma de Decision 20%,
Proceso Toma de Decision 30%, Analisis de Proyecto 50%, Presentacion de Cotizacion 80%,
Validacion de Cotizacion 95%, Acuerdo de Cierre 100%.

---

## 5. Data Warehouse + ETL (resumen)

- Base separada **`DW_Ventas`**, esquema **estrella**.
- **Hechos**: `Hechos_Oportunidades` (montos, % avance, conteo) y `Hechos_Resumen_MesGestor`
  (agregado por mes y gestor, con tasa de conversion).
- **Dimensiones**: `Dim_Fecha`, `Dim_Cliente`, `Dim_Gestor`, `Dim_Etapa`, `Dim_Estado`.
- **ETL**: el SP `sp_ETL_CargarDW` hace full reload (Extrae de `Innovacion`, Transforma/limpia,
  Carga dimensiones y hechos, y calcula la tasa de conversion).

---

## 6. ALTA DISPONIBILIDAD — lo que se monto: DATABASE MIRRORING

Se eligio **Database Mirroring** (reflejo de base de datos) como tecnica de HA, siguiendo el
PDF del curso. Se monto, se sincronizo y se **probo con un failover real**.

### 6.1 Que es el mirroring
Mantiene **dos copias identicas y sincronizadas** de la base `Innovacion` en **dos instancias**:

| Rol | Instancia | Funcion |
|-----|-----------|---------|
| **Principal** | `ALEX` (instancia por defecto `MSSQLSERVER`) | Base activa, donde se trabaja |
| **Espejo (Mirror)** | `ALEX\SQL2022B` (segunda instancia con nombre) | Copia en espera que recibe los cambios en tiempo real |

Cada transaccion en el principal envia los **registros del log** al espejo. Se configuro en
modo **alta seguridad (synchronous, safety FULL)**: la transaccion no se confirma en el
principal hasta que el espejo confirma -> **cero perdida de datos** (estado `SYNCHRONIZED`).

> Las dos instancias estan en la **misma PC** (no se uso VM). Funciona porque cada endpoint
> usa un **puerto distinto: 7022 (principal) y 7023 (espejo)**.

### 6.2 Que es el failover
**Failover** = transferir el rol de **principal al espejo**. Si el principal cae, el espejo
toma el control y el servicio continua sin perder datos. Se hizo **manual** con:
```sql
ALTER DATABASE Innovacion SET PARTNER FAILOVER;   -- se ejecuta en el principal actual
```
> No se configuro **witness (testigo)**, por eso NO hay failover automatico (no lo pide el
> proyecto). Por eso la columna "Conexion del testigo" en el Monitor sale vacia: es correcto.

### 6.3 Por que mirroring y no las otras tecnicas
- **Mirroring (usado)**: simple de montar con 2 instancias, sincronizacion en tiempo real,
  failover demostrable en vivo. Ideal para el video.
- **Replicacion transaccional** (`sql/11`): tambien quedo scripteada como alternativa, pero
  NO se monto.
- **Backups FULL+DIFF+LOG** (`sql/09`): es el cimiento de recuperacion, base de todo lo demas.
- **Always On / WSFC**: nivel empresarial, requiere clustering de Windows; no lo pide el curso.

### 6.4 Como se hizo (dos capas)
La configuracion uso **dos lenguajes/capas** distintas:

**A) T-SQL (dentro de SQL Server, en `sql/12_mirroring.sql`):**
- `CREATE ENDPOINT ... FOR DATABASE_MIRRORING` en puertos 7022 / 7023 (el puerto del
  endpoint se define AQUI, en T-SQL).
- `BACKUP DATABASE` + `BACKUP LOG` del principal.
- `RESTORE DATABASE ... WITH NORECOVERY` en el espejo, con clausula **`MOVE`** para reubicar
  los archivos a la carpeta de la instancia espejo (obligatorio al ser la misma PC, porque
  los archivos del principal estan en uso). `MOVE` **no es un API**: es una **opcion del
  comando RESTORE**.
- `CREATE LOGIN [NT SERVICE\...]` + `GRANT CONNECT ON ENDPOINT` para que las cuentas de
  servicio de cada instancia puedan conectarse al endpoint de la otra.
- `ALTER DATABASE Innovacion SET PARTNER = 'TCP://ALEX:<puerto>'` para asociar los socios.

**B) PowerShell (sistema operativo Windows, documentado en `docs/guia_mirroring.md`):**
- Habilitar protocolos **TCP/IP y Named Pipes** (SQL Server Configuration Manager / registro).
- **Abrir los puertos** 7022 y 7023 en el Firewall (y 1434 UDP + el puerto dinamico para
  que el Monitor de SSMS pueda conectar a la instancia con nombre).
- Iniciar servicios: **SQL Browser** (resuelve `\SQL2022B`) y **SQL Server Agent**.

> Importante: "configurar el puerto" son dos cosas distintas: (1) que el endpoint **escuche**
> en 7022/7023 -> T-SQL; (2) **abrir** ese puerto en el firewall -> PowerShell/OS.

### 6.5 Verificacion (consulta de estado)
```sql
SELECT db.name, dm.mirroring_role_desc, dm.mirroring_state_desc, dm.mirroring_safety_level_desc
FROM sys.database_mirroring dm
JOIN sys.databases db ON dm.database_id = db.database_id
WHERE dm.mirroring_guid IS NOT NULL;
```
- En `ALEX`        -> `PRINCIPAL | SYNCHRONIZED | FULL`
- En `ALEX\SQL2022B` -> `MIRROR | SYNCHRONIZED | FULL`

Tambien se ve en el **Object Explorer** de SSMS:
- `ALEX`: `Innovacion (Entidad de seguridad/Principal, Sincronizado)`
- `ALEX\SQL2022B`: `Innovacion (Reflejado/Mirror, Sincronizado / Restaurando...)`

### 6.6 Prueba real ejecutada (y exitosa)
1. Insert de un cliente `CL-MIR` en el principal (`ALEX`).
2. `SET PARTNER FAILOVER` -> el espejo paso a principal.
3. Se consulto en `ALEX\SQL2022B` y el cliente **ya estaba replicado**.
4. Failover de vuelta -> `ALEX` volvio a ser principal. Se limpio el dato de prueba.

---

## 7. Convencion de nombres (IMPORTANTE para el equipo)

El codigo del proyecto YA usa estos nombres. Si el plan del equipo usaba otros, hay que
**unificar** (o adoptar estos). Resumen de equivalencias:

| Concepto | Nombre en el proyecto | Nombre que aparecia en el plan |
|----------|------------------------|--------------------------------|
| Base origen | `Innovacion` | `CRM_InnovacionSA` |
| Data Warehouse | `DW_Ventas` | `DW_Comercial` |
| Tabla de hechos | `Hechos_Oportunidades` | `Fact_Oportunidades` |
| Dim tiempo | `Dim_Fecha` | `Dim_Tiempo` |
| Dim comercial | `Dim_Gestor` | `Dim_Comercial` |
| SP crear cliente | `sp_Cliente_Crear` | `sp_InsertarCliente` |
| SP actualizar | `sp_Cliente_Actualizar` | `sp_ActualizarCliente` |
| SP borrar | `sp_Cliente_Borrar` | `sp_EliminarCliente` |
| SP listar | `sp_Cliente_Leer` | `sp_ListarCliente` |
| Trigger auditoria | `tr_Auditoria_Cliente` | `TRG_AuditoriaCliente` |

> Nota: los **contactos** no son una tabla aparte; estan como campos dentro de
> `Cliente`/`Oportunidad`/`Actividad` (`PersonaContacto`, `ContactoNombre`). Si el equipo
> quiere una tabla `Contacto` independiente con su CRUD, eso habria que agregarlo.

---

## 8. Estado actual y pendientes

**Hecho:**
- [x] Diseno (MER, diccionario, normalizacion 3FN) — `docs/`
- [x] Tablas + constraints — `sql/01`
- [x] SPs CRUD con transacciones — `sql/03`
- [x] Triggers + auditoria — `sql/04`
- [x] Consultas/informes + indices — `sql/05`, `sql/06`
- [x] Data Warehouse + ETL — `sql/07`, `sql/08`
- [x] Backups FULL/DIFF/LOG — `sql/09`
- [x] Datos de prueba — `sql/10`
- [x] **Alta disponibilidad (mirroring) montada, sincronizada y probada con failover** — `sql/12`
- [x] Repositorio Git local inicializado

**Pendiente:**
- [ ] Subir el repositorio a **GitHub** (y poner el enlace en el documento)
- [ ] **Documento formal** de entrega (portada, resumen ejecutivo, marco teorico,
      metodologia con WBS/RACI, conclusiones, etc.)
- [ ] **Video** de 5 min (ejecucion de scripts en SSMS, demo de ETL/DW, demo de HA/failover)
- [ ] Decidir/unificar la **convencion de nombres** (seccion 7)
- [ ] Decidir si se agrega tabla `Contacto` independiente

---

## 9. Requisitos para correr el proyecto en otra PC

1. SQL Server 2022 (Developer) + SSMS.
2. Crear carpeta de respaldos: `New-Item -ItemType Directory -Force C:\Backups\Innovacion`.
3. Ejecutar `sql/00` a `sql/10` en orden, luego `EXEC DW_Ventas.dbo.sp_ETL_CargarDW;`.
4. Para la alta disponibilidad: una **segunda instancia** (con nombre, en la misma PC) y
   seguir `docs/guia_mirroring.md` + `sql/12_mirroring.sql`.
