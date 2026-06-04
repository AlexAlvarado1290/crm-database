# Estrategia de Alta Disponibilidad y Recuperacion

Proyecto Innovacion, S.A. - Base de Datos II. Instancia unica de SQL Server
Developer Edition sobre Windows.

## 1. Objetivo

Garantizar que la base `Innovacion` pueda recuperarse ante fallos (corrupcion,
borrado accidental, fallo de disco) con la menor perdida de datos posible,
usando los mecanismos disponibles en una sola instancia.

## 2. Modelo de recuperacion

La base se configura en modelo **FULL** (ver `00_crear_base.sql`):

```sql
ALTER DATABASE Innovacion SET RECOVERY FULL;
```

Esto habilita el respaldo del log de transacciones y, con ello, la recuperacion
**punto-en-el-tiempo** (point-in-time recovery).

## 3. Esquema de respaldos (script 09_backup_restore.sql)

| Tipo | Frecuencia sugerida | Contenido | Archivo |
|------|---------------------|-----------|---------|
| Completo (FULL) | Diario (noche) | Toda la base | `Innovacion_FULL.bak` |
| Diferencial (DIFF) | Cada 6-8 horas | Cambios desde el ultimo FULL | `Innovacion_DIFF.bak` |
| Log (LOG) | Cada 15-30 min | Transacciones desde el ultimo log | `Innovacion_LOG.trn` |

Esta combinacion minimiza el **RPO** (perdida maxima de datos = intervalo del
log) y mantiene un **RTO** razonable (restaurar FULL + ultimo DIFF + logs).

## 4. Procedimiento de restauracion

Orden obligatorio (cadena de restauracion):

1. `RESTORE DATABASE ... FROM FULL  WITH NORECOVERY`
2. `RESTORE DATABASE ... FROM DIFF  WITH NORECOVERY` (ultimo diferencial)
3. `RESTORE LOG ... WITH RECOVERY` (o `WITH STOPAT = 'fecha/hora'` para
   recuperacion punto-en-el-tiempo).

El script 09 incluye estos comandos comentados, listos para usarse en una
demostracion de recuperacion.

## 5. Tecnica de alta disponibilidad implementada: Replicacion Transaccional

Ademas de los respaldos, el proyecto implementa **Replicacion Transaccional**
como tecnica de alta disponibilidad (metodo del PDF del curso). El servidor
principal actua como Publicador + Distribuidor y replica la base `Innovacion`
hacia un servidor secundario (Suscriptor) de forma continua. Asi, ante una caida
del principal, el secundario conserva una copia consistente y consultable.

- Script T-SQL: `sql/11_replicacion_transaccional.sql`.
- Guia paso a paso (entorno + asistente SSMS + validacion): `docs/guia_replicacion.md`.
- Requiere DOS instancias/servidores (segunda instancia local o una VM con
  VirtualBox; Windows 11 Home no incluye Hyper-V).

## 6. Otras tecnicas (siguiente nivel)

- **Database Mirroring**: alternativa valida (endpoints en puertos 7022/7023,
  `ALTER DATABASE ... SET PARTNER`). Deprecada pero funcional en SQL Server 2022.
- **Always On Availability Groups**: replica con failover automatico y replica
  legible para reportes; requiere Windows Server Failover Clustering (WSFC).
- **Log Shipping**: envio periodico de backups de log a un secundario en espera.

Estas opciones son el nivel empresarial y **no** las exige el proyecto. La base
de respaldos FULL + DIFF + LOG es el cimiento de todas ellas.

## 7. Buenas practicas adicionales

- Guardar los respaldos en un disco/volumen distinto al de los archivos de datos.
- Verificar los respaldos con `RESTORE VERIFYONLY`.
- Probar periodicamente la restauracion en un entorno aparte.
