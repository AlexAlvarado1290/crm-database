/* ============================================================================
   06_indices_optimizacion.sql
   Objetivo: Indices que soportan las consultas de informes (script 05) y
   notas de optimizacion (plan de ejecucion). Cada indice incluye el motivo.
   ============================================================================ */

USE Innovacion;
GO

-- El indice filtrado (IX_Oportunidad_Resultado) exige estas opciones en ON.
-- En SSMS estan activas por defecto; aqui se fijan para asegurar compatibilidad.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* --------------------------------------------------------------------------
   INDICE 1: Informe "Oportunidades por fecha".
   Filtra por rango de FechaInicio. Un indice por FechaInicio permite un
   Index Seek por rango en lugar de un Table/Clustered Scan completo.
   Se incluyen (INCLUDE) las columnas mas consultadas para lograr un
   "covering index" y evitar Key Lookups.
   -------------------------------------------------------------------------- */
CREATE NONCLUSTERED INDEX IX_Oportunidad_FechaInicio
    ON Comercial.Oportunidad (FechaInicio)
    INCLUDE (Nombre, ClienteID, ComercialID, EtapaID, PorcentajeAvance, MontoPotencial, MontoPonderado);
GO

/* --------------------------------------------------------------------------
   INDICE 2: Informe "Oportunidades por gestor comercial".
   Filtra/agrupa por ComercialID. El indice evita escanear toda la tabla al
   buscar las oportunidades de un gestor.
   -------------------------------------------------------------------------- */
CREATE NONCLUSTERED INDEX IX_Oportunidad_Comercial
    ON Comercial.Oportunidad (ComercialID)
    INCLUDE (MontoPotencial, MontoPonderado, ResultadoOportunidadID);
GO

/* --------------------------------------------------------------------------
   INDICE 3: Informe "Oportunidades ganadas o perdidas".
   Filtra por ResultadoOportunidadID. Indice filtrado: solo indexa las filas
   cerradas (Resultado distinto de 1=Abierto), manteniendo el indice pequeno
   y muy selectivo para ese informe.
   -------------------------------------------------------------------------- */
CREATE NONCLUSTERED INDEX IX_Oportunidad_Resultado
    ON Comercial.Oportunidad (ResultadoOportunidadID)
    INCLUDE (FechaCierre, MontoPotencial, MontoPonderado)
    WHERE ResultadoOportunidadID <> 1;
GO

/* --------------------------------------------------------------------------
   INDICE 4: Soporte para auditoria y consultas por tabla/fecha.
   La tabla Auditoria crece mucho; este indice acelera busquedas por tabla
   afectada y orden cronologico.
   -------------------------------------------------------------------------- */
CREATE NONCLUSTERED INDEX IX_Auditoria_Tabla_Fecha
    ON Comercial.Auditoria (TablaAfectada, FechaHora);
GO

/* --------------------------------------------------------------------------
   INDICE 5: Historial de etapas por oportunidad (lecturas frecuentes).
   -------------------------------------------------------------------------- */
CREATE NONCLUSTERED INDEX IX_HistorialEtapa_Oportunidad
    ON Comercial.HistorialEtapa (OportunidadID, FechaCambio);
GO

/* --------------------------------------------------------------------------
   INDICE 6: Actividades por responsable (consultas del gestor).
   -------------------------------------------------------------------------- */
CREATE NONCLUSTERED INDEX IX_Actividad_Responsable
    ON Comercial.Actividad (ResponsableID, Fecha);
GO

PRINT 'Indices de optimizacion creados correctamente.';
GO

/* ============================================================================
   EJEMPLO DE PLAN DE EJECUCION (EXECUTION PLAN)
   Ejecutar lo siguiente en SSMS con el boton "Include Actual Execution Plan"
   (Ctrl+M) activado para evidenciar el uso de los indices.

   Antes del indice: el optimizador hace un Clustered Index Scan (lee toda la
   tabla). Despues del indice IX_Oportunidad_FechaInicio: hace un Index Seek
   por rango + (al ser covering) sin Key Lookups.
   ============================================================================ */

SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

-- Consulta de ejemplo: deberia resolverse con Index Seek sobre IX_Oportunidad_FechaInicio
SELECT NumeroOportunidad, Nombre, MontoPotencial, MontoPonderado
FROM Comercial.Oportunidad
WHERE FechaInicio BETWEEN '2025-06-01' AND '2025-06-30';
GO

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO
