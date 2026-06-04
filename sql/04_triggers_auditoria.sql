/* ============================================================================
   04_triggers_auditoria.sql
   Objetivo:
     A) Triggers de AUDITORIA sobre tablas clave (Cliente, Oportunidad,
        Actividad): registran tabla afectada, operacion (INSERT/UPDATE/DELETE),
        usuario, fecha/hora y datos antes/despues (en formato JSON).
     B) Trigger de NEGOCIO sobre Oportunidad: al cambiar de etapa recalcula
        el porcentaje de avance y el monto ponderado, y guarda el historial.
   ============================================================================ */

USE Innovacion;
GO

-- Opciones requeridas para crear modulos compatibles con indices filtrados
-- (en SSMS estan en ON por defecto).
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* --------------------------------------------------------------------------
   A) AUDITORIA - CLIENTE
   El estado anterior (deleted) y posterior (inserted) se serializan a JSON
   con FOR JSON. La operacion se deduce por la presencia de filas inserted/deleted.
   -------------------------------------------------------------------------- */
CREATE OR ALTER TRIGGER Comercial.tr_Auditoria_Cliente
ON Comercial.Cliente
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @op VARCHAR(10);
    IF EXISTS (SELECT 1 FROM inserted) AND EXISTS (SELECT 1 FROM deleted) SET @op = 'UPDATE';
    ELSE IF EXISTS (SELECT 1 FROM inserted) SET @op = 'INSERT';
    ELSE SET @op = 'DELETE';

    INSERT INTO Comercial.Auditoria (TablaAfectada, Operacion, ClavePrimaria, DatosAntes, DatosDespues)
    SELECT 'Comercial.Cliente', @op,
           CAST(COALESCE(i.ClienteID, d.ClienteID) AS VARCHAR(50)),
           (SELECT d.* FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           (SELECT i.* FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
    FROM inserted i
    FULL OUTER JOIN deleted d ON i.ClienteID = d.ClienteID;
END
GO

/* --------------------------------------------------------------------------
   A) AUDITORIA - OPORTUNIDAD
   -------------------------------------------------------------------------- */
CREATE OR ALTER TRIGGER Comercial.tr_Auditoria_Oportunidad
ON Comercial.Oportunidad
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @op VARCHAR(10);
    IF EXISTS (SELECT 1 FROM inserted) AND EXISTS (SELECT 1 FROM deleted) SET @op = 'UPDATE';
    ELSE IF EXISTS (SELECT 1 FROM inserted) SET @op = 'INSERT';
    ELSE SET @op = 'DELETE';

    INSERT INTO Comercial.Auditoria (TablaAfectada, Operacion, ClavePrimaria, DatosAntes, DatosDespues)
    SELECT 'Comercial.Oportunidad', @op,
           CAST(COALESCE(i.OportunidadID, d.OportunidadID) AS VARCHAR(50)),
           (SELECT d.* FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           (SELECT i.* FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
    FROM inserted i
    FULL OUTER JOIN deleted d ON i.OportunidadID = d.OportunidadID;
END
GO

/* --------------------------------------------------------------------------
   A) AUDITORIA - ACTIVIDAD
   -------------------------------------------------------------------------- */
CREATE OR ALTER TRIGGER Comercial.tr_Auditoria_Actividad
ON Comercial.Actividad
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @op VARCHAR(10);
    IF EXISTS (SELECT 1 FROM inserted) AND EXISTS (SELECT 1 FROM deleted) SET @op = 'UPDATE';
    ELSE IF EXISTS (SELECT 1 FROM inserted) SET @op = 'INSERT';
    ELSE SET @op = 'DELETE';

    INSERT INTO Comercial.Auditoria (TablaAfectada, Operacion, ClavePrimaria, DatosAntes, DatosDespues)
    SELECT 'Comercial.Actividad', @op,
           CAST(COALESCE(i.ActividadID, d.ActividadID) AS VARCHAR(50)),
           (SELECT d.* FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           (SELECT i.* FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
    FROM inserted i
    FULL OUTER JOIN deleted d ON i.ActividadID = d.ActividadID;
END
GO

/* --------------------------------------------------------------------------
   B) NEGOCIO - RECALCULO POR CAMBIO DE ETAPA
   Cuando cambia la EtapaID de una oportunidad:
     - Actualiza PorcentajeAvance con el % del catalogo de etapas.
     - Recalcula MontoPonderado = MontoPotencial * % / 100.
     - Inserta el cambio en HistorialEtapa.
   La recursion directa de triggers esta deshabilitada por defecto, por lo que
   el UPDATE interno (que no toca EtapaID) no vuelve a disparar este trigger.
   -------------------------------------------------------------------------- */
CREATE OR ALTER TRIGGER Comercial.tr_Oportunidad_Etapa
ON Comercial.Oportunidad
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Solo actuar si efectivamente cambio la columna EtapaID.
    IF NOT UPDATE(EtapaID) RETURN;

    -- Recalcular porcentaje y monto ponderado para las filas cuya etapa cambio.
    UPDATE o
    SET o.PorcentajeAvance = e.Porcentaje,
        o.MontoPonderado   = CAST(o.MontoPotencial * e.Porcentaje / 100.0 AS DECIMAL(14,2))
    FROM Comercial.Oportunidad o
    INNER JOIN inserted i ON o.OportunidadID = i.OportunidadID
    INNER JOIN deleted  d ON d.OportunidadID = i.OportunidadID
    INNER JOIN Comercial.Etapa e ON e.EtapaID = i.EtapaID
    WHERE i.EtapaID <> d.EtapaID;

    -- Registrar el cambio de etapa en el historial.
    INSERT INTO Comercial.HistorialEtapa (OportunidadID, EtapaAnteriorID, EtapaNuevaID, PorcentajeNuevo)
    SELECT i.OportunidadID, d.EtapaID, i.EtapaID, e.Porcentaje
    FROM inserted i
    INNER JOIN deleted d ON d.OportunidadID = i.OportunidadID
    INNER JOIN Comercial.Etapa e ON e.EtapaID = i.EtapaID
    WHERE i.EtapaID <> d.EtapaID;
END
GO

PRINT 'Triggers de auditoria y de negocio creados correctamente.';
GO
