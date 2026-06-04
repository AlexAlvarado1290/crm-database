/* ============================================================================
   07_datawarehouse_esquema.sql
   Objetivo: Crear la base de datos "DW_Ventas" con esquema ESTRELLA:
     - Tabla de hechos: Hechos_Oportunidades.
     - Dimensiones: Dim_Cliente, Dim_Fecha, Dim_Gestor, Dim_Etapa, Dim_Estado.
   La carga se realiza con el SP de ETL (08_etl_stored_procedure.sql).
   ============================================================================ */

USE master;
GO

IF DB_ID('DW_Ventas') IS NOT NULL
BEGIN
    ALTER DATABASE DW_Ventas SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE DW_Ventas;
END
GO

CREATE DATABASE DW_Ventas;
GO

USE DW_Ventas;
GO

/* -------------------------- DIMENSIONES -------------------------------- */

-- Dim_Fecha: dimension de tiempo (una fila por dia).
CREATE TABLE dbo.Dim_Fecha (
    FechaKey   INT         NOT NULL CONSTRAINT PK_Dim_Fecha PRIMARY KEY,  -- formato AAAAMMDD
    Fecha      DATE        NOT NULL,
    Dia        INT         NOT NULL,
    Mes        INT         NOT NULL,
    NombreMes  VARCHAR(15) NOT NULL,
    Trimestre  INT         NOT NULL,
    Anio       INT         NOT NULL
);
GO

-- Dim_Cliente
CREATE TABLE dbo.Dim_Cliente (
    ClienteKey      INT IDENTITY(1,1) CONSTRAINT PK_Dim_Cliente PRIMARY KEY,
    ClienteID       INT          NOT NULL,   -- clave de negocio (origen)
    CodigoCliente   VARCHAR(15)  NOT NULL,
    NombreComercial VARCHAR(120) NOT NULL,
    Division        VARCHAR(30)  NOT NULL
);
GO

-- Dim_Gestor
CREATE TABLE dbo.Dim_Gestor (
    GestorKey   INT IDENTITY(1,1) CONSTRAINT PK_Dim_Gestor PRIMARY KEY,
    EmpleadoID  INT          NOT NULL,
    Codigo      VARCHAR(15)  NOT NULL,
    Nombre      VARCHAR(100) NOT NULL,
    Rol         VARCHAR(40)  NOT NULL
);
GO

-- Dim_Etapa
CREATE TABLE dbo.Dim_Etapa (
    EtapaKey   INT IDENTITY(1,1) CONSTRAINT PK_Dim_Etapa PRIMARY KEY,
    EtapaID    INT          NOT NULL,
    Nombre     VARCHAR(60)  NOT NULL,
    Porcentaje DECIMAL(5,2) NOT NULL
);
GO

-- Dim_Estado (estado/resultado de la oportunidad)
CREATE TABLE dbo.Dim_Estado (
    EstadoKey INT IDENTITY(1,1) CONSTRAINT PK_Dim_Estado PRIMARY KEY,
    Estado    VARCHAR(20) NOT NULL,   -- Abierto / Cerrado
    Resultado VARCHAR(20) NOT NULL    -- Abierto / Ganado / Perdido
);
GO

/* -------------------------- TABLA DE HECHOS ---------------------------- */

CREATE TABLE dbo.Hechos_Oportunidades (
    HechoID           BIGINT IDENTITY(1,1) CONSTRAINT PK_Hechos_Oportunidades PRIMARY KEY,
    -- Claves foraneas hacia las dimensiones (esquema estrella)
    FechaKey          INT NOT NULL,
    ClienteKey        INT NOT NULL,
    GestorKey         INT NOT NULL,
    EtapaKey          INT NOT NULL,
    EstadoKey         INT NOT NULL,
    -- Clave de negocio para trazabilidad
    NumeroOportunidad INT NOT NULL,
    -- Medidas (hechos)
    MontoPotencial    DECIMAL(14,2) NOT NULL,
    MontoPonderado    DECIMAL(14,2) NOT NULL,
    PorcentajeAvance  DECIMAL(5,2)  NOT NULL,
    ConteoOportunidad INT           NOT NULL CONSTRAINT DF_Hechos_Conteo DEFAULT (1),
    CONSTRAINT FK_Hechos_Fecha   FOREIGN KEY (FechaKey)   REFERENCES dbo.Dim_Fecha(FechaKey),
    CONSTRAINT FK_Hechos_Cliente FOREIGN KEY (ClienteKey) REFERENCES dbo.Dim_Cliente(ClienteKey),
    CONSTRAINT FK_Hechos_Gestor  FOREIGN KEY (GestorKey)  REFERENCES dbo.Dim_Gestor(GestorKey),
    CONSTRAINT FK_Hechos_Etapa   FOREIGN KEY (EtapaKey)   REFERENCES dbo.Dim_Etapa(EtapaKey),
    CONSTRAINT FK_Hechos_Estado  FOREIGN KEY (EstadoKey)  REFERENCES dbo.Dim_Estado(EstadoKey)
);
GO

-- Indices de apoyo a las consultas analiticas del DW.
CREATE NONCLUSTERED INDEX IX_Hechos_Fecha  ON dbo.Hechos_Oportunidades (FechaKey);
CREATE NONCLUSTERED INDEX IX_Hechos_Gestor ON dbo.Hechos_Oportunidades (GestorKey);
GO

/* ----------------- TABLA DE HECHOS AGREGADA (resumen) -----------------
   Hechos pre-agregados por mes y gestor. Es producto de la fase de
   TRANSFORMACION del ETL (agregaciones, conteos y la tasa de conversion
   calculada). Acelera los tableros gerenciales sin recorrer el detalle. */
CREATE TABLE dbo.Hechos_Resumen_MesGestor (
    ResumenID        BIGINT IDENTITY(1,1) CONSTRAINT PK_Hechos_Resumen PRIMARY KEY,
    Anio             INT          NOT NULL,
    Mes              INT          NOT NULL,
    NombreMes        VARCHAR(15)  NOT NULL,
    GestorKey        INT          NOT NULL,
    Gestor           VARCHAR(100) NOT NULL,
    NumOportunidades INT          NOT NULL,
    NumGanadas       INT          NOT NULL,
    NumPerdidas      INT          NOT NULL,
    NumAbiertas      INT          NOT NULL,
    TotalPotencial   DECIMAL(16,2) NOT NULL,
    TotalPonderado   DECIMAL(16,2) NOT NULL,
    TasaConversion   DECIMAL(5,2)  NOT NULL,   -- % ganadas sobre (ganadas+perdidas)
    CONSTRAINT FK_Resumen_Gestor FOREIGN KEY (GestorKey) REFERENCES dbo.Dim_Gestor(GestorKey)
);
GO

PRINT 'Data Warehouse "DW_Ventas" (esquema estrella) creado correctamente.';
GO
