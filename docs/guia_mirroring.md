# Guia de Alta Disponibilidad - Database Mirroring (Espejo)

Implementa la alta disponibilidad de la base `Innovacion` con **Database
Mirroring** de SQL Server, siguiendo el metodo del PDF del curso
("Mirroring de Base de Datos SQL Server_BD2").

> Resumen de roles: el **servidor principal** tiene la base activa y su endpoint
> en el **puerto 7022**; el **servidor espejo** recibe una copia sincronizada y
> usa el **puerto 7023**. Lo que insertes en el principal se replica al espejo.

Script T-SQL asociado: `sql/12_mirroring.sql` (se ejecuta por PARTES).

---

## 1. Entorno: necesitas DOS instancias (sin VM obligatoria)

El mirroring requiere dos instancias de SQL Server. Como cada endpoint usa un
**puerto distinto (7022 y 7023)**, **no necesitas una maquina virtual**: basta
con dos instancias en la misma PC.

### Opcion A (recomendada, mas simple): dos instancias en la misma PC
1. Ejecuta el instalador de SQL Server -> **"Nueva instancia con nombre"**, por
   ejemplo `SQL2022B`.
2. Quedaras con:
   - **Principal**: `PC-ALEX` (instancia por defecto `MSSQLSERVER`).
   - **Espejo**: `PC-ALEX\SQL2022B` (instancia con nombre).
3. El mirroring entre ambas funciona igual que entre dos servidores: el endpoint
   del principal escucha en 7022 y el del espejo en 7023.

### Opcion B (fiel al PDF): segundo servidor en una VM
1. Instala **VirtualBox** (Windows 11 Home no trae Hyper-V).
2. Crea una VM con Windows + SQL Server + SSMS; red en **Adaptador puente**.
3. Anota el nombre de red de la VM (ej. `WINSRV-SEC`).

> Para saber el nombre exacto de cada instancia, ejecuta en cada una:
> ```sql
> SELECT @@SERVERNAME, SERVERPROPERTY('MachineName');
> ```

---

## 2. Prerrequisitos en AMBAS instancias

1. **Protocolos de red habilitados** (SQL Server Configuration Manager ->
   Protocolos de la instancia): **TCP/IP = Enabled** y **Named Pipes = Enabled**.
   Reinicia el servicio de SQL Server tras habilitarlos.
2. **Reiniciar SQL Server (y SQL Server Agent)**: clic derecho -> Restart.
3. **Puertos 7022 y 7023 abiertos en el Firewall** de ambos equipos, con reglas
   de **entrada y salida**. Desde PowerShell (como administrador):
   ```powershell
   New-NetFirewallRule -DisplayName "SQL Mirroring 7022" -Direction Inbound  -Protocol TCP -LocalPort 7022 -Action Allow
   New-NetFirewallRule -DisplayName "SQL Mirroring 7022 Out" -Direction Outbound -Protocol TCP -LocalPort 7022 -Action Allow
   New-NetFirewallRule -DisplayName "SQL Mirroring 7023" -Direction Inbound  -Protocol TCP -LocalPort 7023 -Action Allow
   New-NetFirewallRule -DisplayName "SQL Mirroring 7023 Out" -Direction Outbound -Protocol TCP -LocalPort 7023 -Action Allow
   ```
4. La base `Innovacion` ya creada y poblada en el principal (scripts 00..10) y en
   modelo **FULL** (lo deja el script 00).
5. Carpeta de respaldos creada: `New-Item -ItemType Directory -Force C:\Backups\Innovacion`.

---

## 3. Configuracion paso a paso (con `sql/12_mirroring.sql`)

El script esta dividido en PARTES; cada una se ejecuta conectado a la instancia
que se indica. Antes de empezar, edita en el script el nombre de tu servidor
donde dice `<<< EDITAR >>>` (las direcciones `TCP://PC-ALEX:7022` y `:7023`).

### PARTE A - en la instancia PRINCIPAL
1. Crear el **endpoint** de mirroring (puerto 7022).
2. Verificar que quedo `STARTED`.
3. Hacer **BACKUP FULL (.bak)** y **BACKUP LOG (.trn)** de `Innovacion`.
4. Validar el puerto: en CMD/PowerShell `netstat -ano | findstr 7022`.
5. Copiar los dos archivos de respaldo a una ruta accesible por el espejo
   (carpeta compartida, USB o ruta UNC).

### PARTE B - en la instancia ESPEJO
1. Crear el **endpoint** de mirroring (puerto 7023) y verificarlo.
2. **RESTORE** del FULL con `WITH NORECOVERY` (usa `MOVE` si la ruta de datos
   del espejo difiere de la del principal).
3. **RESTORE** del LOG con `WITH NORECOVERY` (la base queda en "Restoring...").
4. **Asociar** el espejo al principal:
   ```sql
   ALTER DATABASE Innovacion SET PARTNER = 'TCP://PC-ALEX:7022';
   ```
   (apunta al endpoint del principal, puerto 7022).

### PARTE C - de nuevo en la instancia PRINCIPAL
1. **Asociar** el principal al espejo:
   ```sql
   ALTER DATABASE Innovacion SET PARTNER = 'TCP://PC-ALEX:7023';
   ```
   (apunta al endpoint del espejo, puerto 7023).
2. (Opcional) `SET PARTNER SAFETY FULL` para alta seguridad sincrona.

### Verificar
Ejecuta la consulta de **VALIDACION** del script en cualquiera de las dos
instancias. Debes ver:
- Principal: `Role = PRINCIPAL`, `MirrorState = SYNCHRONIZED`.
- Espejo:    `Role = MIRROR`,   `MirrorState = SYNCHRONIZED`.

En el Object Explorer de SSMS, la base mostrara la etiqueta:
- Principal: `Innovacion (Principal, Synchronized)`.
- Espejo:    `Innovacion (Mirror, Synchronized / Restoring...)`.

---

## 4. Demostracion para el video (1-2 minutos)

1. Muestra la consulta de validacion: ambas en `SYNCHRONIZED`.
2. En el **principal**, inserta un cliente:
   ```sql
   DECLARE @id INT;
   EXEC Innovacion.Comercial.sp_Cliente_Crear
        'CL-MIR', 'Cliente prueba mirroring', NULL, NULL, NULL, NULL, NULL,
        (SELECT DivisionClienteID FROM Innovacion.Comercial.DivisionCliente WHERE Nombre='Cliente Final'),
        @id OUTPUT;
   ```
3. Haz un **FAILOVER** manual desde el principal:
   ```sql
   ALTER DATABASE Innovacion SET PARTNER FAILOVER;
   ```
4. El espejo pasa a ser principal. Conectate a el (antes era espejo, ahora esta
   accesible) y consulta que el cliente `CL-MIR` esta presente:
   ```sql
   SELECT * FROM Innovacion.Comercial.Cliente WHERE CodigoCliente = 'CL-MIR';
   ```
   Esto demuestra la continuidad del servicio ante una caida del principal.

---

## 5. Problemas frecuentes

- **No conecta el PARTNER / error 1418**: el endpoint del otro lado no esta
  iniciado, el puerto esta cerrado en el firewall, o las cuentas de servicio no
  tienen permiso. Verifica con `netstat -ano | findstr "7022 7023"` y revisa que
  ambos endpoints esten `STARTED`.
- **"La base de datos no esta en estado de restauracion"**: el RESTORE del FULL
  o del LOG en el espejo debe ir con `WITH NORECOVERY` (no `RECOVERY`).
- **Cuentas de servicio distintas**: si cada instancia corre con una cuenta de
  Windows diferente, otorga `GRANT CONNECT ON ENDPOINT::Endpoint_Mirroring` a la
  cuenta del socio en cada lado.
- **Modelo de recuperacion**: el mirroring exige FULL en ambos lados; ya queda
  configurado por el script 00.

---

## 6. Mirroring vs. otras tecnicas de HA del proyecto

- **Database Mirroring** (esta guia, `sql/12`): copia sincronizada con failover
  manual; ideal para la demo con dos instancias y endpoints 7022/7023.
- **Replicacion Transaccional** (`sql/11` + `docs/guia_replicacion.md`): otra
  tecnica valida ya incluida en el proyecto (Publicador/Distribuidor/Suscriptor).
- **Backups FULL + DIFF + LOG** (`sql/09` + `docs/estrategia_alta_disponibilidad.md`):
  el cimiento de recuperacion; base de todas las tecnicas anteriores.
- **Always On / WSFC**: nivel empresarial; requiere clustering de Windows y no lo
  exige el proyecto.
