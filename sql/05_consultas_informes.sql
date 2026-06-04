/* ============================================================================
   05_consultas_informes.sql
   Objetivo: Las 3 consultas de informes solicitadas por el enunciado (punto 5),
   expuestas como vistas reutilizables y como stored procedures parametrizados:
     1. Oportunidades por fecha.
     2. Oportunidades por gestor comercial.
     3. Oportunidades ganadas o perdidas.
   ============================================================================ */

USE Innovacion;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* --------------------------------------------------------------------------
   Vista base: aplana la oportunidad con sus catalogos para reutilizar en
   los tres informes y en el ETL.
   -------------------------------------------------------------------------- */
CREATE OR ALTER VIEW Comercial.vw_OportunidadDetalle
AS
SELECT  o.OportunidadID,
        o.NumeroOportunidad,
        o.Nombre,
        t.Nombre  AS Tipo,
        c.ClienteID,
        c.NombreComercial AS Cliente,
        o.ComercialID,
        ges.Nombre AS Gestor,
        est.Nombre AS Estado,
        et.Nombre  AS Etapa,
        o.PorcentajeAvance,
        o.FechaInicio,
        o.FechaCierrePrevista,
        o.FechaCierre,
        o.MontoPotencial,
        o.MontoPonderado,
        res.Nombre AS Resultado,
        o.ComentarioCierre
FROM Comercial.Oportunidad o
INNER JOIN Comercial.TipoOportunidad      t   ON t.TipoOportunidadID        = o.TipoOportunidadID
INNER JOIN Comercial.Cliente              c   ON c.ClienteID                = o.ClienteID
INNER JOIN Comercial.Empleado             ges ON ges.EmpleadoID             = o.ComercialID
INNER JOIN Comercial.EstadoOportunidad    est ON est.EstadoOportunidadID    = o.EstadoOportunidadID
INNER JOIN Comercial.Etapa                et  ON et.EtapaID                 = o.EtapaID
INNER JOIN Comercial.ResultadoOportunidad res ON res.ResultadoOportunidadID = o.ResultadoOportunidadID;
GO

/* --------------------------------------------------------------------------
   INFORME 1: Oportunidades por fecha (rango de fecha de inicio).
   -------------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE Comercial.sp_Informe_OportunidadesPorFecha
    @FechaDesde DATE,
    @FechaHasta DATE
AS
BEGIN
    SET NOCOUNT ON;
    SELECT NumeroOportunidad, Nombre, Cliente, Gestor, Etapa, PorcentajeAvance,
           FechaInicio, FechaCierrePrevista, MontoPotencial, MontoPonderado, Estado, Resultado
    FROM Comercial.vw_OportunidadDetalle
    WHERE FechaInicio BETWEEN @FechaDesde AND @FechaHasta
    ORDER BY FechaInicio, NumeroOportunidad;
END
GO

/* --------------------------------------------------------------------------
   INFORME 2: Oportunidades por gestor comercial.
   Incluye totales por gestor (conteo y montos) ademas del detalle.
   -------------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE Comercial.sp_Informe_OportunidadesPorGestor
    @ComercialID INT = NULL   -- NULL = todos los gestores
AS
BEGIN
    SET NOCOUNT ON;

    -- Detalle
    SELECT Gestor, NumeroOportunidad, Nombre, Cliente, Etapa, PorcentajeAvance,
           MontoPotencial, MontoPonderado, Estado, Resultado
    FROM Comercial.vw_OportunidadDetalle
    WHERE (@ComercialID IS NULL OR ComercialID = @ComercialID)
    ORDER BY Gestor, NumeroOportunidad;

    -- Resumen por gestor
    SELECT Gestor,
           COUNT(*)                AS TotalOportunidades,
           SUM(MontoPotencial)     AS TotalPotencial,
           SUM(MontoPonderado)     AS TotalPonderado,
           SUM(CASE WHEN Resultado = 'Ganado'  THEN 1 ELSE 0 END) AS Ganadas,
           SUM(CASE WHEN Resultado = 'Perdido' THEN 1 ELSE 0 END) AS Perdidas
    FROM Comercial.vw_OportunidadDetalle
    WHERE (@ComercialID IS NULL OR ComercialID = @ComercialID)
    GROUP BY Gestor
    ORDER BY Gestor;
END
GO

/* --------------------------------------------------------------------------
   INFORME 3: Oportunidades ganadas o perdidas.
   -------------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE Comercial.sp_Informe_GanadasPerdidas
    @Resultado VARCHAR(15) = NULL   -- 'Ganado', 'Perdido' o NULL (ambos)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT NumeroOportunidad, Nombre, Cliente, Gestor, Resultado,
           PorcentajeAvance, FechaInicio, FechaCierre, MontoPotencial, MontoPonderado, ComentarioCierre
    FROM Comercial.vw_OportunidadDetalle
    WHERE Resultado IN ('Ganado', 'Perdido')
      AND (@Resultado IS NULL OR Resultado = @Resultado)
    ORDER BY Resultado, FechaCierre;
END
GO

PRINT 'Vistas e informes (consultas) creados correctamente.';
GO

/* --------------------------------------------------------------------------
   EJEMPLOS DE EJECUCION (descomentar para probar tras cargar 10_datos_prueba):
   --------------------------------------------------------------------------
   EXEC Comercial.sp_Informe_OportunidadesPorFecha @FechaDesde='2025-06-01', @FechaHasta='2025-06-30';
   EXEC Comercial.sp_Informe_OportunidadesPorGestor;          -- todos
   EXEC Comercial.sp_Informe_GanadasPerdidas;                 -- ganadas y perdidas
   EXEC Comercial.sp_Informe_GanadasPerdidas @Resultado='Ganado';
   -------------------------------------------------------------------------- */
