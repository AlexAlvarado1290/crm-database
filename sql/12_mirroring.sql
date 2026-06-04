/* ============================================================================
   12_mirroring.sql
   Objetivo: ALTA DISPONIBILIDAD por DATABASE MIRRORING (espejo) de la base
   "Innovacion", siguiendo el metodo del PDF del curso
   ("Mirroring de Base de Datos SQL Server_BD2").

   ROLES:
     - INSTANCIA PRINCIPAL (Principal): contiene la base activa "Innovacion".
       Endpoint de mirroring en el puerto 7022.
     - INSTANCIA ESPEJO (Mirror): recibe una copia sincronizada de "Innovacion".
       Endpoint de mirroring en el puerto 7023.

   REQUISITOS:
     - DOS instancias de SQL Server. Pueden ser:
         * Dos instancias con NOMBRE en la MISMA PC (ej. MSSQLSERVER y SQL2022B).
           Funciona porque cada endpoint usa un PUERTO distinto (7022 y 7023).
           NO se necesita una VM.
         * O dos servidores/VMs distintos (como en el PDF).
     - Protocolos TCP/IP y Named Pipes habilitados en ambas (SQL Config Manager).
     - Puertos 7022 y 7023 abiertos en el Firewall (reglas de entrada y salida).
     - La base "Innovacion" en modelo de recuperacion FULL (ya lo deja el script 00).

   ESTE SCRIPT NO SE EJECUTA EN LA CORRIDA NORMAL 00..10.
   Se corre por SECCIONES, conectando a la instancia que indica cada PASO.
   Edita los valores marcados con <<< EDITAR >>> antes de ejecutar.

   GUIA PASO A PASO (entorno + firewall + validacion): docs/guia_mirroring.md
   ============================================================================ */


/* ============================================================================
   VALORES A EDITAR (ajusta a tu entorno antes de empezar)
   ----------------------------------------------------------------------------
   - Nombre de red del servidor PRINCIPAL: lo obtienes en el principal con
       SELECT @@SERVERNAME;            -- nombre de la instancia
       SELECT SERVERPROPERTY('MachineName');  -- nombre de la maquina
   - Nombre de red del servidor ESPEJO: igual, ejecutado en el espejo.

   En estos comandos usaras direcciones TCP del tipo:  TCP://<servidor>:<puerto>
     * Principal escucha en 7022, Espejo escucha en 7023.
     * Si AMBAS instancias estan en la MISMA PC, <servidor> es el mismo nombre
       de maquina en los dos casos y solo cambia el puerto.

   Ejemplos (reemplaza por los tuyos):
     Principal : PC-ALEX            (instancia por defecto, puerto endpoint 7022)
     Espejo    : PC-ALEX\SQL2022B   (instancia con nombre, puerto endpoint 7023)
     Direccion del principal : TCP://PC-ALEX:7022
     Direccion del espejo    : TCP://PC-ALEX:7023
   ============================================================================ */


/* ############################################################################
   PARTE A - EN LA INSTANCIA PRINCIPAL
   Conectate en SSMS a la instancia PRINCIPAL y ejecuta esta parte.
   ############################################################################ */

USE master;
GO

-- A.1  Crear el ENDPOINT de mirroring del principal en el puerto 7022.
--      ROLE = PARTNER porque participara como socio (principal o espejo) del espejeo.
IF NOT EXISTS (SELECT 1 FROM sys.database_mirroring_endpoints WHERE name = 'Endpoint_Mirroring')
BEGIN
    CREATE ENDPOINT Endpoint_Mirroring
        STATE = STARTED
        AS TCP (LISTENER_PORT = 7022, LISTENER_IP = ALL)
        FOR DATABASE_MIRRORING (ROLE = PARTNER, ENCRYPTION = REQUIRED);
END
GO

-- A.2  Verificar que el endpoint quedo creado e iniciado.
SELECT name, state_desc, role_desc, port
FROM sys.database_mirroring_endpoints e
JOIN sys.tcp_endpoints t ON t.endpoint_id = e.endpoint_id;
GO

-- A.3  Dar acceso al endpoint a la cuenta de servicio de la instancia ESPEJO.
--      Como cada instancia corre con su propia cuenta de servicio virtual,
--      hay que crear un login para la cuenta del socio y darle CONNECT.
--      <<< EDITAR >>> ajusta el nombre de la cuenta del servicio del ESPEJO
--      (para una instancia con nombre es 'NT SERVICE\MSSQL$<NOMBRE_INSTANCIA>').
IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = 'NT SERVICE\MSSQL$SQL2022B')
    CREATE LOGIN [NT SERVICE\MSSQL$SQL2022B] FROM WINDOWS;
GO
GRANT CONNECT ON ENDPOINT::Endpoint_Mirroring TO [NT SERVICE\MSSQL$SQL2022B];
GO

-- A.4  Respaldo COMPLETO (.bak) y de LOG (.trn) de la base a espejear.
--      Estos archivos se restauran luego en el ESPEJO con NORECOVERY.
--      Asegurate de que exista la carpeta:  New-Item -ItemType Directory -Force C:\Backups\Innovacion
BACKUP DATABASE Innovacion
    TO DISK = 'C:\Backups\Innovacion\Innovacion_Mirror_FULL.bak'
    WITH INIT, FORMAT, NAME = 'Innovacion - FULL para Mirroring', STATS = 10;
GO

BACKUP LOG Innovacion
    TO DISK = 'C:\Backups\Innovacion\Innovacion_Mirror_LOG.trn'
    WITH INIT, NAME = 'Innovacion - LOG para Mirroring', STATS = 10;
GO

-- A.5  Validar en Windows que el puerto 7022 esta escuchando (en CMD/PowerShell):
--          netstat -ano | findstr 7022
--      Copia ambos archivos (.bak y .trn) a una ruta accesible por el ESPEJO
--      (carpeta compartida, USB o ruta UNC).


/* ############################################################################
   PARTE B - EN LA INSTANCIA ESPEJO
   Conectate en SSMS a la instancia ESPEJO y ejecuta esta parte.
   ############################################################################ */

USE master;
GO

-- B.1  Crear el ENDPOINT de mirroring del espejo en el puerto 7023.
IF NOT EXISTS (SELECT 1 FROM sys.database_mirroring_endpoints WHERE name = 'Endpoint_Mirroring')
BEGIN
    CREATE ENDPOINT Endpoint_Mirroring
        STATE = STARTED
        AS TCP (LISTENER_PORT = 7023, LISTENER_IP = ALL)
        FOR DATABASE_MIRRORING (ROLE = PARTNER, ENCRYPTION = REQUIRED);
END
GO

-- B.2  Verificar el endpoint del espejo.
SELECT name, state_desc, role_desc, port
FROM sys.database_mirroring_endpoints e
JOIN sys.tcp_endpoints t ON t.endpoint_id = e.endpoint_id;
GO

-- B.2b Dar acceso al endpoint a la cuenta de servicio de la instancia PRINCIPAL.
IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = 'NT SERVICE\MSSQLSERVER')
    CREATE LOGIN [NT SERVICE\MSSQLSERVER] FROM WINDOWS;
GO
GRANT CONNECT ON ENDPOINT::Endpoint_Mirroring TO [NT SERVICE\MSSQLSERVER];
GO

-- B.3  Restaurar el FULL en el espejo dejando la base en NORECOVERY.
--      IMPORTANTE: si el espejo es OTRA INSTANCIA EN LA MISMA PC, las clausulas
--      MOVE son OBLIGATORIAS: los archivos del principal estan en uso, asi que
--      hay que reubicar los del espejo a la carpeta DATA de la instancia espejo.
--      <<< EDITAR >>> ajusta la ruta DATA del espejo (MSSQL16.<NOMBRE_INSTANCIA>).
RESTORE DATABASE Innovacion
    FROM DISK = 'C:\Backups\Innovacion\Innovacion_Mirror_FULL.bak'
    WITH NORECOVERY, REPLACE, STATS = 10,
    MOVE 'Innovacion'     TO 'C:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022B\MSSQL\DATA\Innovacion.mdf',
    MOVE 'Innovacion_log' TO 'C:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022B\MSSQL\DATA\Innovacion_log.ldf';
GO

-- B.4  Restaurar el LOG en el espejo, tambien con NORECOVERY.
--      La base queda en estado "Restoring..." lista para asociarse al principal.
RESTORE LOG Innovacion
    FROM DISK = 'C:\Backups\Innovacion\Innovacion_Mirror_LOG.trn'
    WITH NORECOVERY, STATS = 10;
GO

-- B.5  Asociar el espejo a su socio PRINCIPAL.
--      La direccion apunta al ENDPOINT del PRINCIPAL (puerto 7022).
--      <<< EDITAR >>> reemplaza PC-ALEX por el nombre de tu maquina/servidor principal.
ALTER DATABASE Innovacion
    SET PARTNER = 'TCP://ALEX:7022';   -- <<< EDITAR: nombre de tu servidor principal : 7022
GO


/* ############################################################################
   PARTE C - DE NUEVO EN LA INSTANCIA PRINCIPAL
   Conectate en SSMS a la instancia PRINCIPAL y ejecuta esta parte.
   Debe hacerse DESPUES de la PARTE B.
   ############################################################################ */

USE master;
GO

-- C.1  Asociar el principal a su socio ESPEJO.
--      La direccion apunta al ENDPOINT del ESPEJO (puerto 7023).
--      <<< EDITAR >>> reemplaza PC-ALEX por el nombre de tu maquina/servidor espejo.
ALTER DATABASE Innovacion
    SET PARTNER = 'TCP://ALEX:7023';   -- <<< EDITAR: nombre de tu servidor espejo : 7023
GO

-- C.2  (Opcional) Forzar modo de ALTA SEGURIDAD SIN testigo (sincrono, sin
--      failover automatico). Es el modo por defecto en Developer/Enterprise.
ALTER DATABASE Innovacion SET PARTNER SAFETY FULL;
GO


/* ############################################################################
   VALIDACION (ejecutar en CUALQUIERA de las dos instancias)
   El espejeo debe quedar SYNCHRONIZED. En el principal Role=PRINCIPAL y en el
   espejo Role=MIRROR. Consulta tomada del PDF del curso.
   ############################################################################ */

SELECT
    db.name                          AS DatabaseName,
    db.state_desc                    AS DatabaseState,
    dm.mirroring_role_desc           AS Role,           -- PRINCIPAL / MIRROR
    dm.mirroring_state_desc          AS MirrorState,     -- SYNCHRONIZED / SYNCHRONIZING
    dm.mirroring_safety_level_desc   AS SafetyLevel,     -- FULL (alta seguridad)
    dm.mirroring_partner_name        AS PartnerServer,
    dm.mirroring_partner_instance    AS PartnerInstance,
    dm.mirroring_witness_name        AS WitnessServer
FROM sys.database_mirroring dm
INNER JOIN sys.databases db ON dm.database_id = db.database_id
WHERE dm.mirroring_role_desc IS NOT NULL;
GO


/* ############################################################################
   DEMOSTRACION DE FAILOVER (conmutacion manual)
   Ejecutar en el PRINCIPAL: el rol de principal pasa al espejo. Util para el
   video: muestra como el servicio sigue disponible en el otro servidor.
   ############################################################################ */

-- ALTER DATABASE Innovacion SET PARTNER FAILOVER;
-- GO


/* ############################################################################
   QUITAR EL MIRRORING (si necesitas rehacer la configuracion)
   Ejecutar en el PRINCIPAL. Luego, en el espejo, RESTORE WITH RECOVERY si
   quieres dejar esa copia usable de forma independiente.
   ############################################################################ */

-- ALTER DATABASE Innovacion SET PARTNER OFF;
-- GO
-- (en el espejo)  RESTORE DATABASE Innovacion WITH RECOVERY;
-- GO

PRINT 'Script de mirroring listo. Ejecutar por PARTES (A en principal, B en espejo, C en principal).';
GO
