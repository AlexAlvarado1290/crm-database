# Modelo Entidad-Relacion (MER) - Innovacion, S.A.

Sistema de seguimiento comercial (oportunidades de venta). Base de datos
transaccional `Innovacion`, esquema `Comercial`. Diseno normalizado hasta 3FN.

## 1. Diagrama logico (Mermaid)

```mermaid
erDiagram
    DivisionCliente      ||--o{ Cliente            : clasifica
    Cliente              ||--o{ Oportunidad        : tiene
    Cliente              ||--o{ Actividad          : relaciona
    TipoOportunidad      ||--o{ Oportunidad        : tipifica
    EstadoOportunidad    ||--o{ Oportunidad        : estado
    ResultadoOportunidad ||--o{ Oportunidad        : resultado
    Etapa                ||--o{ Oportunidad        : etapa_actual
    UnidadCierre         ||--o{ Oportunidad        : unidad
    Empleado             ||--o{ Oportunidad        : gestiona
    RolEmpleado          ||--o{ Empleado           : define
    Oportunidad          ||--o{ HistorialEtapa     : historial
    Etapa                ||--o{ HistorialEtapa     : etapa
    Empleado             ||--o{ Actividad          : responsable
    TipoActividad        ||--o{ Actividad          : tipifica
    AsuntoActividad      ||--o{ Actividad          : asunto
    Prioridad            ||--o{ Actividad          : prioriza
    FinalizacionActividad||--o{ Actividad          : finaliza
    Actividad            ||--o| ActividadTarea      : subtipo
    Actividad            ||--o| ActividadReunion    : subtipo
    EstadoTarea          ||--o{ ActividadTarea      : estado
    EstadoReunion        ||--o{ ActividadReunion    : estado

    Cliente {
        int ClienteID PK
        varchar CodigoCliente UK
        varchar NombreComercial
        varchar Direccion
        varchar Telefono
        varchar Celular
        varchar Correo
        varchar PersonaContacto
        int DivisionClienteID FK
    }
    Empleado {
        int EmpleadoID PK
        varchar Codigo UK
        varchar Nombre
        int RolEmpleadoID FK
        bit Activo
    }
    Oportunidad {
        int OportunidadID PK
        int NumeroOportunidad UK
        varchar Nombre
        int TipoOportunidadID FK
        int ClienteID FK
        int ComercialID FK
        int AsistenteID FK
        int GerenteID FK
        int EstadoOportunidadID FK
        int EtapaID FK
        decimal PorcentajeAvance
        date FechaInicio
        date FechaCierrePrevista
        date FechaCierre
        int CierrePlanificado
        int UnidadCierreID FK
        decimal MontoPotencial
        decimal MontoPonderado
        int ResultadoOportunidadID FK
        varchar ComentarioCierre
    }
    HistorialEtapa {
        int HistorialEtapaID PK
        int OportunidadID FK
        int EtapaAnteriorID FK
        int EtapaNuevaID FK
        decimal PorcentajeNuevo
        datetime FechaCambio
    }
    Etapa {
        int EtapaID PK
        varchar Nombre UK
        decimal Porcentaje
        int Orden UK
    }
    Actividad {
        int ActividadID PK
        int NumeroActividad UK
        int ClienteID FK
        int TipoActividadID FK
        int AsuntoActividadID FK
        int ResponsableID FK
        date Fecha
        time HoraInicio
        time HoraFinal
        int DuracionMinutos
        int PrioridadID FK
        int FinalizacionActividadID FK
    }
    ActividadTarea {
        int ActividadID PK
        int EstadoTareaID FK
    }
    ActividadReunion {
        int ActividadID PK
        varchar Calle
        varchar Ciudad
        varchar Sala
        int EstadoReunionID FK
    }
```

> Los catalogos pequenos (TipoOportunidad, EstadoOportunidad, ResultadoOportunidad,
> UnidadCierre, RolEmpleado, DivisionCliente, TipoActividad, AsuntoActividad,
> Prioridad, EstadoTarea, EstadoReunion, FinalizacionActividad) son tablas de
> una columna de nombre que normalizan los valores enumerados del enunciado.

## 2. Explicacion de la normalizacion

### Primera Forma Normal (1FN)
- Todos los atributos son atomicos: no hay campos multivaluados ni listas.
  Por ejemplo, el "tipo de actividad" no se guarda como texto libre repetido,
  sino como una FK a `TipoActividad`.
- Cada tabla tiene una clave primaria que identifica de forma unica cada fila
  (`ClienteID`, `OportunidadID`, etc.).
- No existen grupos repetitivos: el avance por etapas no se guarda en columnas
  tipo "Etapa1, Etapa2..." sino en filas de la tabla `HistorialEtapa`.

### Segunda Forma Normal (2FN)
- Se cumple 1FN y todos los atributos no clave dependen de la **clave primaria
  completa**.
- Todas las tablas usan claves primarias simples (una sola columna identidad),
  por lo que no existen dependencias parciales sobre claves compuestas.
- Los datos del cliente (nombre, direccion, telefono) viven en `Cliente`, no se
  repiten en cada `Oportunidad`; la oportunidad solo referencia `ClienteID`.

### Tercera Forma Normal (3FN)
- Se cumple 2FN y no hay dependencias transitivas: ningun atributo no clave
  depende de otro atributo no clave.
- El porcentaje de la etapa depende de la **etapa**, no de la oportunidad; por
  eso `Porcentaje` esta en `Etapa` y la oportunidad solo guarda el valor vigente
  (calculado por el trigger) mas la FK `EtapaID`.
- El nombre del rol depende del **rol**, no del empleado: vive en `RolEmpleado`.
- La especializacion de la actividad (campos de Tarea o Reunion) se separa en
  `ActividadTarea` y `ActividadReunion` para evitar columnas nulas dependientes
  del tipo (diseno de supertipo/subtipo).

### Decisiones de diseno relevantes
- `MontoPonderado` y `PorcentajeAvance` son valores **derivados** que se
  almacenan por rendimiento de los informes, pero se mantienen consistentes
  automaticamente mediante el trigger `tr_Oportunidad_Etapa` y los stored
  procedures. Es una desnormalizacion controlada y justificada.
- `NumeroOportunidad` y `NumeroActividad` son correlativos de negocio generados
  con SEQUENCE, independientes del IDENTITY interno.
