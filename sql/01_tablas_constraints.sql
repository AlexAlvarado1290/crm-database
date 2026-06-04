/* ============================================================================
   01_tablas_constraints.sql
   Objetivo: Crear el esquema "Comercial", las tablas del modelo (3FN) y todas
   las restricciones de integridad (PK, FK, CHECK, UNIQUE, NOT NULL, DEFAULT).
   Diseno normalizado: todos los enumerados se modelan como catalogos.
   ============================================================================ */

USE Innovacion;
GO

-- Esquema propio para organizar los objetos del area comercial.
-- (Estructura SQL Server: Instancia -> Base "Innovacion" -> Esquema "Comercial" -> Objetos)
IF SCHEMA_ID('Comercial') IS NULL
    EXEC('CREATE SCHEMA Comercial;');
GO

/* ----------------------------------------------------------------------------
   1. TABLAS CATALOGO (enumerados normalizados)
   ---------------------------------------------------------------------------- */

-- Division del cliente: Cliente Potencial / Cliente Final
CREATE TABLE Comercial.DivisionCliente (
    DivisionClienteID INT IDENTITY(1,1) CONSTRAINT PK_DivisionCliente PRIMARY KEY,
    Nombre            VARCHAR(30) NOT NULL CONSTRAINT UQ_DivisionCliente UNIQUE
);
GO

-- Tipo de oportunidad: Venta / Compra
CREATE TABLE Comercial.TipoOportunidad (
    TipoOportunidadID INT IDENTITY(1,1) CONSTRAINT PK_TipoOportunidad PRIMARY KEY,
    Nombre            VARCHAR(20) NOT NULL CONSTRAINT UQ_TipoOportunidad UNIQUE
);
GO

-- Estado de la oportunidad: Abierto / Cerrado
CREATE TABLE Comercial.EstadoOportunidad (
    EstadoOportunidadID INT IDENTITY(1,1) CONSTRAINT PK_EstadoOportunidad PRIMARY KEY,
    Nombre              VARCHAR(20) NOT NULL CONSTRAINT UQ_EstadoOportunidad UNIQUE
);
GO

-- Resultado final: Abierto / Ganado / Perdido
CREATE TABLE Comercial.ResultadoOportunidad (
    ResultadoOportunidadID INT IDENTITY(1,1) CONSTRAINT PK_ResultadoOportunidad PRIMARY KEY,
    Nombre                 VARCHAR(20) NOT NULL CONSTRAINT UQ_ResultadoOportunidad UNIQUE
);
GO

-- Etapas del canal de ventas con su porcentaje de avance asociado.
CREATE TABLE Comercial.Etapa (
    EtapaID    INT IDENTITY(1,1) CONSTRAINT PK_Etapa PRIMARY KEY,
    Nombre     VARCHAR(60)  NOT NULL CONSTRAINT UQ_Etapa_Nombre UNIQUE,
    Porcentaje DECIMAL(5,2) NOT NULL CONSTRAINT CK_Etapa_Porcentaje CHECK (Porcentaje >= 0 AND Porcentaje <= 100),
    Orden      INT          NOT NULL CONSTRAINT UQ_Etapa_Orden UNIQUE
);
GO

-- Unidad para el cierre planificado: Dias / Semanas / Meses
CREATE TABLE Comercial.UnidadCierre (
    UnidadCierreID INT IDENTITY(1,1) CONSTRAINT PK_UnidadCierre PRIMARY KEY,
    Nombre         VARCHAR(15) NOT NULL CONSTRAINT UQ_UnidadCierre UNIQUE
);
GO

-- Roles del personal comercial: Gestor / Asistente / Gerente
CREATE TABLE Comercial.RolEmpleado (
    RolEmpleadoID INT IDENTITY(1,1) CONSTRAINT PK_RolEmpleado PRIMARY KEY,
    Nombre        VARCHAR(40) NOT NULL CONSTRAINT UQ_RolEmpleado UNIQUE
);
GO

-- Tipo de actividad: Llamada telefonica / Reunion / Tarea / Nota
CREATE TABLE Comercial.TipoActividad (
    TipoActividadID INT IDENTITY(1,1) CONSTRAINT PK_TipoActividad PRIMARY KEY,
    Nombre          VARCHAR(30) NOT NULL CONSTRAINT UQ_TipoActividad UNIQUE
);
GO

-- Asunto de la actividad: Agendar Visita / Proyecto Nuevo / Visita a Cliente / Reclamo de Cliente
CREATE TABLE Comercial.AsuntoActividad (
    AsuntoActividadID INT IDENTITY(1,1) CONSTRAINT PK_AsuntoActividad PRIMARY KEY,
    Nombre            VARCHAR(40) NOT NULL CONSTRAINT UQ_AsuntoActividad UNIQUE
);
GO

-- Prioridad de la actividad: Normal / Alto / Bajo
CREATE TABLE Comercial.Prioridad (
    PrioridadID INT IDENTITY(1,1) CONSTRAINT PK_Prioridad PRIMARY KEY,
    Nombre      VARCHAR(15) NOT NULL CONSTRAINT UQ_Prioridad UNIQUE
);
GO

-- Estado de una actividad tipo Tarea
CREATE TABLE Comercial.EstadoTarea (
    EstadoTareaID INT IDENTITY(1,1) CONSTRAINT PK_EstadoTarea PRIMARY KEY,
    Nombre        VARCHAR(20) NOT NULL CONSTRAINT UQ_EstadoTarea UNIQUE
);
GO

-- Estado de una actividad tipo Reunion
CREATE TABLE Comercial.EstadoReunion (
    EstadoReunionID INT IDENTITY(1,1) CONSTRAINT PK_EstadoReunion PRIMARY KEY,
    Nombre          VARCHAR(20) NOT NULL CONSTRAINT UQ_EstadoReunion UNIQUE
);
GO

-- Finalizacion de la actividad: Inactivo / Cerrado
CREATE TABLE Comercial.FinalizacionActividad (
    FinalizacionActividadID INT IDENTITY(1,1) CONSTRAINT PK_FinalizacionActividad PRIMARY KEY,
    Nombre                  VARCHAR(15) NOT NULL CONSTRAINT UQ_FinalizacionActividad UNIQUE
);
GO

/* ----------------------------------------------------------------------------
   2. TABLAS MAESTRAS
   ---------------------------------------------------------------------------- */

-- Empleados / gestores del area comercial.
CREATE TABLE Comercial.Empleado (
    EmpleadoID    INT IDENTITY(1,1) CONSTRAINT PK_Empleado PRIMARY KEY,
    Codigo        VARCHAR(15)  NOT NULL CONSTRAINT UQ_Empleado_Codigo UNIQUE,
    Nombre        VARCHAR(100) NOT NULL,
    RolEmpleadoID INT          NOT NULL,
    Correo        VARCHAR(100) NULL,
    Activo        BIT          NOT NULL CONSTRAINT DF_Empleado_Activo DEFAULT (1),
    CONSTRAINT FK_Empleado_Rol FOREIGN KEY (RolEmpleadoID)
        REFERENCES Comercial.RolEmpleado(RolEmpleadoID),
    CONSTRAINT CK_Empleado_Correo CHECK (Correo IS NULL OR Correo LIKE '%_@_%_._%')
);
GO

-- Clientes / cuentas.
CREATE TABLE Comercial.Cliente (
    ClienteID         INT IDENTITY(1,1) CONSTRAINT PK_Cliente PRIMARY KEY,
    CodigoCliente     VARCHAR(15)  NOT NULL CONSTRAINT UQ_Cliente_Codigo UNIQUE,
    NombreComercial   VARCHAR(120) NOT NULL,
    Direccion         VARCHAR(200) NULL,
    Telefono          VARCHAR(20)  NULL,
    Celular           VARCHAR(20)  NULL,
    Correo            VARCHAR(100) NULL,
    PersonaContacto   VARCHAR(100) NULL,
    DivisionClienteID INT          NOT NULL,
    FechaRegistro     DATETIME2(0) NOT NULL CONSTRAINT DF_Cliente_FechaReg DEFAULT (SYSDATETIME()),
    CONSTRAINT FK_Cliente_Division FOREIGN KEY (DivisionClienteID)
        REFERENCES Comercial.DivisionCliente(DivisionClienteID),
    CONSTRAINT CK_Cliente_Correo CHECK (Correo IS NULL OR Correo LIKE '%_@_%_._%')
);
GO

/* ----------------------------------------------------------------------------
   3. SECUENCIAS (correlativos de negocio independientes del IDENTITY)
   ---------------------------------------------------------------------------- */
CREATE SEQUENCE Comercial.seq_NumeroOportunidad AS INT START WITH 1000 INCREMENT BY 1;
GO
CREATE SEQUENCE Comercial.seq_NumeroActividad   AS INT START WITH 5000 INCREMENT BY 1;
GO

/* ----------------------------------------------------------------------------
   4. OPORTUNIDADES (canal de ventas)
   ---------------------------------------------------------------------------- */
CREATE TABLE Comercial.Oportunidad (
    OportunidadID          INT IDENTITY(1,1) CONSTRAINT PK_Oportunidad PRIMARY KEY,
    NumeroOportunidad      INT           NOT NULL CONSTRAINT UQ_Oportunidad_Numero UNIQUE,  -- correlativo
    Nombre                 VARCHAR(150)  NOT NULL,
    TipoOportunidadID      INT           NOT NULL,
    ClienteID              INT           NOT NULL,
    ContactoNombre         VARCHAR(100)  NULL,
    ComercialID            INT           NOT NULL,   -- persona del area comercial (gestor) asignada
    AsistenteID            INT           NULL,        -- asistente comercial
    GerenteID              INT           NULL,        -- gerente comercial del area
    EstadoOportunidadID    INT           NOT NULL,    -- Abierto / Cerrado
    EtapaID                INT           NOT NULL,    -- etapa actual del canal
    PorcentajeAvance       DECIMAL(5,2)  NOT NULL,    -- % segun la etapa
    FechaInicio            DATE          NOT NULL,
    FechaCierre            DATE          NULL,
    CierrePlanificado      INT           NOT NULL CONSTRAINT DF_Op_CierrePlan DEFAULT (0),
    UnidadCierreID         INT           NOT NULL,
    FechaCierrePrevista    DATE          NULL,        -- = FechaInicio + CierrePlanificado (calculado al grabar)
    MontoPotencial         DECIMAL(14,2) NOT NULL CONSTRAINT DF_Op_MontoPot DEFAULT (0),
    MontoPonderado         DECIMAL(14,2) NOT NULL CONSTRAINT DF_Op_MontoPond DEFAULT (0),  -- = Potencial * % / 100
    ResultadoOportunidadID INT           NOT NULL,    -- Abierto / Ganado / Perdido
    ComentarioCierre       VARCHAR(500)  NULL,        -- requerido al ganar/perder
    FechaRegistro          DATETIME2(0)  NOT NULL CONSTRAINT DF_Op_FechaReg DEFAULT (SYSDATETIME()),
    CONSTRAINT FK_Op_Tipo      FOREIGN KEY (TipoOportunidadID)      REFERENCES Comercial.TipoOportunidad(TipoOportunidadID),
    CONSTRAINT FK_Op_Cliente   FOREIGN KEY (ClienteID)              REFERENCES Comercial.Cliente(ClienteID),
    CONSTRAINT FK_Op_Comercial FOREIGN KEY (ComercialID)           REFERENCES Comercial.Empleado(EmpleadoID),
    CONSTRAINT FK_Op_Asistente FOREIGN KEY (AsistenteID)           REFERENCES Comercial.Empleado(EmpleadoID),
    CONSTRAINT FK_Op_Gerente   FOREIGN KEY (GerenteID)             REFERENCES Comercial.Empleado(EmpleadoID),
    CONSTRAINT FK_Op_Estado    FOREIGN KEY (EstadoOportunidadID)   REFERENCES Comercial.EstadoOportunidad(EstadoOportunidadID),
    CONSTRAINT FK_Op_Etapa     FOREIGN KEY (EtapaID)               REFERENCES Comercial.Etapa(EtapaID),
    CONSTRAINT FK_Op_Unidad    FOREIGN KEY (UnidadCierreID)        REFERENCES Comercial.UnidadCierre(UnidadCierreID),
    CONSTRAINT FK_Op_Resultado FOREIGN KEY (ResultadoOportunidadID) REFERENCES Comercial.ResultadoOportunidad(ResultadoOportunidadID),
    CONSTRAINT CK_Op_Porcentaje CHECK (PorcentajeAvance >= 0 AND PorcentajeAvance <= 100),
    CONSTRAINT CK_Op_Montos     CHECK (MontoPotencial >= 0 AND MontoPonderado >= 0),
    CONSTRAINT CK_Op_Fechas     CHECK (FechaCierre IS NULL OR FechaCierre >= FechaInicio)
);
GO

-- Historial de cambios de etapa de una oportunidad (conserva trazabilidad).
CREATE TABLE Comercial.HistorialEtapa (
    HistorialEtapaID INT IDENTITY(1,1) CONSTRAINT PK_HistorialEtapa PRIMARY KEY,
    OportunidadID    INT           NOT NULL,
    EtapaAnteriorID  INT           NULL,
    EtapaNuevaID     INT           NOT NULL,
    PorcentajeNuevo  DECIMAL(5,2)  NOT NULL,
    FechaCambio      DATETIME2(0)  NOT NULL CONSTRAINT DF_Hist_Fecha   DEFAULT (SYSDATETIME()),
    Usuario          VARCHAR(128)  NOT NULL CONSTRAINT DF_Hist_Usuario DEFAULT (SUSER_SNAME()),
    CONSTRAINT FK_Hist_Op       FOREIGN KEY (OportunidadID)   REFERENCES Comercial.Oportunidad(OportunidadID),
    CONSTRAINT FK_Hist_EtapaAnt FOREIGN KEY (EtapaAnteriorID) REFERENCES Comercial.Etapa(EtapaID),
    CONSTRAINT FK_Hist_EtapaNue FOREIGN KEY (EtapaNuevaID)    REFERENCES Comercial.Etapa(EtapaID)
);
GO

/* ----------------------------------------------------------------------------
   5. ACTIVIDADES (supertipo) + subtipos Tarea/Reunion (especializacion 3FN)
   La Nota no requiere campos adicionales, por lo que no tiene tabla de subtipo.
   ---------------------------------------------------------------------------- */
CREATE TABLE Comercial.Actividad (
    ActividadID             INT IDENTITY(1,1) CONSTRAINT PK_Actividad PRIMARY KEY,
    NumeroActividad         INT          NOT NULL CONSTRAINT UQ_Actividad_Numero UNIQUE,
    ClienteID               INT          NOT NULL,
    ContactoNombre          VARCHAR(100) NULL,
    Telefono                VARCHAR(20)  NULL,
    TipoActividadID         INT          NOT NULL,
    AsuntoActividadID       INT          NULL,
    ResponsableID           INT          NOT NULL,   -- personal comercial responsable
    Fecha                   DATE         NOT NULL,
    HoraInicio              TIME(0)      NULL,
    HoraFinal               TIME(0)      NULL,
    DuracionMinutos         INT          NULL,
    PrioridadID             INT          NOT NULL,
    Comentario              VARCHAR(500) NULL,
    FinalizacionActividadID INT          NOT NULL,   -- Inactivo / Cerrado
    CONSTRAINT FK_Act_Cliente      FOREIGN KEY (ClienteID)               REFERENCES Comercial.Cliente(ClienteID),
    CONSTRAINT FK_Act_Tipo         FOREIGN KEY (TipoActividadID)         REFERENCES Comercial.TipoActividad(TipoActividadID),
    CONSTRAINT FK_Act_Asunto       FOREIGN KEY (AsuntoActividadID)       REFERENCES Comercial.AsuntoActividad(AsuntoActividadID),
    CONSTRAINT FK_Act_Responsable  FOREIGN KEY (ResponsableID)           REFERENCES Comercial.Empleado(EmpleadoID),
    CONSTRAINT FK_Act_Prioridad    FOREIGN KEY (PrioridadID)             REFERENCES Comercial.Prioridad(PrioridadID),
    CONSTRAINT FK_Act_Finalizacion FOREIGN KEY (FinalizacionActividadID) REFERENCES Comercial.FinalizacionActividad(FinalizacionActividadID),
    CONSTRAINT CK_Act_Duracion CHECK (DuracionMinutos IS NULL OR DuracionMinutos >= 0),
    CONSTRAINT CK_Act_Horas    CHECK (HoraInicio IS NULL OR HoraFinal IS NULL OR HoraFinal >= HoraInicio)
);
GO

-- Subtipo: campos adicionales cuando la actividad es una Tarea.
CREATE TABLE Comercial.ActividadTarea (
    ActividadID   INT NOT NULL CONSTRAINT PK_ActividadTarea PRIMARY KEY,
    EstadoTareaID INT NOT NULL,
    CONSTRAINT FK_ActTarea_Act    FOREIGN KEY (ActividadID)   REFERENCES Comercial.Actividad(ActividadID) ON DELETE CASCADE,
    CONSTRAINT FK_ActTarea_Estado FOREIGN KEY (EstadoTareaID) REFERENCES Comercial.EstadoTarea(EstadoTareaID)
);
GO

-- Subtipo: campos adicionales cuando la actividad es una Reunion.
CREATE TABLE Comercial.ActividadReunion (
    ActividadID     INT NOT NULL CONSTRAINT PK_ActividadReunion PRIMARY KEY,
    Calle           VARCHAR(120) NULL,
    Ciudad          VARCHAR(80)  NULL,
    Sala            VARCHAR(60)  NULL,
    EstadoReunionID INT NOT NULL,
    CONSTRAINT FK_ActReunion_Act    FOREIGN KEY (ActividadID)     REFERENCES Comercial.Actividad(ActividadID) ON DELETE CASCADE,
    CONSTRAINT FK_ActReunion_Estado FOREIGN KEY (EstadoReunionID) REFERENCES Comercial.EstadoReunion(EstadoReunionID)
);
GO

/* ----------------------------------------------------------------------------
   6. AUDITORIA (registro de cambios sobre tablas clave; la llenan los triggers)
   ---------------------------------------------------------------------------- */
CREATE TABLE Comercial.Auditoria (
    AuditoriaID   BIGINT IDENTITY(1,1) CONSTRAINT PK_Auditoria PRIMARY KEY,
    TablaAfectada VARCHAR(80)   NOT NULL,
    Operacion     VARCHAR(10)   NOT NULL CONSTRAINT CK_Auditoria_Op CHECK (Operacion IN ('INSERT','UPDATE','DELETE')),
    Usuario       VARCHAR(128)  NOT NULL CONSTRAINT DF_Auditoria_Usuario DEFAULT (SUSER_SNAME()),
    FechaHora     DATETIME2(3)  NOT NULL CONSTRAINT DF_Auditoria_Fecha   DEFAULT (SYSDATETIME()),
    ClavePrimaria VARCHAR(50)   NULL,
    DatosAntes    NVARCHAR(MAX) NULL,   -- estado previo (JSON)
    DatosDespues  NVARCHAR(MAX) NULL    -- estado posterior (JSON)
);
GO

PRINT 'Tablas y restricciones creadas correctamente.';
GO
