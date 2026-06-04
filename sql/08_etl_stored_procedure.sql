/* ============================================================================
   08_etl_stored_procedure.sql
   Objetivo: Stored Procedure de ETL que EXTRAE de la base transaccional
   "Innovacion", TRANSFORMA/AGREGA y CARGA el Data Warehouse "DW_Ventas".
   Es la demostracion del proceso ETL (Extraccion - Transformacion - Carga).

   IMPORTANTE: Ejecutar este SP DESPUES de haber cargado datos de prueba
   (10_datos_prueba.sql). El SP es idempotente: recarga (full reload) el DW.
   ============================================================================ */

USE DW_Ventas;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_ETL_CargarDW
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRAN;

        /* ----- FASE 0: Limpieza (full reload) -----
           Se vacian las tablas en orden (las que tienen FK primero). */
        DELETE FROM dbo.Hechos_Resumen_MesGestor;
        DELETE FROM dbo.Hechos_Oportunidades;
        DELETE FROM dbo.Dim_Cliente;
        DELETE FROM dbo.Dim_Gestor;
        DELETE FROM dbo.Dim_Etapa;
        DELETE FROM dbo.Dim_Estado;
        DELETE FROM dbo.Dim_Fecha;

        /* ----- FASE 1: EXTRACCION + CARGA DE DIMENSIONES ----- */

        -- Dim_Fecha: se generan las fechas presentes en las oportunidades
        -- (fecha de inicio y de cierre) usando una tabla de numeros en linea.
        ;WITH Fechas AS (
            SELECT DISTINCT FechaInicio AS Fecha FROM Innovacion.Comercial.Oportunidad
            UNION
            SELECT DISTINCT FechaCierre FROM Innovacion.Comercial.Oportunidad WHERE FechaCierre IS NOT NULL
        )
        INSERT INTO dbo.Dim_Fecha (FechaKey, Fecha, Dia, Mes, NombreMes, Trimestre, Anio)
        SELECT  (YEAR(Fecha) * 10000 + MONTH(Fecha) * 100 + DAY(Fecha)) AS FechaKey,
                Fecha,
                DAY(Fecha),
                MONTH(Fecha),
                DATENAME(MONTH, Fecha),
                DATEPART(QUARTER, Fecha),
                YEAR(Fecha)
        FROM Fechas;

        -- Dim_Cliente (transformacion: se limpian espacios sobrantes en los textos)
        INSERT INTO dbo.Dim_Cliente (ClienteID, CodigoCliente, NombreComercial, Division)
        SELECT c.ClienteID, LTRIM(RTRIM(c.CodigoCliente)), LTRIM(RTRIM(c.NombreComercial)), LTRIM(RTRIM(d.Nombre))
        FROM Innovacion.Comercial.Cliente c
        INNER JOIN Innovacion.Comercial.DivisionCliente d ON d.DivisionClienteID = c.DivisionClienteID;

        -- Dim_Gestor (transformacion: limpieza de espacios)
        INSERT INTO dbo.Dim_Gestor (EmpleadoID, Codigo, Nombre, Rol)
        SELECT e.EmpleadoID, LTRIM(RTRIM(e.Codigo)), LTRIM(RTRIM(e.Nombre)), LTRIM(RTRIM(r.Nombre))
        FROM Innovacion.Comercial.Empleado e
        INNER JOIN Innovacion.Comercial.RolEmpleado r ON r.RolEmpleadoID = e.RolEmpleadoID;

        -- Dim_Etapa
        INSERT INTO dbo.Dim_Etapa (EtapaID, Nombre, Porcentaje)
        SELECT EtapaID, Nombre, Porcentaje
        FROM Innovacion.Comercial.Etapa;

        -- Dim_Estado: combinacion estado x resultado realmente usada.
        INSERT INTO dbo.Dim_Estado (Estado, Resultado)
        SELECT DISTINCT est.Nombre, res.Nombre
        FROM Innovacion.Comercial.Oportunidad o
        INNER JOIN Innovacion.Comercial.EstadoOportunidad    est ON est.EstadoOportunidadID    = o.EstadoOportunidadID
        INNER JOIN Innovacion.Comercial.ResultadoOportunidad res ON res.ResultadoOportunidadID = o.ResultadoOportunidadID;

        /* ----- FASE 2: TRANSFORMACION + CARGA DE HECHOS -----
           Se enlaza cada oportunidad con las claves sustitutas de cada dimension. */
        INSERT INTO dbo.Hechos_Oportunidades
            (FechaKey, ClienteKey, GestorKey, EtapaKey, EstadoKey, NumeroOportunidad,
             MontoPotencial, MontoPonderado, PorcentajeAvance, ConteoOportunidad)
        SELECT
            df.FechaKey,
            dc.ClienteKey,
            dg.GestorKey,
            de.EtapaKey,
            ds.EstadoKey,
            o.NumeroOportunidad,
            o.MontoPotencial,
            o.MontoPonderado,
            o.PorcentajeAvance,
            1
        FROM Innovacion.Comercial.Oportunidad o
        INNER JOIN Innovacion.Comercial.EstadoOportunidad    est ON est.EstadoOportunidadID    = o.EstadoOportunidadID
        INNER JOIN Innovacion.Comercial.ResultadoOportunidad res ON res.ResultadoOportunidadID = o.ResultadoOportunidadID
        INNER JOIN dbo.Dim_Fecha   df ON df.Fecha     = o.FechaInicio
        INNER JOIN dbo.Dim_Cliente dc ON dc.ClienteID = o.ClienteID
        INNER JOIN dbo.Dim_Gestor  dg ON dg.EmpleadoID = o.ComercialID
        INNER JOIN dbo.Dim_Etapa   de ON de.EtapaID   = o.EtapaID
        INNER JOIN dbo.Dim_Estado  ds ON ds.Estado    = est.Nombre AND ds.Resultado = res.Nombre;

        /* ----- FASE 3: TRANSFORMACION/AGREGACION + CARGA DE HECHOS RESUMIDOS -----
           A partir del detalle ya cargado se agregan los hechos por mes y gestor,
           se cuentan ganadas/perdidas/abiertas y se calcula la tasa de conversion. */
        INSERT INTO dbo.Hechos_Resumen_MesGestor
            (Anio, Mes, NombreMes, GestorKey, Gestor, NumOportunidades,
             NumGanadas, NumPerdidas, NumAbiertas, TotalPotencial, TotalPonderado, TasaConversion)
        SELECT
            f.Anio,
            f.Mes,
            MAX(f.NombreMes),
            g.GestorKey,
            MAX(g.Nombre),
            COUNT(*),
            SUM(CASE WHEN ds.Resultado = 'Ganado'  THEN 1 ELSE 0 END),
            SUM(CASE WHEN ds.Resultado = 'Perdido' THEN 1 ELSE 0 END),
            SUM(CASE WHEN ds.Resultado = 'Abierto' THEN 1 ELSE 0 END),
            SUM(h.MontoPotencial),
            SUM(h.MontoPonderado),
            CAST(CASE
                    WHEN SUM(CASE WHEN ds.Resultado IN ('Ganado','Perdido') THEN 1 ELSE 0 END) = 0 THEN 0
                    ELSE 100.0 * SUM(CASE WHEN ds.Resultado = 'Ganado' THEN 1 ELSE 0 END)
                              / SUM(CASE WHEN ds.Resultado IN ('Ganado','Perdido') THEN 1 ELSE 0 END)
                 END AS DECIMAL(5,2))
        FROM dbo.Hechos_Oportunidades h
        INNER JOIN dbo.Dim_Fecha  f  ON f.FechaKey   = h.FechaKey
        INNER JOIN dbo.Dim_Gestor g  ON g.GestorKey  = h.GestorKey
        INNER JOIN dbo.Dim_Estado ds ON ds.EstadoKey = h.EstadoKey
        GROUP BY f.Anio, f.Mes, g.GestorKey;

        COMMIT;

        DECLARE @filas INT = (SELECT COUNT(*) FROM dbo.Hechos_Oportunidades);
        PRINT 'ETL finalizado. Filas cargadas en Hechos_Oportunidades: ' + CAST(@filas AS VARCHAR(10));
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

PRINT 'SP de ETL "sp_ETL_CargarDW" creado correctamente.';
GO

/* --------------------------------------------------------------------------
   EJECUCION DEL ETL (correr DESPUES de 10_datos_prueba.sql):
   --------------------------------------------------------------------------
   EXEC DW_Ventas.dbo.sp_ETL_CargarDW;

   -- Consultas analiticas de comprobacion:
   -- Monto ponderado por gestor:
   SELECT g.Nombre AS Gestor, SUM(h.MontoPonderado) AS TotalPonderado, COUNT(*) AS Oportunidades
   FROM DW_Ventas.dbo.Hechos_Oportunidades h
   INNER JOIN DW_Ventas.dbo.Dim_Gestor g ON g.GestorKey = h.GestorKey
   GROUP BY g.Nombre ORDER BY TotalPonderado DESC;

   -- Monto potencial por mes:
   SELECT f.Anio, f.NombreMes, SUM(h.MontoPotencial) AS Potencial
   FROM DW_Ventas.dbo.Hechos_Oportunidades h
   INNER JOIN DW_Ventas.dbo.Dim_Fecha f ON f.FechaKey = h.FechaKey
   GROUP BY f.Anio, f.Mes, f.NombreMes ORDER BY f.Anio, f.Mes;

   -- Hechos resumidos por mes y gestor (incluye tasa de conversion):
   SELECT Anio, NombreMes, Gestor, NumOportunidades, NumGanadas, NumPerdidas,
          NumAbiertas, TotalPotencial, TotalPonderado, TasaConversion
   FROM DW_Ventas.dbo.Hechos_Resumen_MesGestor
   ORDER BY Anio, Mes, Gestor;
   -------------------------------------------------------------------------- */
