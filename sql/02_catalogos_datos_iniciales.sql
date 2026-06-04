/* ============================================================================
   02_catalogos_datos_iniciales.sql
   Objetivo: Poblar las tablas catalogo con sus valores fijos (enumerados).
   Estos datos son requeridos por las FK de las tablas maestras y de negocio.
   Nota: los nombres de unidades se guardan sin acentos (Dias) porque se
   comparan en CASE dentro de los stored procedures.
   ============================================================================ */

USE Innovacion;
GO

-- Division del cliente
INSERT INTO Comercial.DivisionCliente (Nombre) VALUES
    ('Cliente Potencial'), ('Cliente Final');
GO

-- Tipo de oportunidad
INSERT INTO Comercial.TipoOportunidad (Nombre) VALUES
    ('Venta'), ('Compra');
GO

-- Estado de la oportunidad
INSERT INTO Comercial.EstadoOportunidad (Nombre) VALUES
    ('Abierto'), ('Cerrado');
GO

-- Resultado de la oportunidad
INSERT INTO Comercial.ResultadoOportunidad (Nombre) VALUES
    ('Abierto'), ('Ganado'), ('Perdido');
GO

-- Etapas del canal de ventas con su porcentaje (catalogo del enunciado, punto 4)
INSERT INTO Comercial.Etapa (Nombre, Porcentaje, Orden) VALUES
    ('Toma de Decision',           20.00, 1),
    ('Proceso Toma de Decision',   30.00, 2),
    ('Analisis de Proyecto',       50.00, 3),
    ('Presentacion de Cotizacion', 80.00, 4),
    ('Validacion de Cotizacion',   95.00, 5),
    ('Acuerdo de Cierre',         100.00, 6);
GO

-- Unidad de cierre planificado
INSERT INTO Comercial.UnidadCierre (Nombre) VALUES
    ('Dias'), ('Semanas'), ('Meses');
GO

-- Roles del personal comercial
INSERT INTO Comercial.RolEmpleado (Nombre) VALUES
    ('Gestor Comercial'), ('Asistente Comercial'), ('Gerente Comercial');
GO

-- Tipo de actividad
INSERT INTO Comercial.TipoActividad (Nombre) VALUES
    ('Llamada telefonica'), ('Reunion'), ('Tarea'), ('Nota');
GO

-- Asunto de la actividad
INSERT INTO Comercial.AsuntoActividad (Nombre) VALUES
    ('Agendar Visita'), ('Proyecto Nuevo'), ('Visita a Cliente'), ('Reclamo de Cliente');
GO

-- Prioridad
INSERT INTO Comercial.Prioridad (Nombre) VALUES
    ('Normal'), ('Alto'), ('Bajo');
GO

-- Estado de Tarea
INSERT INTO Comercial.EstadoTarea (Nombre) VALUES
    ('En proceso'), ('En espera'), ('Concluido'), ('No iniciado');
GO

-- Estado de Reunion
INSERT INTO Comercial.EstadoReunion (Nombre) VALUES
    ('En proceso'), ('En espera'), ('Concluido'), ('No concluido');
GO

-- Finalizacion de la actividad
INSERT INTO Comercial.FinalizacionActividad (Nombre) VALUES
    ('Inactivo'), ('Cerrado');
GO

PRINT 'Catalogos cargados correctamente.';
GO
