# Proyecto Final - Base de Datos II | Innovacion, S.A.

Capa de base de datos completa (solo BD: sin frontend ni API) para el sistema
de seguimiento comercial de oportunidades de venta de la empresa Innovacion, S.A.

Motor: **Microsoft SQL Server** (Developer Edition) sobre Windows, administrado
con **SQL Server Management Studio (SSMS)**.

## Que incluye

- Diseno Entidad-Relacion normalizado hasta **3FN** (`docs/modelo_ER.md`).
- **Alta disponibilidad** por **Replicacion Transaccional** (`sql/11` + `docs/guia_replicacion.md`).
- Scripts de creacion con **PK, FK y constraints** (CHECK, UNIQUE, NOT NULL, DEFAULT).
- Modelo **ACID** con transacciones explicitas (`BEGIN TRAN/COMMIT/ROLLBACK` + `TRY...CATCH`).
- **Stored Procedures CRUD** por entidad (Empleado, Cliente, Oportunidad, Actividad)
  con validaciones de negocio.
- **Triggers**: auditoria (tabla `Auditoria`) y recalculo de monto ponderado /
  porcentaje al cambiar de etapa.
- **Consultas de informes** + indices de optimizacion (con plan de ejecucion).
- **Data Warehouse** (`DW_Ventas`, esquema estrella) + **Stored Procedure de ETL**.
- Scripts de **BACKUP/RESTORE** (FULL + DIFF + LOG) y documento de alta disponibilidad.
- **Datos de prueba** realistas (incluye el ejemplo de Sandra Aroche del enunciado).

## Requisitos previos

1. SQL Server (Developer Edition) y SSMS instalados.
2. Crear la carpeta de respaldos (PowerShell):
   ```powershell
   New-Item -ItemType Directory -Force C:\Backups\Innovacion
   ```

## Orden de ejecucion en SSMS

Abrir cada archivo de `/sql` y ejecutarlo (F5) **en orden numerico**. En una
instancia limpia se ejecutan sin errores.

| # | Script | Que hace |
|---|--------|----------|
| 00 | `00_crear_base.sql` | Crea (o recrea) la base `Innovacion` en modelo FULL |
| 01 | `01_tablas_constraints.sql` | Esquema `Comercial`, tablas y restricciones |
| 02 | `02_catalogos_datos_iniciales.sql` | Carga los catalogos (enumerados) |
| 03 | `03_stored_procedures_crud.sql` | Stored procedures CRUD + reglas de negocio |
| 04 | `04_triggers_auditoria.sql` | Triggers de auditoria y de negocio |
| 05 | `05_consultas_informes.sql` | Vistas y SP de los 3 informes |
| 06 | `06_indices_optimizacion.sql` | Indices + ejemplo de plan de ejecucion |
| 07 | `07_datawarehouse_esquema.sql` | Crea `DW_Ventas` (esquema estrella) |
| 08 | `08_etl_stored_procedure.sql` | Crea el SP de ETL (no lo ejecuta aun) |
| 09 | `09_backup_restore.sql` | Genera respaldos FULL + DIFF + LOG |
| 10 | `10_datos_prueba.sql` | Carga datos de prueba (usa los SPs) |
| 11 | `11_replicacion_transaccional.sql` | Alta disponibilidad: replicacion transaccional (requiere 2 instancias; NO auto-ejecutar) |
| 12 | `12_mirroring.sql` | Alta disponibilidad: database mirroring/espejo (requiere 2 instancias; NO auto-ejecutar) |

### Paso final: ejecutar el ETL (despues del script 10)

El ETL se ejecuta **al final** porque necesita los datos ya cargados:

```sql
EXEC DW_Ventas.dbo.sp_ETL_CargarDW;
```

> Nota: el script 09 (respaldos) se puede volver a ejecutar en cualquier momento
> para respaldar el estado mas reciente (por ejemplo, despues del script 10).

### Alta disponibilidad (scripts 11 y 12)

El proyecto ofrece **dos tecnicas** de alta disponibilidad (ambas requieren una
**segunda instancia**, que puede ser una segunda instancia con nombre en la
misma PC; NO se necesita una VM). No se ejecutan en la corrida normal 00..10.

- **Database Mirroring / espejo** (`12_mirroring.sql`): endpoints en los puertos
  7022 (principal) y 7023 (espejo), backup+restore con NORECOVERY y
  `SET PARTNER`. Guia: `docs/guia_mirroring.md`. Permite failover manual para la demo.
- **Replicacion Transaccional** (`11_replicacion_transaccional.sql`):
  Publicador + Distribuidor + Suscriptor. Guia: `docs/guia_replicacion.md`.

Ver tambien `docs/estrategia_alta_disponibilidad.md` (respaldos FULL+DIFF+LOG,
que son el cimiento de ambas tecnicas).

## Comprobaciones rapidas

```sql
-- Oportunidades con su etapa, % y montos
SELECT * FROM Comercial.vw_OportunidadDetalle ORDER BY NumeroOportunidad;

-- Informes
EXEC Comercial.sp_Informe_OportunidadesPorFecha '2025-06-01','2025-06-30';
EXEC Comercial.sp_Informe_OportunidadesPorGestor;
EXEC Comercial.sp_Informe_GanadasPerdidas;

-- Auditoria e historial de etapas (generados por triggers)
SELECT TOP 20 * FROM Comercial.Auditoria ORDER BY AuditoriaID DESC;
SELECT * FROM Comercial.HistorialEtapa;

-- Data Warehouse
SELECT * FROM DW_Ventas.dbo.Hechos_Oportunidades;
```

## Estructura del repositorio

```
/proyecto-bdii
  /sql    -> 00..10 (corrida normal) + 11 replicacion + 12 mirroring (alta disponibilidad)
  /docs   -> modelo_ER, diccionario_datos, guion_demo_video,
             estrategia_alta_disponibilidad, guia_replicacion, guia_mirroring
  README.md
```

## Notas de diseno

- Objetos y nombres en espanol, dentro del esquema `Comercial`
  (estructura SQL Server: Instancia -> Base -> Esquema -> Objeto).
- Los valores derivados (`PorcentajeAvance`, `MontoPonderado`) se mantienen
  consistentes mediante el trigger `tr_Oportunidad_Etapa` y los SPs.
- No se configura Always On (requiere segunda instancia); ver
  `docs/estrategia_alta_disponibilidad.md`.
