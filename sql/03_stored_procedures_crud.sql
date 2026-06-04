/* ============================================================================
   03_stored_procedures_crud.sql
   Objetivo: Procedimientos almacenados CRUD por cada entidad principal
   (Empleado, Cliente, Oportunidad, Actividad) con:
     - Transacciones explicitas (BEGIN TRAN / COMMIT / ROLLBACK).
     - Manejo de errores (TRY...CATCH) -> cumple modelo ACID.
     - Validaciones de negocio (reglas del enunciado).
   ============================================================================ */

USE Innovacion;
GO

-- Opciones requeridas para crear modulos compatibles con indices filtrados
-- y/o columnas calculadas (en SSMS estan en ON por defecto).
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* ======================== ENTIDAD: EMPLEADO ============================== */

CREATE OR ALTER PROCEDURE Comercial.sp_Empleado_Crear
    @Codigo        VARCHAR(15),
    @Nombre        VARCHAR(100),
    @RolEmpleadoID INT,
    @Correo        VARCHAR(100) = NULL,
    @EmpleadoID    INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF EXISTS (SELECT 1 FROM Comercial.Empleado WHERE Codigo = @Codigo)
            THROW 51001, 'Ya existe un empleado con ese codigo.', 1;
        IF NOT EXISTS (SELECT 1 FROM Comercial.RolEmpleado WHERE RolEmpleadoID = @RolEmpleadoID)
            THROW 51002, 'El rol indicado no existe.', 1;

        INSERT INTO Comercial.Empleado (Codigo, Nombre, RolEmpleadoID, Correo)
        VALUES (@Codigo, @Nombre, @RolEmpleadoID, @Correo);

        SET @EmpleadoID = SCOPE_IDENTITY();
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE Comercial.sp_Empleado_Leer
    @EmpleadoID INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT e.EmpleadoID, e.Codigo, e.Nombre, r.Nombre AS Rol, e.Correo, e.Activo
    FROM Comercial.Empleado e
    INNER JOIN Comercial.RolEmpleado r ON r.RolEmpleadoID = e.RolEmpleadoID
    WHERE (@EmpleadoID IS NULL OR e.EmpleadoID = @EmpleadoID)
    ORDER BY e.Nombre;
END
GO

CREATE OR ALTER PROCEDURE Comercial.sp_Empleado_Actualizar
    @EmpleadoID    INT,
    @Nombre        VARCHAR(100),
    @RolEmpleadoID INT,
    @Correo        VARCHAR(100) = NULL,
    @Activo        BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM Comercial.Empleado WHERE EmpleadoID = @EmpleadoID)
            THROW 51003, 'El empleado no existe.', 1;

        UPDATE Comercial.Empleado
        SET Nombre = @Nombre, RolEmpleadoID = @RolEmpleadoID, Correo = @Correo, Activo = @Activo
        WHERE EmpleadoID = @EmpleadoID;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE Comercial.sp_Empleado_Borrar
    @EmpleadoID INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRAN;
        -- No se permite borrar si esta referenciado por oportunidades o actividades.
        IF EXISTS (SELECT 1 FROM Comercial.Oportunidad
                   WHERE ComercialID = @EmpleadoID OR AsistenteID = @EmpleadoID OR GerenteID = @EmpleadoID)
           OR EXISTS (SELECT 1 FROM Comercial.Actividad WHERE ResponsableID = @EmpleadoID)
        BEGIN
            -- Borrado logico: se inactiva en lugar de eliminar (preserva integridad historica).
            UPDATE Comercial.Empleado SET Activo = 0 WHERE EmpleadoID = @EmpleadoID;
        END
        ELSE
        BEGIN
            DELETE FROM Comercial.Empleado WHERE EmpleadoID = @EmpleadoID;
        END
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

/* ======================== ENTIDAD: CLIENTE ============================== */

CREATE OR ALTER PROCEDURE Comercial.sp_Cliente_Crear
    @CodigoCliente     VARCHAR(15),
    @NombreComercial   VARCHAR(120),
    @Direccion         VARCHAR(200) = NULL,
    @Telefono          VARCHAR(20)  = NULL,
    @Celular           VARCHAR(20)  = NULL,
    @Correo            VARCHAR(100) = NULL,
    @PersonaContacto   VARCHAR(100) = NULL,
    @DivisionClienteID INT,
    @ClienteID         INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF EXISTS (SELECT 1 FROM Comercial.Cliente WHERE CodigoCliente = @CodigoCliente)
            THROW 52001, 'Ya existe un cliente con ese codigo.', 1;
        IF NOT EXISTS (SELECT 1 FROM Comercial.DivisionCliente WHERE DivisionClienteID = @DivisionClienteID)
            THROW 52002, 'La division de cliente indicada no existe.', 1;

        INSERT INTO Comercial.Cliente
            (CodigoCliente, NombreComercial, Direccion, Telefono, Celular, Correo, PersonaContacto, DivisionClienteID)
        VALUES
            (@CodigoCliente, @NombreComercial, @Direccion, @Telefono, @Celular, @Correo, @PersonaContacto, @DivisionClienteID);

        SET @ClienteID = SCOPE_IDENTITY();
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE Comercial.sp_Cliente_Leer
    @ClienteID INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT c.ClienteID, c.CodigoCliente, c.NombreComercial, c.Direccion, c.Telefono,
           c.Celular, c.Correo, c.PersonaContacto, d.Nombre AS Division, c.FechaRegistro
    FROM Comercial.Cliente c
    INNER JOIN Comercial.DivisionCliente d ON d.DivisionClienteID = c.DivisionClienteID
    WHERE (@ClienteID IS NULL OR c.ClienteID = @ClienteID)
    ORDER BY c.NombreComercial;
END
GO

CREATE OR ALTER PROCEDURE Comercial.sp_Cliente_Actualizar
    @ClienteID         INT,
    @NombreComercial   VARCHAR(120),
    @Direccion         VARCHAR(200) = NULL,
    @Telefono          VARCHAR(20)  = NULL,
    @Celular           VARCHAR(20)  = NULL,
    @Correo            VARCHAR(100) = NULL,
    @PersonaContacto   VARCHAR(100) = NULL,
    @DivisionClienteID INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM Comercial.Cliente WHERE ClienteID = @ClienteID)
            THROW 52003, 'El cliente no existe.', 1;

        UPDATE Comercial.Cliente
        SET NombreComercial = @NombreComercial, Direccion = @Direccion, Telefono = @Telefono,
            Celular = @Celular, Correo = @Correo, PersonaContacto = @PersonaContacto,
            DivisionClienteID = @DivisionClienteID
        WHERE ClienteID = @ClienteID;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE Comercial.sp_Cliente_Borrar
    @ClienteID INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF EXISTS (SELECT 1 FROM Comercial.Oportunidad WHERE ClienteID = @ClienteID)
           OR EXISTS (SELECT 1 FROM Comercial.Actividad WHERE ClienteID = @ClienteID)
            THROW 52004, 'No se puede borrar: el cliente tiene oportunidades o actividades asociadas.', 1;

        DELETE FROM Comercial.Cliente WHERE ClienteID = @ClienteID;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

/* ======================== ENTIDAD: OPORTUNIDAD =========================== */

-- Crear: calcula numero correlativo, % de etapa, fecha de cierre prevista
-- y monto ponderado; registra la etapa inicial en el historial.
CREATE OR ALTER PROCEDURE Comercial.sp_Oportunidad_Crear
    @Nombre            VARCHAR(150),
    @TipoOportunidadID INT,
    @ClienteID         INT,
    @ContactoNombre    VARCHAR(100) = NULL,
    @ComercialID       INT,
    @AsistenteID       INT = NULL,
    @GerenteID         INT = NULL,
    @EtapaID           INT,
    @FechaInicio       DATE,
    @CierrePlanificado INT = 0,
    @UnidadCierreID    INT,
    @MontoPotencial    DECIMAL(14,2) = 0,
    @OportunidadID     INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM Comercial.Cliente WHERE ClienteID = @ClienteID)
            THROW 53001, 'El cliente indicado no existe.', 1;
        IF NOT EXISTS (SELECT 1 FROM Comercial.Etapa WHERE EtapaID = @EtapaID)
            THROW 53002, 'La etapa indicada no existe.', 1;
        IF NOT EXISTS (SELECT 1 FROM Comercial.Empleado WHERE EmpleadoID = @ComercialID)
            THROW 53003, 'El gestor comercial indicado no existe.', 1;

        DECLARE @pct    DECIMAL(5,2) = (SELECT Porcentaje FROM Comercial.Etapa WHERE EtapaID = @EtapaID);
        DECLARE @unidad VARCHAR(15)  = (SELECT Nombre FROM Comercial.UnidadCierre WHERE UnidadCierreID = @UnidadCierreID);

        -- Fecha de cierre prevista = fecha de inicio + cierre planificado (segun unidad).
        DECLARE @fechaPrevista DATE =
            CASE @unidad
                WHEN 'Dias'    THEN DATEADD(DAY,   @CierrePlanificado, @FechaInicio)
                WHEN 'Semanas' THEN DATEADD(WEEK,  @CierrePlanificado, @FechaInicio)
                WHEN 'Meses'   THEN DATEADD(MONTH, @CierrePlanificado, @FechaInicio)
                ELSE @FechaInicio
            END;

        DECLARE @num           INT = NEXT VALUE FOR Comercial.seq_NumeroOportunidad;
        DECLARE @estadoAbierto INT = (SELECT EstadoOportunidadID    FROM Comercial.EstadoOportunidad    WHERE Nombre = 'Abierto');
        DECLARE @resAbierto    INT = (SELECT ResultadoOportunidadID FROM Comercial.ResultadoOportunidad WHERE Nombre = 'Abierto');

        INSERT INTO Comercial.Oportunidad
            (NumeroOportunidad, Nombre, TipoOportunidadID, ClienteID, ContactoNombre, ComercialID, AsistenteID,
             GerenteID, EstadoOportunidadID, EtapaID, PorcentajeAvance, FechaInicio, CierrePlanificado,
             UnidadCierreID, FechaCierrePrevista, MontoPotencial, MontoPonderado, ResultadoOportunidadID)
        VALUES
            (@num, @Nombre, @TipoOportunidadID, @ClienteID, @ContactoNombre, @ComercialID, @AsistenteID,
             @GerenteID, @estadoAbierto, @EtapaID, @pct, @FechaInicio, @CierrePlanificado,
             @UnidadCierreID, @fechaPrevista, @MontoPotencial,
             CAST(@MontoPotencial * @pct / 100.0 AS DECIMAL(14,2)), @resAbierto);

        SET @OportunidadID = SCOPE_IDENTITY();

        -- Registrar etapa inicial en el historial.
        INSERT INTO Comercial.HistorialEtapa (OportunidadID, EtapaAnteriorID, EtapaNuevaID, PorcentajeNuevo)
        VALUES (@OportunidadID, NULL, @EtapaID, @pct);

        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE Comercial.sp_Oportunidad_Leer
    @OportunidadID INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT o.OportunidadID, o.NumeroOportunidad, o.Nombre, t.Nombre AS Tipo,
           c.NombreComercial AS Cliente, o.ContactoNombre,
           ges.Nombre AS Gestor, asi.Nombre AS Asistente, ger.Nombre AS Gerente,
           est.Nombre AS Estado, et.Nombre AS Etapa, o.PorcentajeAvance,
           o.FechaInicio, o.FechaCierrePrevista, o.FechaCierre,
           o.MontoPotencial, o.MontoPonderado, res.Nombre AS Resultado, o.ComentarioCierre
    FROM Comercial.Oportunidad o
    INNER JOIN Comercial.TipoOportunidad      t   ON t.TipoOportunidadID      = o.TipoOportunidadID
    INNER JOIN Comercial.Cliente              c   ON c.ClienteID              = o.ClienteID
    INNER JOIN Comercial.Empleado             ges ON ges.EmpleadoID           = o.ComercialID
    LEFT  JOIN Comercial.Empleado             asi ON asi.EmpleadoID           = o.AsistenteID
    LEFT  JOIN Comercial.Empleado             ger ON ger.EmpleadoID           = o.GerenteID
    INNER JOIN Comercial.EstadoOportunidad    est ON est.EstadoOportunidadID  = o.EstadoOportunidadID
    INNER JOIN Comercial.Etapa                et  ON et.EtapaID               = o.EtapaID
    INNER JOIN Comercial.ResultadoOportunidad res ON res.ResultadoOportunidadID = o.ResultadoOportunidadID
    WHERE (@OportunidadID IS NULL OR o.OportunidadID = @OportunidadID)
    ORDER BY o.NumeroOportunidad;
END
GO

-- Actualizar datos generales (no cambia etapa ni cierra; eso tiene SP propio).
CREATE OR ALTER PROCEDURE Comercial.sp_Oportunidad_Actualizar
    @OportunidadID     INT,
    @Nombre            VARCHAR(150),
    @ContactoNombre    VARCHAR(100) = NULL,
    @ComercialID       INT,
    @AsistenteID       INT = NULL,
    @GerenteID         INT = NULL,
    @CierrePlanificado INT,
    @UnidadCierreID    INT,
    @MontoPotencial    DECIMAL(14,2)
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM Comercial.Oportunidad WHERE OportunidadID = @OportunidadID)
            THROW 53004, 'La oportunidad no existe.', 1;

        DECLARE @FechaInicio DATE = (SELECT FechaInicio FROM Comercial.Oportunidad WHERE OportunidadID = @OportunidadID);
        DECLARE @pct DECIMAL(5,2) = (SELECT PorcentajeAvance FROM Comercial.Oportunidad WHERE OportunidadID = @OportunidadID);
        DECLARE @unidad VARCHAR(15) = (SELECT Nombre FROM Comercial.UnidadCierre WHERE UnidadCierreID = @UnidadCierreID);

        DECLARE @fechaPrevista DATE =
            CASE @unidad
                WHEN 'Dias'    THEN DATEADD(DAY,   @CierrePlanificado, @FechaInicio)
                WHEN 'Semanas' THEN DATEADD(WEEK,  @CierrePlanificado, @FechaInicio)
                WHEN 'Meses'   THEN DATEADD(MONTH, @CierrePlanificado, @FechaInicio)
                ELSE @FechaInicio
            END;

        UPDATE Comercial.Oportunidad
        SET Nombre = @Nombre, ContactoNombre = @ContactoNombre, ComercialID = @ComercialID,
            AsistenteID = @AsistenteID, GerenteID = @GerenteID, CierrePlanificado = @CierrePlanificado,
            UnidadCierreID = @UnidadCierreID, FechaCierrePrevista = @fechaPrevista,
            MontoPotencial = @MontoPotencial,
            MontoPonderado = CAST(@MontoPotencial * @pct / 100.0 AS DECIMAL(14,2))
        WHERE OportunidadID = @OportunidadID;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

-- Cambiar de etapa: el trigger recalcula % y monto ponderado y registra historial.
CREATE OR ALTER PROCEDURE Comercial.sp_Oportunidad_CambiarEtapa
    @OportunidadID INT,
    @EtapaID       INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM Comercial.Oportunidad WHERE OportunidadID = @OportunidadID)
            THROW 53005, 'La oportunidad no existe.', 1;
        IF NOT EXISTS (SELECT 1 FROM Comercial.Etapa WHERE EtapaID = @EtapaID)
            THROW 53006, 'La etapa indicada no existe.', 1;

        UPDATE Comercial.Oportunidad
        SET EtapaID = @EtapaID
        WHERE OportunidadID = @OportunidadID;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

-- Cerrar como Ganada / Perdida: valida 100% de avance y comentario obligatorio.
CREATE OR ALTER PROCEDURE Comercial.sp_Oportunidad_Cerrar
    @OportunidadID INT,
    @Resultado     VARCHAR(15),   -- 'Ganado' o 'Perdido'
    @Comentario    VARCHAR(500),
    @FechaCierre   DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM Comercial.Oportunidad WHERE OportunidadID = @OportunidadID)
            THROW 53010, 'La oportunidad no existe.', 1;
        IF @Resultado NOT IN ('Ganado', 'Perdido')
            THROW 53011, 'El resultado debe ser Ganado o Perdido.', 1;

        DECLARE @pct DECIMAL(5,2) = (SELECT PorcentajeAvance FROM Comercial.Oportunidad WHERE OportunidadID = @OportunidadID);

        -- Regla de negocio: solo se cierra Ganada/Perdida si el avance esta en 100%.
        IF @pct < 100
            THROW 53012, 'No se puede cerrar: el porcentaje de avance debe estar en 100% (Acuerdo de Cierre).', 1;

        -- Regla de negocio: el comentario del porque es obligatorio.
        IF @Comentario IS NULL OR LTRIM(RTRIM(@Comentario)) = ''
            THROW 53013, 'Debe indicar un comentario del porque se gano o perdio la oportunidad.', 1;

        UPDATE Comercial.Oportunidad
        SET ResultadoOportunidadID = (SELECT ResultadoOportunidadID FROM Comercial.ResultadoOportunidad WHERE Nombre = @Resultado),
            EstadoOportunidadID    = (SELECT EstadoOportunidadID    FROM Comercial.EstadoOportunidad    WHERE Nombre = 'Cerrado'),
            ComentarioCierre       = @Comentario,
            FechaCierre            = COALESCE(@FechaCierre, CAST(SYSDATETIME() AS DATE))
        WHERE OportunidadID = @OportunidadID;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE Comercial.sp_Oportunidad_Borrar
    @OportunidadID INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM Comercial.Oportunidad WHERE OportunidadID = @OportunidadID)
            THROW 53014, 'La oportunidad no existe.', 1;

        -- Se elimina primero el historial dependiente (no tiene ON DELETE CASCADE).
        DELETE FROM Comercial.HistorialEtapa WHERE OportunidadID = @OportunidadID;
        DELETE FROM Comercial.Oportunidad    WHERE OportunidadID = @OportunidadID;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

/* ======================== ENTIDAD: ACTIVIDAD ============================ */

-- Crear: inserta el supertipo y, segun el tipo, el subtipo (Tarea / Reunion).
CREATE OR ALTER PROCEDURE Comercial.sp_Actividad_Crear
    @ClienteID         INT,
    @ContactoNombre    VARCHAR(100) = NULL,
    @Telefono          VARCHAR(20)  = NULL,
    @TipoActividadID   INT,
    @AsuntoActividadID INT = NULL,
    @ResponsableID     INT,
    @Fecha             DATE,
    @HoraInicio        TIME(0) = NULL,
    @HoraFinal         TIME(0) = NULL,
    @DuracionMinutos   INT = NULL,
    @PrioridadID       INT,
    @Comentario        VARCHAR(500) = NULL,
    @FinalizacionActividadID INT,
    -- Campos de subtipo (opcionales segun el tipo de actividad):
    @EstadoTareaID     INT = NULL,   -- requerido si es Tarea
    @Calle             VARCHAR(120) = NULL,
    @Ciudad            VARCHAR(80)  = NULL,
    @Sala              VARCHAR(60)  = NULL,
    @EstadoReunionID   INT = NULL,   -- requerido si es Reunion
    @ActividadID       INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRAN;
        DECLARE @tipo VARCHAR(30) = (SELECT Nombre FROM Comercial.TipoActividad WHERE TipoActividadID = @TipoActividadID);
        IF @tipo IS NULL
            THROW 54001, 'El tipo de actividad no existe.', 1;

        -- Validaciones de subtipo segun el tipo de actividad.
        IF @tipo = 'Tarea' AND @EstadoTareaID IS NULL
            THROW 54002, 'Una actividad tipo Tarea requiere un estado de tarea.', 1;
        IF @tipo = 'Reunion' AND @EstadoReunionID IS NULL
            THROW 54003, 'Una actividad tipo Reunion requiere un estado de reunion.', 1;

        DECLARE @num INT = NEXT VALUE FOR Comercial.seq_NumeroActividad;

        INSERT INTO Comercial.Actividad
            (NumeroActividad, ClienteID, ContactoNombre, Telefono, TipoActividadID, AsuntoActividadID,
             ResponsableID, Fecha, HoraInicio, HoraFinal, DuracionMinutos, PrioridadID, Comentario, FinalizacionActividadID)
        VALUES
            (@num, @ClienteID, @ContactoNombre, @Telefono, @TipoActividadID, @AsuntoActividadID,
             @ResponsableID, @Fecha, @HoraInicio, @HoraFinal, @DuracionMinutos, @PrioridadID, @Comentario, @FinalizacionActividadID);

        SET @ActividadID = SCOPE_IDENTITY();

        IF @tipo = 'Tarea'
            INSERT INTO Comercial.ActividadTarea (ActividadID, EstadoTareaID)
            VALUES (@ActividadID, @EstadoTareaID);

        IF @tipo = 'Reunion'
            INSERT INTO Comercial.ActividadReunion (ActividadID, Calle, Ciudad, Sala, EstadoReunionID)
            VALUES (@ActividadID, @Calle, @Ciudad, @Sala, @EstadoReunionID);

        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE Comercial.sp_Actividad_Leer
    @ActividadID INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT a.ActividadID, a.NumeroActividad, c.NombreComercial AS Cliente, a.ContactoNombre, a.Telefono,
           t.Nombre AS Tipo, asu.Nombre AS Asunto, e.Nombre AS Responsable, a.Fecha,
           a.HoraInicio, a.HoraFinal, a.DuracionMinutos, p.Nombre AS Prioridad, a.Comentario,
           f.Nombre AS Finalizacion,
           et.Nombre AS EstadoTarea,
           r.Calle, r.Ciudad, r.Sala, er.Nombre AS EstadoReunion
    FROM Comercial.Actividad a
    INNER JOIN Comercial.Cliente               c   ON c.ClienteID = a.ClienteID
    INNER JOIN Comercial.TipoActividad         t   ON t.TipoActividadID = a.TipoActividadID
    LEFT  JOIN Comercial.AsuntoActividad       asu ON asu.AsuntoActividadID = a.AsuntoActividadID
    INNER JOIN Comercial.Empleado              e   ON e.EmpleadoID = a.ResponsableID
    INNER JOIN Comercial.Prioridad             p   ON p.PrioridadID = a.PrioridadID
    INNER JOIN Comercial.FinalizacionActividad f   ON f.FinalizacionActividadID = a.FinalizacionActividadID
    LEFT  JOIN Comercial.ActividadTarea        tar ON tar.ActividadID = a.ActividadID
    LEFT  JOIN Comercial.EstadoTarea           et  ON et.EstadoTareaID = tar.EstadoTareaID
    LEFT  JOIN Comercial.ActividadReunion      r   ON r.ActividadID = a.ActividadID
    LEFT  JOIN Comercial.EstadoReunion         er  ON er.EstadoReunionID = r.EstadoReunionID
    WHERE (@ActividadID IS NULL OR a.ActividadID = @ActividadID)
    ORDER BY a.NumeroActividad;
END
GO

CREATE OR ALTER PROCEDURE Comercial.sp_Actividad_Actualizar
    @ActividadID             INT,
    @ContactoNombre          VARCHAR(100) = NULL,
    @Telefono                VARCHAR(20)  = NULL,
    @AsuntoActividadID       INT = NULL,
    @ResponsableID           INT,
    @Fecha                   DATE,
    @HoraInicio              TIME(0) = NULL,
    @HoraFinal               TIME(0) = NULL,
    @DuracionMinutos         INT = NULL,
    @PrioridadID             INT,
    @Comentario              VARCHAR(500) = NULL,
    @FinalizacionActividadID INT,
    @EstadoTareaID           INT = NULL,
    @Calle                   VARCHAR(120) = NULL,
    @Ciudad                  VARCHAR(80)  = NULL,
    @Sala                    VARCHAR(60)  = NULL,
    @EstadoReunionID         INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM Comercial.Actividad WHERE ActividadID = @ActividadID)
            THROW 54010, 'La actividad no existe.', 1;

        UPDATE Comercial.Actividad
        SET ContactoNombre = @ContactoNombre, Telefono = @Telefono, AsuntoActividadID = @AsuntoActividadID,
            ResponsableID = @ResponsableID, Fecha = @Fecha, HoraInicio = @HoraInicio, HoraFinal = @HoraFinal,
            DuracionMinutos = @DuracionMinutos, PrioridadID = @PrioridadID, Comentario = @Comentario,
            FinalizacionActividadID = @FinalizacionActividadID
        WHERE ActividadID = @ActividadID;

        -- Actualizar subtipos si corresponde.
        IF @EstadoTareaID IS NOT NULL AND EXISTS (SELECT 1 FROM Comercial.ActividadTarea WHERE ActividadID = @ActividadID)
            UPDATE Comercial.ActividadTarea SET EstadoTareaID = @EstadoTareaID WHERE ActividadID = @ActividadID;

        IF EXISTS (SELECT 1 FROM Comercial.ActividadReunion WHERE ActividadID = @ActividadID)
            UPDATE Comercial.ActividadReunion
            SET Calle = @Calle, Ciudad = @Ciudad, Sala = @Sala,
                EstadoReunionID = COALESCE(@EstadoReunionID, EstadoReunionID)
            WHERE ActividadID = @ActividadID;

        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE Comercial.sp_Actividad_Borrar
    @ActividadID INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM Comercial.Actividad WHERE ActividadID = @ActividadID)
            THROW 54011, 'La actividad no existe.', 1;
        -- Los subtipos se eliminan en cascada (ON DELETE CASCADE).
        DELETE FROM Comercial.Actividad WHERE ActividadID = @ActividadID;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

PRINT 'Stored procedures CRUD creados correctamente.';
GO
