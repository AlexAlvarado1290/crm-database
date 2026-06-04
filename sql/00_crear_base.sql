/* ============================================================================
   00_crear_base.sql
   Proyecto Final - Base de Datos II - Innovacion, S.A.
   Objetivo: Crear (o recrear) la base de datos transaccional "Innovacion".
   Se ejecuta primero. Deja la base lista para crear esquemas y objetos.
   Instancia: SQL Server Developer Edition (Windows + SSMS).
   ============================================================================ */

USE master;
GO

-- Si la base ya existe se elimina para poder ejecutar el proyecto desde cero
-- en una instancia limpia (idempotencia de la demostracion).
IF DB_ID('Innovacion') IS NOT NULL
BEGIN
    ALTER DATABASE Innovacion SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE Innovacion;
END
GO

-- Creacion de la base de datos transaccional (OLTP).
CREATE DATABASE Innovacion;
GO

-- Modelo de recuperacion COMPLETO: necesario para poder respaldar el log
-- de transacciones (ver 09_backup_restore.sql) y soportar el modelo ACID
-- con recuperacion punto-en-el-tiempo.
ALTER DATABASE Innovacion SET RECOVERY FULL;
GO

PRINT 'Base de datos "Innovacion" creada correctamente.';
GO
