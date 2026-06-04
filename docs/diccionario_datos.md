# Diccionario de Datos - Innovacion, S.A.

Base de datos: `Innovacion` | Esquema: `Comercial`. PK = clave primaria,
FK = clave foranea, UK = unico, NN = no nulo.

## Catalogos (tablas de enumerados)

Todos comparten la estructura: `<Tabla>ID INT IDENTITY PK` + `Nombre VARCHAR UK NN`.

| Tabla | Valores |
|-------|---------|
| DivisionCliente | Cliente Potencial, Cliente Final |
| TipoOportunidad | Venta, Compra |
| EstadoOportunidad | Abierto, Cerrado |
| ResultadoOportunidad | Abierto, Ganado, Perdido |
| UnidadCierre | Dias, Semanas, Meses |
| RolEmpleado | Gestor Comercial, Asistente Comercial, Gerente Comercial |
| TipoActividad | Llamada telefonica, Reunion, Tarea, Nota |
| AsuntoActividad | Agendar Visita, Proyecto Nuevo, Visita a Cliente, Reclamo de Cliente |
| Prioridad | Normal, Alto, Bajo |
| EstadoTarea | En proceso, En espera, Concluido, No iniciado |
| EstadoReunion | En proceso, En espera, Concluido, No concluido |
| FinalizacionActividad | Inactivo, Cerrado |

### Etapa
| Campo | Tipo | Clave | Descripcion |
|-------|------|-------|-------------|
| EtapaID | INT IDENTITY | PK | Identificador |
| Nombre | VARCHAR(60) | UK, NN | Nombre de la etapa |
| Porcentaje | DECIMAL(5,2) | NN, CHECK 0-100 | % de avance asociado |
| Orden | INT | UK, NN | Secuencia de la etapa |

Valores: Toma de Decision 20%, Proceso Toma de Decision 30%, Analisis de Proyecto 50%,
Presentacion de Cotizacion 80%, Validacion de Cotizacion 95%, Acuerdo de Cierre 100%.

## Empleado
| Campo | Tipo | Clave | Descripcion |
|-------|------|-------|-------------|
| EmpleadoID | INT IDENTITY | PK | Identificador |
| Codigo | VARCHAR(15) | UK, NN | Codigo del empleado |
| Nombre | VARCHAR(100) | NN | Nombre completo |
| RolEmpleadoID | INT | FK -> RolEmpleado, NN | Rol comercial |
| Correo | VARCHAR(100) | CHECK formato | Correo electronico |
| Activo | BIT | NN, DEFAULT 1 | Empleado activo |

## Cliente
| Campo | Tipo | Clave | Descripcion |
|-------|------|-------|-------------|
| ClienteID | INT IDENTITY | PK | Identificador |
| CodigoCliente | VARCHAR(15) | UK, NN | Codigo del cliente |
| NombreComercial | VARCHAR(120) | NN | Nombre comercial |
| Direccion | VARCHAR(200) | | Direccion de la empresa |
| Telefono | VARCHAR(20) | | Telefono fijo |
| Celular | VARCHAR(20) | | Celular |
| Correo | VARCHAR(100) | CHECK formato | Correo electronico |
| PersonaContacto | VARCHAR(100) | | Contacto en la empresa |
| DivisionClienteID | INT | FK -> DivisionCliente, NN | Potencial/Final |
| FechaRegistro | DATETIME2 | NN, DEFAULT | Fecha de alta |

## Oportunidad
| Campo | Tipo | Clave | Descripcion |
|-------|------|-------|-------------|
| OportunidadID | INT IDENTITY | PK | Identificador |
| NumeroOportunidad | INT | UK, NN | Correlativo de negocio (SEQUENCE) |
| Nombre | VARCHAR(150) | NN | Nombre de la oportunidad |
| TipoOportunidadID | INT | FK, NN | Venta/Compra |
| ClienteID | INT | FK -> Cliente, NN | Cliente asociado |
| ContactoNombre | VARCHAR(100) | | Nombre de contacto |
| ComercialID | INT | FK -> Empleado, NN | Gestor del area comercial |
| AsistenteID | INT | FK -> Empleado | Asistente comercial |
| GerenteID | INT | FK -> Empleado | Gerente comercial |
| EstadoOportunidadID | INT | FK, NN | Abierto/Cerrado |
| EtapaID | INT | FK -> Etapa, NN | Etapa actual |
| PorcentajeAvance | DECIMAL(5,2) | NN, CHECK 0-100 | % segun etapa (derivado) |
| FechaInicio | DATE | NN | Fecha de inicio |
| FechaCierre | DATE | CHECK >= inicio | Fecha de cierre real |
| CierrePlanificado | INT | NN, DEFAULT 0 | Plazo planificado |
| UnidadCierreID | INT | FK, NN | Dias/Semanas/Meses |
| FechaCierrePrevista | DATE | | Inicio + cierre planificado (calculado) |
| MontoPotencial | DECIMAL(14,2) | NN, CHECK >=0 | Monto potencial |
| MontoPonderado | DECIMAL(14,2) | NN, CHECK >=0 | Potencial * % / 100 (derivado) |
| ResultadoOportunidadID | INT | FK, NN | Abierto/Ganado/Perdido |
| ComentarioCierre | VARCHAR(500) | | Motivo de ganada/perdida |
| FechaRegistro | DATETIME2 | NN, DEFAULT | Fecha de alta |

## HistorialEtapa
| Campo | Tipo | Clave | Descripcion |
|-------|------|-------|-------------|
| HistorialEtapaID | INT IDENTITY | PK | Identificador |
| OportunidadID | INT | FK -> Oportunidad, NN | Oportunidad |
| EtapaAnteriorID | INT | FK -> Etapa | Etapa previa (NULL al crear) |
| EtapaNuevaID | INT | FK -> Etapa, NN | Etapa nueva |
| PorcentajeNuevo | DECIMAL(5,2) | NN | % de la etapa nueva |
| FechaCambio | DATETIME2 | NN, DEFAULT | Fecha/hora del cambio |
| Usuario | VARCHAR(128) | NN, DEFAULT | Usuario que cambio |

## Actividad
| Campo | Tipo | Clave | Descripcion |
|-------|------|-------|-------------|
| ActividadID | INT IDENTITY | PK | Identificador |
| NumeroActividad | INT | UK, NN | Correlativo (SEQUENCE) |
| ClienteID | INT | FK -> Cliente, NN | Cliente relacionado |
| ContactoNombre | VARCHAR(100) | | Persona de contacto |
| Telefono | VARCHAR(20) | | Telefono |
| TipoActividadID | INT | FK, NN | Llamada/Reunion/Tarea/Nota |
| AsuntoActividadID | INT | FK | Asunto |
| ResponsableID | INT | FK -> Empleado, NN | Personal comercial |
| Fecha | DATE | NN | Fecha de la actividad |
| HoraInicio | TIME | | Hora de inicio |
| HoraFinal | TIME | CHECK >= inicio | Hora final |
| DuracionMinutos | INT | CHECK >=0 | Duracion en minutos |
| PrioridadID | INT | FK, NN | Normal/Alto/Bajo |
| Comentario | VARCHAR(500) | | Comentario |
| FinalizacionActividadID | INT | FK, NN | Inactivo/Cerrado |

## ActividadTarea (subtipo)
| Campo | Tipo | Clave | Descripcion |
|-------|------|-------|-------------|
| ActividadID | INT | PK, FK -> Actividad (ON DELETE CASCADE) | 1:1 con Actividad |
| EstadoTareaID | INT | FK, NN | Estado de la tarea |

## ActividadReunion (subtipo)
| Campo | Tipo | Clave | Descripcion |
|-------|------|-------|-------------|
| ActividadID | INT | PK, FK -> Actividad (ON DELETE CASCADE) | 1:1 con Actividad |
| Calle | VARCHAR(120) | | Calle |
| Ciudad | VARCHAR(80) | | Ciudad |
| Sala | VARCHAR(60) | | Sala |
| EstadoReunionID | INT | FK, NN | Estado de la reunion |

## Auditoria
| Campo | Tipo | Clave | Descripcion |
|-------|------|-------|-------------|
| AuditoriaID | BIGINT IDENTITY | PK | Identificador |
| TablaAfectada | VARCHAR(80) | NN | Tabla auditada |
| Operacion | VARCHAR(10) | NN, CHECK | INSERT/UPDATE/DELETE |
| Usuario | VARCHAR(128) | NN, DEFAULT | Usuario de la sesion |
| FechaHora | DATETIME2 | NN, DEFAULT | Momento del cambio |
| ClavePrimaria | VARCHAR(50) | | PK de la fila afectada |
| DatosAntes | NVARCHAR(MAX) | | Estado previo (JSON) |
| DatosDespues | NVARCHAR(MAX) | | Estado posterior (JSON) |

## Data Warehouse `DW_Ventas` (esquema estrella)

- **Hechos_Oportunidades** (tabla de hechos): FechaKey, ClienteKey, GestorKey,
  EtapaKey, EstadoKey (FK a dimensiones) + medidas MontoPotencial, MontoPonderado,
  PorcentajeAvance, ConteoOportunidad.
- **Dim_Fecha**: FechaKey (AAAAMMDD), Fecha, Dia, Mes, NombreMes, Trimestre, Anio.
- **Dim_Cliente**: ClienteKey, ClienteID, CodigoCliente, NombreComercial, Division.
- **Dim_Gestor**: GestorKey, EmpleadoID, Codigo, Nombre, Rol.
- **Dim_Etapa**: EtapaKey, EtapaID, Nombre, Porcentaje.
- **Dim_Estado**: EstadoKey, Estado, Resultado.
