/* ============================================================================
   09_backup_restore.sql
   Objetivo: Estrategia de ALTA DISPONIBILIDAD / RECUPERACION mediante respaldos.
   Incluye BACKUP completo (FULL), diferencial (DIFFERENTIAL) y de log (LOG),
   ademas de los RESTORE correspondientes.

   NOTA: No se configura Always On (requiere una segunda instancia). Always On /
   Log Shipping serian el siguiente nivel de alta disponibilidad si se dispone
   de una segunda instancia (ver docs/estrategia_alta_disponibilidad.md).

   REQUISITO PREVIO: crear la carpeta de respaldos en disco. Desde PowerShell:
       New-Item -ItemType Directory -Force C:\Backups\Innovacion
   La base "Innovacion" debe estar en modelo de recuperacion FULL (ver 00).
   ============================================================================ */

USE master;
GO

/* ------------------------- 1. BACKUP COMPLETO ------------------------- */
-- Respaldo base sobre el que se aplican diferenciales y logs.
BACKUP DATABASE Innovacion
    TO DISK = 'C:\Backups\Innovacion\Innovacion_FULL.bak'
    WITH INIT, NAME = 'Innovacion - Backup Completo', STATS = 10;
GO

/* ------------------------- 2. BACKUP DIFERENCIAL ---------------------- */
-- Captura solo los cambios desde el ultimo backup completo (mas rapido/liviano).
BACKUP DATABASE Innovacion
    TO DISK = 'C:\Backups\Innovacion\Innovacion_DIFF.bak'
    WITH DIFFERENTIAL, INIT, NAME = 'Innovacion - Backup Diferencial', STATS = 10;
GO

/* ------------------------- 3. BACKUP DE LOG --------------------------- */
-- Permite recuperacion punto-en-el-tiempo. Requiere modelo FULL.
BACKUP LOG Innovacion
    TO DISK = 'C:\Backups\Innovacion\Innovacion_LOG.trn'
    WITH INIT, NAME = 'Innovacion - Backup de Log', STATS = 10;
GO

PRINT 'Respaldos (FULL + DIFF + LOG) generados correctamente.';
GO

/* ============================================================================
   PROCEDIMIENTO DE RESTAURACION (RESTORE)
   ---------------------------------------------------------------------------
   Ejecutar SOLO en caso de recuperacion. El orden es:
     1) RESTORE FULL  ... WITH NORECOVERY
     2) RESTORE DIFF  ... WITH NORECOVERY   (el ultimo diferencial)
     3) RESTORE LOG   ... WITH RECOVERY     (o STOPAT para punto-en-el-tiempo)

   Las lineas estan comentadas para no sobreescribir la base en la demo.
   ============================================================================ */

/*
-- Cerrar conexiones activas para poder restaurar.
ALTER DATABASE Innovacion SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
GO

-- 1) Restaurar el backup completo (sin recuperar todavia).
RESTORE DATABASE Innovacion
    FROM DISK = 'C:\Backups\Innovacion\Innovacion_FULL.bak'
    WITH NORECOVERY, REPLACE, STATS = 10;
GO

-- 2) Restaurar el ultimo diferencial (sin recuperar todavia).
RESTORE DATABASE Innovacion
    FROM DISK = 'C:\Backups\Innovacion\Innovacion_DIFF.bak'
    WITH NORECOVERY, STATS = 10;
GO

-- 3) Restaurar el log y recuperar la base (deja la base disponible).
RESTORE LOG Innovacion
    FROM DISK = 'C:\Backups\Innovacion\Innovacion_LOG.trn'
    WITH RECOVERY, STATS = 10;
GO

-- Recuperacion punto-en-el-tiempo (opcional): usar STOPAT en el paso 3.
-- RESTORE LOG Innovacion
--     FROM DISK = 'C:\Backups\Innovacion\Innovacion_LOG.trn'
--     WITH RECOVERY, STOPAT = '2026-06-02T14:30:00';
-- GO

ALTER DATABASE Innovacion SET MULTI_USER;
GO
*/
