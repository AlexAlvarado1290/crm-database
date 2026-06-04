# Guia de Alta Disponibilidad - Replicacion Transaccional

Implementa la alta disponibilidad de la base `Innovacion` con **Replicacion
Transaccional** de SQL Server (metodo del PDF "Replica de Base de Datos_HA").
Hay dos formas de hacerlo: por **asistente de SSMS** (lo que muestra el PDF) o
por **comandos T-SQL** (`sql/11_replicacion_transaccional.sql`). Esta guia cubre
ambas y el montaje del entorno.

> Resumen de roles: el **servidor principal** es Publicador + Distribuidor; el
> **servidor secundario** es Suscriptor. Insertas datos en el principal y se
> replican automaticamente al secundario.

---

## 1. Entorno: que necesitas (necesitas DOS instancias)

La replicacion requiere dos instancias de SQL Server. Elige una topologia:

### Opcion A (recomendada, fiel al PDF): segundo servidor en una VM
1. Instala **VirtualBox** o **VMware Workstation Player** (gratis).
   - Nota: Windows 11 **Home no trae Hyper-V**, por eso se usa VirtualBox.
2. Crea una VM con **Windows Server 2019/2022** (o Windows 10/11):
   - 8 GB RAM, 2 vCPU, 60 GB disco (tienes 32 GB en el host, alcanza de sobra).
   - Red en modo **Adaptador puente (Bridged)** para que el host y la VM se
     vean por la red.
3. Instala **SQL Server** (Developer/Express) y **SSMS** dentro de la VM.
4. Anota el nombre/instancia de la VM (ej. `WINSRV-SEC\MSSQLSERVER`).

### Opcion B (mas rapida): segunda instancia en la misma PC
1. Ejecuta el instalador de SQL Server -> "Nueva instancia con nombre", ej.
   `SQL2022B`. Quedaras con `localhost` (principal) y `localhost\SQL2022B`
   (secundario). La replicacion entre ambas funciona igual.

> Para el host (tu PC actual) la instancia principal es `localhost`
> (`MSSQLSERVER`, SQL Server 2022).

---

## 2. Prerrequisitos en ambos servidores

1. **SQL Server Agent en ejecucion** (la replicacion lo usa para los agentes):
   - SSMS -> clic derecho en "SQL Server Agent" -> Iniciar. O en
     `services.msc` poner el servicio en automatico.
2. **Protocolo TCP/IP habilitado** (SQL Server Configuration Manager ->
   Protocolos de la instancia -> TCP/IP = Enabled) y reiniciar el servicio.
3. **Carpeta compartida de instantaneas** en el principal:
   ```powershell
   New-Item -ItemType Directory -Force C:\ReplData
   New-SmbShare -Name ReplData -Path C:\ReplData -FullAccess Everyone
   ```
   Verifica desde el secundario que puedes abrir `\\PRINCIPAL\ReplData`.
4. La base `Innovacion` ya creada y poblada en el principal (scripts 00..10).
5. En el secundario, crea una base destino vacia `Innovacion` (o deja que el
   asistente la cree).

---

## 3. Configuracion por ASISTENTE de SSMS (como el PDF)

### Seccion I - Distribuidor (servidor principal)
1. En el principal: carpeta **Replication** -> clic derecho -> **Configure
   Distribution...**
2. Elige *"<Servidor> actuara como su propio Distribuidor"* (crea la base
   `distribution`).
3. En **Snapshot folder** indica la carpeta compartida: `\\PRINCIPAL\ReplData`
   (o `C:\ReplData`). Siguiente -> Finalizar.

### Seccion II - Publicacion (servidor principal)
4. Replication -> **Local Publications** -> clic derecho -> **New Publication...**
5. Selecciona la base **Innovacion**.
6. Tipo de publicacion: **Transactional publication** (Publicacion transaccional).
7. **Articles**: marca las tablas a replicar (selecciona todas las del esquema
   `Comercial`). Siguiente. (Puedes filtrar filas: no es necesario, Siguiente.)
8. **Snapshot Agent**: marca *"Create a snapshot immediately"* (crear inmediatamente).
9. **Agent Security**: configura la cuenta del Snapshot Agent (cuenta de
   administrador del servidor / cuenta del servicio de SQL Agent).
10. **Create the publication** y dale un nombre, ej. `Publicar_Innovacion`. Finalizar.

### Seccion III - Suscripcion (desde el principal o el secundario)
11. Replication -> **Local Subscriptions** -> clic derecho -> **New Subscriptions...**
12. Elige la publicacion `Publicar_Innovacion`.
13. **Distribution Agent Location**: *"Run all agents at the Distributor"* (push).
14. **Subscribers**: agrega el servidor secundario; como base destino elige
    `Innovacion` (o **New Database...** para crearla).
15. **Agent Security**: credenciales de conexion al suscriptor.
16. **Synchronization Schedule**: **Run continuously**.
17. **Initialize Subscriptions**: *Initialize immediately*. Siguiente -> Finalizar.

### Verificar
18. Replication -> **Launch Replication Monitor**. Debes ver el Snapshot Agent y
    el Distribution Agent en verde/ejecutando.

---

## 4. Configuracion por T-SQL (alternativa scriptada)

En lugar del asistente puedes usar `sql/11_replicacion_transaccional.sql`:
1. Abrelo en SSMS conectado al **servidor principal**.
2. Edita los valores marcados con `<<< EDITAR >>>`:
   - El nombre del servidor secundario en `@subscriber`
     (ej. `WINSRV-SEC\MSSQLSERVER` o `localhost\SQL2022B`).
   - La carpeta de snapshots `@working_directory`.
   - Si tu ruta de datos difiere, ajusta `@data_folder`/`@log_folder`.
3. Ejecuta la **PARTE A** (distribuidor + publicacion + articulos + snapshot).
4. Ejecuta la **PARTE B** (suscripcion push).
5. Usa la seccion **VALIDACION** del script para comprobar.

---

## 5. Demostracion para el video (1 minuto)

1. Muestra el **Replication Monitor** con los agentes corriendo.
2. En el **principal**, inserta un cliente:
   ```sql
   DECLARE @id INT;
   EXEC Innovacion.Comercial.sp_Cliente_Crear
        'CL-REP', 'Cliente prueba replicacion', NULL, NULL, NULL, NULL, NULL,
        (SELECT DivisionClienteID FROM Innovacion.Comercial.DivisionCliente WHERE Nombre='Cliente Final'),
        @id OUTPUT;
   ```
3. En el **secundario**, consulta y muestra que la fila ya esta replicada:
   ```sql
   SELECT * FROM Innovacion.Comercial.Cliente WHERE CodigoCliente = 'CL-REP';
   ```

---

## 6. Problemas frecuentes

- **El asistente no inicia / agentes detenidos**: SQL Server Agent debe estar
  iniciado en ambos servidores.
- **No accede a la carpeta de snapshots**: usa una ruta UNC compartida
  (`\\PRINCIPAL\ReplData`) con permisos para la cuenta del servicio de SQL.
- **No conecta al suscriptor**: habilita TCP/IP, abre el puerto 1433 en el
  firewall y usa el nombre `Servidor\Instancia` correcto.
- **Tabla sin clave primaria**: la replicacion transaccional exige PK; en este
  proyecto todas las tablas la tienen.

---

## 7. Nota sobre otras tecnicas de HA

- **Database Mirroring** (otro PDF del curso): tambien valido; usa endpoints en
  los puertos 7022/7023 y `ALTER DATABASE ... SET PARTNER`. Esta deprecado pero
  funciona en SQL Server 2022.
- **Always On / Failover Cluster (WSFC)**: seria el nivel empresarial, pero
  requiere clustering de Windows y no lo pide el proyecto.
- La base de respaldos (`09_backup_restore.sql`, FULL+DIFF+LOG) es el cimiento de
  todas estas tecnicas.
