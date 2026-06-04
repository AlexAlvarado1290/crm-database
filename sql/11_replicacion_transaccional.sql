/* ============================================================================
   11_replicacion_transaccional.sql
   Objetivo: ALTA DISPONIBILIDAD mediante REPLICACION TRANSACCIONAL de SQL Server
   (metodo del PDF "Replica de Base de Datos_HA"). Equivalente en T-SQL al
   asistente de SSMS. Replica la base "Innovacion" del servidor PRINCIPAL
   (publicador + distribuidor) hacia un servidor SECUNDARIO (suscriptor).

   IMPORTANTE - NO ejecutar en una sola instancia:
     - La replicacion necesita DOS instancias/servidores.
     - Configurar el Distribuidor es un cambio a NIVEL DE SERVIDOR.
     - Ejecutar SOLO cuando ya exista el segundo nodo (VM o segunda instancia).

   PRERREQUISITOS (ver docs/guia_replicacion.md):
     1. SQL Server Agent EN EJECUCION en el publicador.
     2. Carpeta compartida para las instantaneas (snapshot), accesible por
        ambos servidores. Ej: C:\ReplData  ->  recurso \\PRINCIPAL\ReplData
     3. Protocolo TCP/IP habilitado en ambas instancias.
     4. La base "Innovacion" ya creada y poblada (scripts 00..10).
     5. EDITAR los nombres de servidor marcados con <<< EDITAR >>>.
   ============================================================================ */

/* ###########################################################################
   PARTE A  -  EN EL SERVIDOR PRINCIPAL (Publicador + Distribuidor)
   ########################################################################### */

USE master;
GO

/* --- A.1 Configurar el DISTRIBUIDOR (el propio servidor principal) --------- */
-- Registra al servidor local como su propio distribuidor.
DECLARE @distribuidor sysname = @@SERVERNAME;
EXEC sp_adddistributor @distributor = @distribuidor, @password = N'';
GO

-- Crea la base de datos de distribucion y su carpeta de trabajo.
EXEC sp_adddistributiondb
     @database = N'distribution',
     @data_folder = N'C:\Program Files\Microsoft SQL Server\MSSQL16.MSSQLSERVER\MSSQL\Data',
     @log_folder  = N'C:\Program Files\Microsoft SQL Server\MSSQL16.MSSQLSERVER\MSSQL\Data',
     @security_mode = 1;
GO

-- Asocia al publicador (servidor principal) con el distribuidor y define la
-- carpeta COMPARTIDA de instantaneas (debe ser accesible por ambos servidores).
DECLARE @publicador sysname = @@SERVERNAME;
EXEC sp_adddistpublisher
     @publisher = @publicador,
     @distribution_db = N'distribution',
     @security_mode = 1,
     @working_directory = N'C:\ReplData';   -- <<< EDITAR: carpeta compartida de snapshots
GO

/* --- A.2 Habilitar la base "Innovacion" para publicacion ------------------- */
USE master;
GO
EXEC sp_replicationdboption
     @dbname = N'Innovacion',
     @optname = N'publish',
     @value = N'true';
GO

/* --- A.3 Crear la PUBLICACION transaccional -------------------------------- */
USE Innovacion;
GO
EXEC sp_addpublication
     @publication = N'Publicar_Innovacion',
     @description = N'Publicacion transaccional de la base Innovacion',
     @status = N'active',
     @repl_freq = N'continuous',          -- replicacion continua (transaccional)
     @independent_agent = N'true',
     @immediate_sync = N'true',
     @enabled_for_internet = N'false';
GO

-- Agente de instantanea de la publicacion.
EXEC sp_addpublication_snapshot
     @publication = N'Publicar_Innovacion',
     @frequency_type = 1,                 -- 1 = una sola vez (bajo demanda)
     @publisher_security_mode = 1;
GO

/* --- A.4 Agregar los ARTICULOS (todas las tablas del esquema Comercial) ----
   Se generan dinamicamente para no listar tabla por tabla. Todas tienen PK
   (requisito de la replicacion transaccional). */
USE Innovacion;
GO
DECLARE @tabla sysname;
DECLARE cur CURSOR FOR
    SELECT t.name
    FROM sys.tables t
    INNER JOIN sys.schemas s ON s.schema_id = t.schema_id
    WHERE s.name = N'Comercial'
    ORDER BY t.name;
OPEN cur;
FETCH NEXT FROM cur INTO @tabla;
WHILE @@FETCH_STATUS = 0
BEGIN
    EXEC sp_addarticle
         @publication = N'Publicar_Innovacion',
         @article = @tabla,
         @source_owner = N'Comercial',
         @source_object = @tabla,
         @destination_owner = N'Comercial',
         @type = N'logbased',
         @ins_cmd = N'CALL sp_MSins_Comercial' ,   -- comandos por defecto
         @del_cmd = N'CALL sp_MSdel_Comercial',
         @upd_cmd = N'SCALL sp_MSupd_Comercial';
    PRINT 'Articulo agregado: Comercial.' + @tabla;
    FETCH NEXT FROM cur INTO @tabla;
END
CLOSE cur;
DEALLOCATE cur;
GO

-- Generar la instantanea inicial (ejecuta el Snapshot Agent).
USE Innovacion;
GO
EXEC sp_startpublication_snapshot @publication = N'Publicar_Innovacion';
GO

PRINT 'PARTE A completada: publicacion creada en el servidor principal.';
GO


/* ###########################################################################
   PARTE B  -  CREAR LA SUSCRIPCION (apunta al servidor SECUNDARIO)
   Ejecutar tambien desde el servidor PRINCIPAL (suscripcion de tipo PUSH).
   El servidor secundario debe tener YA creada una base destino "Innovacion".
   ########################################################################### */

USE Innovacion;
GO

-- Registra la suscripcion hacia el servidor secundario.
EXEC sp_addsubscription
     @publication = N'Publicar_Innovacion',
     @subscriber = N'SERVIDOR_SECUNDARIO\INSTANCIA',   -- <<< EDITAR: nombre del 2do servidor/instancia
     @destination_db = N'Innovacion',
     @subscription_type = N'Push',
     @sync_type = N'automatic',
     @article = N'all',
     @update_mode = N'read only';
GO

-- Crea el Agente de Distribucion (lleva los cambios al suscriptor) en modo continuo.
EXEC sp_addpushsubscription_agent
     @publication = N'Publicar_Innovacion',
     @subscriber = N'SERVIDOR_SECUNDARIO\INSTANCIA',   -- <<< EDITAR
     @subscriber_db = N'Innovacion',
     @subscriber_security_mode = 1,
     @frequency_type = 64;                              -- 64 = iniciar y ejecutar continuamente
GO

PRINT 'PARTE B completada: suscripcion PUSH creada. Verifique el Replication Monitor.';
GO


/* ###########################################################################
   VALIDACION
   - Inserte un registro en el PRINCIPAL y verifiquelo en el SECUNDARIO:

       -- En el principal:
       EXEC Innovacion.Comercial.sp_Cliente_Crear
            'CL-REP', 'Cliente de prueba replicacion', NULL, NULL, NULL, NULL, NULL,
            (SELECT DivisionClienteID FROM Innovacion.Comercial.DivisionCliente WHERE Nombre='Cliente Final'),
            0;  -- (el ultimo parametro es el OUTPUT; usar una variable real)

       -- En el secundario (debe aparecer la fila replicada):
       SELECT * FROM Innovacion.Comercial.Cliente WHERE CodigoCliente = 'CL-REP';

   - Estado de los agentes:
       SELECT * FROM distribution.dbo.MSrepl_errors ORDER BY time DESC;   -- errores (vacio = OK)
   ########################################################################### */


/* ###########################################################################
   DESINSTALACION / LIMPIEZA (si necesita rehacer la replicacion)
   Ejecutar en el PRINCIPAL, en este orden:
   ###########################################################################

   USE Innovacion;
   EXEC sp_dropsubscription @publication=N'Publicar_Innovacion', @article=N'all',
        @subscriber=N'SERVIDOR_SECUNDARIO\INSTANCIA';        -- <<< EDITAR
   EXEC sp_droppublication @publication=N'Publicar_Innovacion';
   USE master;
   EXEC sp_replicationdboption @dbname=N'Innovacion', @optname=N'publish', @value=N'false';
   EXEC sp_dropdistpublisher @publisher=@@SERVERNAME;
   EXEC sp_dropdistributiondb @database=N'distribution';
   EXEC sp_dropdistributor @no_checks=1;
   GO
*/
