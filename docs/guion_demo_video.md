# Guion para el video de demostracion (5 minutos)

Objetivo: mostrar en vivo, desde SQL Server Management Studio (SSMS), que la
base de datos cumple los requisitos tecnicos. Ejecutar los scripts en orden.

## Minuto 0:00 - 0:30 | Introduccion
- Presentar el caso: Innovacion, S.A. necesita dar seguimiento a oportunidades
  de venta (ganadas / perdidas / abiertas).
- Mostrar el diagrama ER (`docs/modelo_ER.md`) y mencionar la normalizacion 3FN.

## Minuto 0:30 - 1:30 | Creacion de la base y estructura
1. Ejecutar `00_crear_base.sql` (crea la base, modelo FULL).
2. Ejecutar `01_tablas_constraints.sql` (esquema `Comercial`, tablas, PK/FK/CHECK).
3. Ejecutar `02_catalogos_datos_iniciales.sql` (catalogos / enumerados).
- Resaltar la estructura: Instancia -> Base `Innovacion` -> Esquema `Comercial` -> Objetos.
- Mostrar el arbol de objetos en SSMS (Tables, Programmability).

## Minuto 1:30 - 2:30 | Programabilidad (SP, triggers, indices)
4. Ejecutar `03_stored_procedures_crud.sql` (CRUD con transacciones y TRY/CATCH).
5. Ejecutar `04_triggers_auditoria.sql` (auditoria + recalculo por etapa).
6. Ejecutar `05_consultas_informes.sql` (vistas e informes).
7. Ejecutar `06_indices_optimizacion.sql` (indices + plan de ejecucion).

## Minuto 2:30 - 3:30 | Datos de prueba y reglas de negocio
8. Ejecutar `10_datos_prueba.sql`. Explicar mientras corre:
   - Se usan los SPs (no INSERT directos): generan correlativos y validan.
   - La oportunidad de 30,357.14 pasa a "Acuerdo de Cierre" (100%) -> el TRIGGER
     recalcula `MontoPonderado` y `PorcentajeAvance` y guarda `HistorialEtapa`.
   - Se cierra como GANADA (valida 100% + comentario obligatorio).
   - Otra se cierra como PERDIDA.
- Demostrar una VALIDACION fallando a proposito (opcional):
  ```sql
  -- Debe fallar: no esta al 100%
  EXEC Comercial.sp_Oportunidad_Cerrar 1001, 'Ganado', 'prueba';
  ```
- Mostrar la auditoria:
  ```sql
  SELECT TOP 10 * FROM Comercial.Auditoria ORDER BY AuditoriaID DESC;
  SELECT * FROM Comercial.HistorialEtapa;
  ```

## Minuto 3:30 - 4:15 | Informes y optimizacion
9. Ejecutar los informes:
   ```sql
   EXEC Comercial.sp_Informe_OportunidadesPorFecha '2025-06-01','2025-06-30';
   EXEC Comercial.sp_Informe_OportunidadesPorGestor;
   EXEC Comercial.sp_Informe_GanadasPerdidas;
   ```
- Activar "Include Actual Execution Plan" (Ctrl+M) y correr la consulta de
  ejemplo del script 06 para mostrar el Index Seek sobre `IX_Oportunidad_FechaInicio`.

## Minuto 4:15 - 4:45 | Data Warehouse + ETL
10. Ejecutar `07_datawarehouse_esquema.sql` (DW estrella) y
    `08_etl_stored_procedure.sql` (crea el SP de ETL).
11. Ejecutar el ETL y mostrar el detalle y el resumen agregado (transformacion):
    ```sql
    EXEC DW_Ventas.dbo.sp_ETL_CargarDW;
    -- Hechos detallados
    SELECT g.Nombre, SUM(h.MontoPonderado) AS Ponderado
    FROM DW_Ventas.dbo.Hechos_Oportunidades h
    JOIN DW_Ventas.dbo.Dim_Gestor g ON g.GestorKey = h.GestorKey
    GROUP BY g.Nombre;
    -- Hechos resumidos por mes y gestor (con tasa de conversion)
    SELECT Anio, NombreMes, Gestor, NumOportunidades, NumGanadas, NumPerdidas,
           TotalPonderado, TasaConversion
    FROM DW_Ventas.dbo.Hechos_Resumen_MesGestor ORDER BY Anio, Mes, Gestor;
    ```

## Minuto 4:45 - 5:00 | Alta disponibilidad y cierre
12. Respaldos: ejecutar `09_backup_restore.sql` (BACKUP FULL + DIFF + LOG) y
    mostrar los archivos `.bak`/`.trn` en `C:\Backups\Innovacion`.
13. Replicacion transaccional (alta disponibilidad):
    - Mostrar el **Replication Monitor** con los agentes corriendo.
    - Insertar un cliente en el **servidor principal** y verlo aparecer en el
      **servidor secundario** (ver `docs/guia_replicacion.md`, seccion 5).
    - Mencionar que se uso una VM/segunda instancia como suscriptor.
- Cerrar resumiendo: diseno 3FN, ACID, SP, triggers, optimizacion, DW/ETL y
  alta disponibilidad (respaldos + replicacion).

> Antes de grabar: crear la carpeta de respaldos con
> `New-Item -ItemType Directory -Force C:\Backups\Innovacion` en PowerShell.
