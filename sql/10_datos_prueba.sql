/* ============================================================================
   10_datos_prueba.sql
   Objetivo: Cargar datos realistas y coherentes para demostrar informes, ETL
   y triggers. Se usan los stored procedures (no INSERT directos) para que se
   ejerciten las validaciones de negocio, los correlativos y los triggers.
   Incluye el ejemplo de Sandra Aroche del enunciado (montos 60,000 / 27,000 /
   30,357.14 y sus etapas).
   ============================================================================ */

USE Innovacion;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET NOCOUNT ON;

/* ----------------------- IDs de catalogos (por nombre) ----------------------- */
DECLARE @rolGestor    INT = (SELECT RolEmpleadoID FROM Comercial.RolEmpleado WHERE Nombre = 'Gestor Comercial');
DECLARE @rolAsistente INT = (SELECT RolEmpleadoID FROM Comercial.RolEmpleado WHERE Nombre = 'Asistente Comercial');
DECLARE @rolGerente   INT = (SELECT RolEmpleadoID FROM Comercial.RolEmpleado WHERE Nombre = 'Gerente Comercial');

DECLARE @divFinal     INT = (SELECT DivisionClienteID FROM Comercial.DivisionCliente WHERE Nombre = 'Cliente Final');
DECLARE @divPotencial INT = (SELECT DivisionClienteID FROM Comercial.DivisionCliente WHERE Nombre = 'Cliente Potencial');

DECLARE @tipoVenta    INT = (SELECT TipoOportunidadID FROM Comercial.TipoOportunidad WHERE Nombre = 'Venta');
DECLARE @tipoCompra   INT = (SELECT TipoOportunidadID FROM Comercial.TipoOportunidad WHERE Nombre = 'Compra');
DECLARE @unidadDias   INT = (SELECT UnidadCierreID FROM Comercial.UnidadCierre WHERE Nombre = 'Dias');

DECLARE @etTomaDec    INT = (SELECT EtapaID FROM Comercial.Etapa WHERE Nombre = 'Toma de Decision');
DECLARE @etAnalisis   INT = (SELECT EtapaID FROM Comercial.Etapa WHERE Nombre = 'Analisis de Proyecto');
DECLARE @etPresent    INT = (SELECT EtapaID FROM Comercial.Etapa WHERE Nombre = 'Presentacion de Cotizacion');
DECLARE @etValidacion INT = (SELECT EtapaID FROM Comercial.Etapa WHERE Nombre = 'Validacion de Cotizacion');
DECLARE @etAcuerdo    INT = (SELECT EtapaID FROM Comercial.Etapa WHERE Nombre = 'Acuerdo de Cierre');

/* ----------------------------- EMPLEADOS ----------------------------- */
DECLARE @empSandra INT, @empMaria INT, @empJulio INT, @empCarlos INT;

EXEC Comercial.sp_Empleado_Crear 'EMP-001', 'Sandra Aroche', @rolGestor,    'sandra.aroche@innovacion.com', @empSandra OUTPUT;
EXEC Comercial.sp_Empleado_Crear 'EMP-002', 'Maria Lopez',   @rolAsistente, 'maria.lopez@innovacion.com',   @empMaria  OUTPUT;
EXEC Comercial.sp_Empleado_Crear 'EMP-003', 'Julio Gomez',   @rolGerente,   'julio.gomez@innovacion.com',   @empJulio  OUTPUT;
EXEC Comercial.sp_Empleado_Crear 'EMP-004', 'Carlos Mendez', @rolGestor,    'carlos.mendez@innovacion.com', @empCarlos OUTPUT;

/* ------------------------------ CLIENTES ----------------------------- */
DECLARE @cliSol INT, @cliAndina INT, @cliTecno INT;

EXEC Comercial.sp_Cliente_Crear 'CL-001', 'Distribuidora El Sol, S.A.', 'Zona 4, Ciudad de Guatemala', '2222-1100', '5555-1100', 'compras@elsol.com',    'Luis Perez',   @divFinal,     @cliSol    OUTPUT;
EXEC Comercial.sp_Cliente_Crear 'CL-002', 'Corporacion Andina',          'Zona 10, Ciudad de Guatemala','2222-2200', '5555-2200', 'info@andina.com',      'Ana Castillo', @divPotencial, @cliAndina OUTPUT;
EXEC Comercial.sp_Cliente_Crear 'CL-003', 'Tecno Soluciones',            'Zona 9, Ciudad de Guatemala', '2222-3300', '5555-3300', 'ventas@tecnosol.com',  'Jorge Ramos',  @divPotencial, @cliTecno   OUTPUT;

/* --------------------------- OPORTUNIDADES --------------------------- */
DECLARE @op1 INT, @op2 INT, @op3 INT, @op4 INT, @op5 INT;

-- Ejemplo Sandra Aroche 1: monto potencial 60,000 (etapa Presentacion de Cotizacion 80%)
EXEC Comercial.sp_Oportunidad_Crear
     'Venta de equipo - El Sol', @tipoVenta, @cliSol, 'Luis Perez',
     @empSandra, @empMaria, @empJulio, @etPresent, '2025-06-04', 20, @unidadDias, 60000.00, @op1 OUTPUT;

-- Ejemplo Sandra Aroche 2: monto potencial 27,000 (etapa Presentacion de Cotizacion 80%)
EXEC Comercial.sp_Oportunidad_Crear
     'Venta de consumibles - El Sol', @tipoVenta, @cliSol, 'Luis Perez',
     @empSandra, @empMaria, @empJulio, @etPresent, '2025-06-07', 15, @unidadDias, 27000.00, @op2 OUTPUT;

-- Ejemplo Sandra Aroche 3: monto potencial 30,357.14, inicia en Validacion (95%)
EXEC Comercial.sp_Oportunidad_Crear
     'Pedido de cliente - Andina', @tipoVenta, @cliAndina, 'Ana Castillo',
     @empSandra, @empMaria, @empJulio, @etValidacion, '2025-06-09', 18, @unidadDias, 30357.14, @op3 OUTPUT;

-- Avanzar la op3 a Acuerdo de Cierre (100%): el trigger recalcula % y monto ponderado
EXEC Comercial.sp_Oportunidad_CambiarEtapa @op3, @etAcuerdo;

-- Cerrar la op3 como GANADA (valida 100% + comentario obligatorio)
EXEC Comercial.sp_Oportunidad_Cerrar @op3, 'Ganado',
     'El cliente aprobo la propuesta y se firmo el pedido.', '2025-06-27';

-- Oportunidad de Carlos: COMPRA de insumos, en Analisis de Proyecto (50%), abierta
EXEC Comercial.sp_Oportunidad_Crear
     'Compra de insumos - Tecno', @tipoCompra, @cliTecno, 'Jorge Ramos',
     @empCarlos, NULL, @empJulio, @etAnalisis, '2025-06-10', 30, @unidadDias, 45000.00, @op4 OUTPUT;

-- Oportunidad de Carlos que se PIERDE: avanza hasta Acuerdo de Cierre y se cierra Perdida
EXEC Comercial.sp_Oportunidad_Crear
     'Venta de servicio - Tecno', @tipoVenta, @cliTecno, 'Jorge Ramos',
     @empCarlos, NULL, @empJulio, @etTomaDec, '2025-06-05', 25, @unidadDias, 15000.00, @op5 OUTPUT;

EXEC Comercial.sp_Oportunidad_CambiarEtapa @op5, @etAcuerdo;
EXEC Comercial.sp_Oportunidad_Cerrar @op5, 'Perdido',
     'El cliente eligio a un competidor por precio.', '2025-06-20';

/* ----------------------------- ACTIVIDADES --------------------------- */
DECLARE @priNormal INT = (SELECT PrioridadID FROM Comercial.Prioridad WHERE Nombre = 'Normal');
DECLARE @priAlto   INT = (SELECT PrioridadID FROM Comercial.Prioridad WHERE Nombre = 'Alto');

DECLARE @tipoLlamada INT = (SELECT TipoActividadID FROM Comercial.TipoActividad WHERE Nombre = 'Llamada telefonica');
DECLARE @tipoReunion INT = (SELECT TipoActividadID FROM Comercial.TipoActividad WHERE Nombre = 'Reunion');
DECLARE @tipoTarea   INT = (SELECT TipoActividadID FROM Comercial.TipoActividad WHERE Nombre = 'Tarea');
DECLARE @tipoNota    INT = (SELECT TipoActividadID FROM Comercial.TipoActividad WHERE Nombre = 'Nota');

DECLARE @asAgendar  INT = (SELECT AsuntoActividadID FROM Comercial.AsuntoActividad WHERE Nombre = 'Agendar Visita');
DECLARE @asVisita   INT = (SELECT AsuntoActividadID FROM Comercial.AsuntoActividad WHERE Nombre = 'Visita a Cliente');
DECLARE @asProyecto INT = (SELECT AsuntoActividadID FROM Comercial.AsuntoActividad WHERE Nombre = 'Proyecto Nuevo');
DECLARE @asReclamo  INT = (SELECT AsuntoActividadID FROM Comercial.AsuntoActividad WHERE Nombre = 'Reclamo de Cliente');

DECLARE @finInactivo INT = (SELECT FinalizacionActividadID FROM Comercial.FinalizacionActividad WHERE Nombre = 'Inactivo');
DECLARE @finCerrado  INT = (SELECT FinalizacionActividadID FROM Comercial.FinalizacionActividad WHERE Nombre = 'Cerrado');

DECLARE @etTareaProc INT = (SELECT EstadoTareaID   FROM Comercial.EstadoTarea   WHERE Nombre = 'En proceso');
DECLARE @etReunProc  INT = (SELECT EstadoReunionID FROM Comercial.EstadoReunion WHERE Nombre = 'En proceso');

DECLARE @act1 INT, @act2 INT, @act3 INT, @act4 INT;

-- Llamada telefonica (Sandra / El Sol)
EXEC Comercial.sp_Actividad_Crear
     @ClienteID = @cliSol, @ContactoNombre = 'Luis Perez', @Telefono = '2222-1100',
     @TipoActividadID = @tipoLlamada, @AsuntoActividadID = @asAgendar, @ResponsableID = @empSandra,
     @Fecha = '2025-06-03', @HoraInicio = '09:00', @HoraFinal = '09:20', @DuracionMinutos = 20,
     @PrioridadID = @priNormal, @Comentario = 'Confirmar agenda de visita', @FinalizacionActividadID = @finCerrado,
     @ActividadID = @act1 OUTPUT;

-- Reunion (Sandra / Andina) - subtipo con calle/ciudad/sala/estado
EXEC Comercial.sp_Actividad_Crear
     @ClienteID = @cliAndina, @ContactoNombre = 'Ana Castillo', @Telefono = '2222-2200',
     @TipoActividadID = @tipoReunion, @AsuntoActividadID = @asVisita, @ResponsableID = @empSandra,
     @Fecha = '2025-06-09', @HoraInicio = '14:00', @HoraFinal = '15:00', @DuracionMinutos = 60,
     @PrioridadID = @priAlto, @Comentario = 'Presentacion de propuesta', @FinalizacionActividadID = @finInactivo,
     @Calle = 'Avenida Reforma 12-45', @Ciudad = 'Guatemala', @Sala = 'Sala A', @EstadoReunionID = @etReunProc,
     @ActividadID = @act2 OUTPUT;

-- Tarea (Carlos / Tecno) - subtipo con estado de tarea
EXEC Comercial.sp_Actividad_Crear
     @ClienteID = @cliTecno, @ContactoNombre = 'Jorge Ramos', @Telefono = '2222-3300',
     @TipoActividadID = @tipoTarea, @AsuntoActividadID = @asProyecto, @ResponsableID = @empCarlos,
     @Fecha = '2025-06-10', @DuracionMinutos = 120,
     @PrioridadID = @priNormal, @Comentario = 'Preparar analisis de requerimientos', @FinalizacionActividadID = @finInactivo,
     @EstadoTareaID = @etTareaProc,
     @ActividadID = @act3 OUTPUT;

-- Nota (Sandra / El Sol) - solo fecha, hora, prioridad
EXEC Comercial.sp_Actividad_Crear
     @ClienteID = @cliSol, @ContactoNombre = 'Luis Perez',
     @TipoActividadID = @tipoNota, @AsuntoActividadID = @asReclamo, @ResponsableID = @empSandra,
     @Fecha = '2025-06-11', @HoraInicio = '11:30',
     @PrioridadID = @priAlto, @Comentario = 'Cliente reporta retraso en entrega', @FinalizacionActividadID = @finInactivo,
     @ActividadID = @act4 OUTPUT;

PRINT 'Datos de prueba cargados correctamente.';
GO

-- Verificacion rapida del resultado
SELECT NumeroOportunidad, Nombre, Gestor, Etapa, PorcentajeAvance, MontoPotencial, MontoPonderado, Estado, Resultado
FROM Comercial.vw_OportunidadDetalle
ORDER BY NumeroOportunidad;
GO
