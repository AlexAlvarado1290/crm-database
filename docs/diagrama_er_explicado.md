# Diagrama Entidad-Relacion Explicado — CRM Innovacion, S.A.

Guia visual de la estructura de la base de datos `Innovacion` (esquema `Comercial`).
Pensada para entender el modelo de un vistazo. Los diagramas estan en **Mermaid**
(se ven directamente en GitHub o en VS Code con la extension de Mermaid).

> Como leer la cardinalidad (notacion "pata de gallo"):
> - `||--o{`  = **uno a muchos** (1 fila del lado izquierdo se relaciona con 0..N del derecho).
> - `||--o|`  = **uno a cero-o-uno** (relacion opcional 1:1, usada en los subtipos).
> - `PK` = clave primaria, `FK` = clave foranea, `UK` = clave unica.

---

## 1. Vista general (las 5 entidades principales)

Lo esencial del negocio, sin catalogos para no saturar:

```mermaid
erDiagram
    Cliente      ||--o{ Oportunidad    : "tiene"
    Empleado     ||--o{ Oportunidad    : "gestiona"
    Oportunidad  ||--o{ HistorialEtapa : "registra cambios de etapa"
    Cliente      ||--o{ Actividad      : "genera"
    Empleado     ||--o{ Actividad      : "es responsable de"

    Cliente {
        int ClienteID PK
        varchar NombreComercial
        varchar PersonaContacto
    }
    Empleado {
        int EmpleadoID PK
        varchar Nombre
        int RolEmpleadoID FK
    }
    Oportunidad {
        int OportunidadID PK
        varchar Nombre
        decimal MontoPotencial
        decimal MontoPonderado
        decimal PorcentajeAvance
    }
    Actividad {
        int ActividadID PK
        date Fecha
        int TipoActividadID FK
    }
    HistorialEtapa {
        int HistorialEtapaID PK
        int OportunidadID FK
        decimal PorcentajeNuevo
    }
```

**En palabras:**
- Un **Cliente** puede tener **muchas Oportunidades** de venta y **muchas Actividades**.
- Un **Empleado** (gestor comercial) **gestiona muchas Oportunidades** y es **responsable de muchas Actividades**.
- Cada **Oportunidad** guarda un **historial** de sus cambios de etapa.

---

## 2. Modulo OPORTUNIDADES (con sus catalogos)

```mermaid
erDiagram
    Cliente              ||--o{ Oportunidad     : "cliente"
    Empleado             ||--o{ Oportunidad     : "gestor/asistente/gerente"
    TipoOportunidad      ||--o{ Oportunidad     : "Venta/Compra"
    EstadoOportunidad    ||--o{ Oportunidad     : "Abierto/Cerrado"
    ResultadoOportunidad ||--o{ Oportunidad     : "Abierto/Ganado/Perdido"
    Etapa                ||--o{ Oportunidad     : "etapa actual"
    UnidadCierre         ||--o{ Oportunidad     : "Dias/Semanas/Meses"
    Oportunidad          ||--o{ HistorialEtapa  : "historial"
    Etapa                ||--o{ HistorialEtapa  : "etapa registrada"

    Oportunidad {
        int OportunidadID PK
        int NumeroOportunidad UK
        varchar Nombre
        int ClienteID FK
        int ComercialID FK
        int AsistenteID FK
        int GerenteID FK
        int TipoOportunidadID FK
        int EstadoOportunidadID FK
        int ResultadoOportunidadID FK
        int EtapaID FK
        decimal PorcentajeAvance
        date FechaInicio
        date FechaCierrePrevista
        date FechaCierre
        int CierrePlanificado
        int UnidadCierreID FK
        decimal MontoPotencial
        decimal MontoPonderado
        varchar ComentarioCierre
    }
    Etapa {
        int EtapaID PK
        varchar Nombre UK
        decimal Porcentaje
        int Orden UK
    }
    HistorialEtapa {
        int HistorialEtapaID PK
        int OportunidadID FK
        int EtapaAnteriorID FK
        int EtapaNuevaID FK
        decimal PorcentajeNuevo
        datetime FechaCambio
    }
```

**Clave del negocio:**
- La **Oportunidad** referencia al mismo `Empleado` **tres veces**: como **gestor**
  (`ComercialID`), **asistente** (`AsistenteID`) y **gerente** (`GerenteID`).
- El **Porcentaje** vive en `Etapa` (no en la oportunidad). La oportunidad guarda el
  valor vigente, que el trigger recalcula al cambiar de etapa.
- `MontoPonderado` = `MontoPotencial` x `Porcentaje` / 100.

---

## 3. Modulo ACTIVIDADES (supertipo/subtipo)

Una actividad puede ser **Llamada, Reunion, Tarea o Nota**. Para no llenar de columnas
nulas, los campos extra de Tarea y Reunion se separan en **tablas de subtipo** (1:1).

```mermaid
erDiagram
    Cliente               ||--o{ Actividad         : "cliente"
    Empleado              ||--o{ Actividad         : "responsable"
    TipoActividad         ||--o{ Actividad         : "Llamada/Reunion/Tarea/Nota"
    AsuntoActividad       ||--o{ Actividad         : "asunto"
    Prioridad             ||--o{ Actividad         : "Normal/Alto/Bajo"
    FinalizacionActividad ||--o{ Actividad         : "Inactivo/Cerrado"
    Actividad             ||--o| ActividadTarea     : "si es Tarea"
    Actividad             ||--o| ActividadReunion   : "si es Reunion"
    EstadoTarea           ||--o{ ActividadTarea     : "estado"
    EstadoReunion         ||--o{ ActividadReunion   : "estado"

    Actividad {
        int ActividadID PK
        int NumeroActividad UK
        int ClienteID FK
        int ResponsableID FK
        int TipoActividadID FK
        int AsuntoActividadID FK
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

**Clave:** `ActividadTarea` y `ActividadReunion` comparten la **misma PK** que `Actividad`
(`ActividadID`), por eso la relacion es 1:1 opcional. La **Nota** no necesita tabla extra.

---

## 4. AUDITORIA (la llenan los triggers)

```mermaid
erDiagram
    Cliente     ||..o{ Auditoria : "triggers registran cambios"
    Oportunidad ||..o{ Auditoria : "triggers registran cambios"
    Actividad   ||..o{ Auditoria : "triggers registran cambios"

    Auditoria {
        bigint AuditoriaID PK
        varchar TablaAfectada
        varchar Operacion
        varchar Usuario
        datetime FechaHora
        varchar ClavePrimaria
        nvarchar DatosAntes
        nvarchar DatosDespues
    }
```

`Auditoria` no tiene FK directas: los triggers `tr_Auditoria_*` insertan una fila cada vez
que hay INSERT/UPDATE/DELETE en Cliente, Oportunidad o Actividad, guardando el estado
**antes** y **despues** en formato JSON. (La relacion punteada `||..o{` indica que es por
trigger, no por clave foranea.)

---

## 5. Catalogos (tablas de enumerados)

Son tablas pequenas de una columna de nombre que normalizan los valores fijos del enunciado.
Cada una es el lado "1" de una relacion uno-a-muchos con las tablas de negocio:

| Catalogo | Valores | Lo usa |
|----------|---------|--------|
| `DivisionCliente` | Cliente Potencial, Cliente Final | Cliente |
| `RolEmpleado` | Gestor, Asistente, Gerente Comercial | Empleado |
| `TipoOportunidad` | Venta, Compra | Oportunidad |
| `EstadoOportunidad` | Abierto, Cerrado | Oportunidad |
| `ResultadoOportunidad` | Abierto, Ganado, Perdido | Oportunidad |
| `Etapa` | 6 etapas con su % (20..100) | Oportunidad, HistorialEtapa |
| `UnidadCierre` | Dias, Semanas, Meses | Oportunidad |
| `TipoActividad` | Llamada, Reunion, Tarea, Nota | Actividad |
| `AsuntoActividad` | Agendar Visita, Proyecto Nuevo, Visita, Reclamo | Actividad |
| `Prioridad` | Normal, Alto, Bajo | Actividad |
| `EstadoTarea` | En proceso, En espera, Concluido, No iniciado | ActividadTarea |
| `EstadoReunion` | En proceso, En espera, Concluido, No concluido | ActividadReunion |
| `FinalizacionActividad` | Inactivo, Cerrado | Actividad |

---

## 6. Resumen de relaciones (en espanol)

| Relacion | Cardinalidad | Significado |
|----------|--------------|-------------|
| Cliente — Oportunidad | 1 : N | Un cliente tiene muchas oportunidades |
| Cliente — Actividad | 1 : N | Un cliente genera muchas actividades |
| Empleado — Oportunidad | 1 : N (x3) | Un empleado puede ser gestor, asistente o gerente de muchas oportunidades |
| Empleado — Actividad | 1 : N | Un empleado es responsable de muchas actividades |
| Oportunidad — HistorialEtapa | 1 : N | Una oportunidad acumula muchos cambios de etapa |
| Etapa — Oportunidad | 1 : N | Una etapa puede estar en muchas oportunidades |
| Actividad — ActividadTarea | 1 : 0..1 | Una actividad ES una tarea (o no) |
| Actividad — ActividadReunion | 1 : 0..1 | Una actividad ES una reunion (o no) |
| Catalogos — tablas de negocio | 1 : N | Cada catalogo clasifica muchas filas |

---

## 7. Por que este diseno (normalizacion 3FN, resumido)

- **1FN**: todo atributo es atomico; los enumerados son FK a catalogos, no texto repetido;
  el avance por etapas son filas en `HistorialEtapa`, no columnas repetidas.
- **2FN**: PKs simples (identidad), sin dependencias parciales; los datos del cliente no se
  repiten en cada oportunidad (solo la FK `ClienteID`).
- **3FN**: sin dependencias transitivas; el `Porcentaje` depende de la `Etapa` (no de la
  oportunidad), el nombre del rol depende de `RolEmpleado`, y los campos de Tarea/Reunion se
  separan en subtipos.
- **Desnormalizacion controlada**: `PorcentajeAvance` y `MontoPonderado` se guardan en
  Oportunidad por rendimiento de los informes, pero se mantienen consistentes con el trigger
  `tr_Oportunidad_Etapa`.

> Diagrama detallado original y explicacion ampliada de normalizacion: `docs/modelo_ER.md`.
> Detalle campo por campo de cada tabla: `docs/diccionario_datos.md`.
