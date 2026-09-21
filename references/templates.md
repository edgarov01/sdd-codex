# Plantillas SDD

Adaptar estas plantillas al proyecto. Eliminar secciones no aplicables; no dejar marcadores sin resolver.

## `specs/constitution.md`

```markdown
# <Proyecto> — Constitución

Este documento fija los principios no negociables. Toda spec, plan y tarea debe respetarlos; ante conflicto, prevalece la constitución.

`P-N` es el patrón canónico; los principios concretos se escriben `P1`, `P2`, etc.

## P1 — <Principio>

<Regla, motivo y consecuencias comprobables.>

## P2 — <Principio>

<Regla, motivo y consecuencias comprobables.>

## Flujo SDD

`spec → JEV → aprobación → plan → tareas → JEV operativo → código → verificación → JEV final → estados`

Formato de aprobación: `**Aprobada:** YYYY-MM-DD (persona)`.
Estados: `Pendiente`, `Parcial`, `Implementado`.
```

## `specs/README.md`

```markdown
# <Proyecto> — Desarrollo guiado por especificaciones

Las specs son prospectivas: se escriben y aprueban antes del código.

```text
constitution.md
NNN-componente/
  spec.md
  plan.md
  tasks.md
```

## Componentes

| ID | Componente | Alcance | Fase | Estado |
|---|---|---|---|---|
| [001](001-componente/spec.md) | <Nombre> | <Alcance> | v1 | Pendiente |

## Orden recomendado

`001 → 002 → ...`
```

## `spec.md`

```markdown
# NNN — <Componente>

- **Fase:** <fase>
- **Estado:** Pendiente
- **Aprobación:** ninguna. Sin la línea `**Aprobada:**` no se implementa.
- **JEV:** pendiente. Evaluar RF, RNF y criterios antes de solicitar aprobación.
- **Cribado RF opcional:** no ejecutado. No sustituye JEV.
- **Depende de:** <componentes o ninguna>
- **Migración:** <ninguna o por determinar al implementar>

## 1. Objetivo

<Problema observable, personas afectadas, coste de no resolverlo y resultado esperado.>

## 2. Historias de usuario

- **HU-001** — Como <actor>, quiero <capacidad>, para <valor>.

## 3. Requisitos funcionales

| ID | Requisito | Estado |
|---|---|---|
| RF-001 | <Comportamiento verificable y condiciones.> | Pendiente |

## 4. Requisitos no funcionales

| ID | Requisito | Estado |
|---|---|---|
| RNF-001 | <Garantía medible o método de comprobación.> | Pendiente |

## 5. Criterios de aceptación

1. <Escenario end-to-end con resultado observable.>
2. <Fallo, degradación, aislamiento o límite relevante.>
3. <Prueba automatizada o manual exigida.>

## 6. Riesgos y límites

| ID | Riesgo | Mitigación |
|---|---|---|
| R-001 | <Riesgo y efecto.> | <Mitigación o aceptación explícita.> |

## 7. Alternativas descartadas

| ID | Alternativa | Motivo |
|---|---|---|
| D-001 | <Alternativa plausible.> | <Por qué no se eligió.> |

## 8. Backlog

- **B-001** — <Idea fuera del compromiso actual.>

## 9. Preguntas abiertas

| Pregunta | Cuándo se resuelve |
|---|---|
| <Decisión aún desconocida.> | <Puerta o fase.> |
```

Al aprobar, sustituir `Aprobación: ninguna` por:

```markdown
- **Cribado RF opcional:** YYYY-MM-DD — TypeSafe; rúbrica <ID>; modelo <solicitado/respondido>; <N>/<N> juzgados; completo <sí/no>; marcados <IDs o ninguno>.
- **JEV:** YYYY-MM-DD — aislado y conjunto; <N> PASA, <N> REVISAR, 0 BLOQUEA.
- **Aprobada:** YYYY-MM-DD (persona) — <alcance o decisiones confirmadas>
```

## `plan.md`

```markdown
# NNN — <Componente> · Plan técnico

## 1. Arquitectura y límites

<Flujo, componentes y fronteras. Referenciar RF/RNF.>

## 2. Modelo de datos

<Tablas, campos, relaciones, migración, idempotencia y reversibilidad. Omitir si no aplica.>

## 3. Backend e interfaces

| Área/archivo | Cambio | Cubre |
|---|---|---|
| <servicio o API> | <Responsabilidad y contrato> | RF-001 |

## 4. Frontend o experiencia

| Área/archivo | Cambio | Cubre |
|---|---|---|
| <pantalla> | <Estados normal, vacío, carga y error> | RF-002, RNF-001 |

## 5. Decisiones

| ID | Decisión | Motivo y consecuencia |
|---|---|---|
| D-001 | <Elección> | <Evidencia, trade-off y efecto> |

## 6. Pruebas

- <Prueba que demuestra una invariante, RF/RNF o criterio.>
- <Verificación manual/en vivo, si aplica.>

## 7. Matriz de verificación para JEV operativo

| Requisito/criterio | Observación esperada | Método | Evidencia que se conservará |
|---|---|---|---|
| RF-001 | <Resultado observable> | <Prueba o verificación> | <Salida, medición o artefacto> |

## 8. Riesgos de ejecución

| ID | Riesgo de ejecución | Mitigación o control | Condición observable |
|---|---|---|---|
| RE-001 | <Dónde puede romperse la construcción en la práctica.> | <Cómo se reduce, detecta o contiene.> | <Qué observación confirma que el control funciona.> |

## 9. Orden de implementación

1. <Primer corte verificable.>
2. <Segundo corte verificable.>
3. <Integración, aceptación y cierre.>
```

## `tasks.md`

```markdown
# NNN — <Componente> · Tareas

Estado: `Pendiente` | `Parcial` | `Implementado`.

## Puerta JEV operativa

Pendiente. No iniciar la implementación hasta registrar fecha, modalidades, conteo por veredicto e IDs que no pasaron.

## Fase 1 — <Corte vertical>

| ID | Tarea | Cubre | Estado |
|---|---|---|---|
| T-001 | <Cambio concreto más prueba o condición de término.> | RF-001, RNF-001 | Pendiente |

## Fase 2 — <Corte vertical>

| ID | Tarea | Cubre | Estado |
|---|---|---|---|
| T-002 | <Cambio concreto.> | RF-002, criterio 1 | Pendiente |

## Fase final — Cierre

| ID | Tarea | Cubre | Estado |
|---|---|---|---|
| T-010 | Ejecutar suite, verificaciones estáticas y build aplicables | RNF-001 | Pendiente |
| T-011 | Verificar todos los criterios de aceptación, incluidos los manuales | Todos | Pendiente |
| T-012 | Auditar código↔spec y actualizar estados e índice | Todos | Pendiente |
| T-013 | Ejecutar JEV de evidencia y resolver los bloqueos de cierre | Todos | Pendiente |

## Evidencia de verificación

<Fecha, entorno, comandos/resultados resumidos y criterios pendientes.>

## Hallazgos

| ID | Severidad | Hallazgo | Estado |
|---|---|---|---|
| H-001 | Media | <Condición, efecto y evidencia.> | Abierto |

## Backlog

<Referencia al backlog de la spec; no convertirlo en tareas comprometidas.>

## Dependencias y notas

<Orden, migración real, riesgos silenciosos y cortes donde se puede parar con valor.>
```

## Enmienda

Agregar secciones coordinadas a los tres documentos:

```markdown
## Enmienda E-NNN-001 — <Título>

- **Estado:** Propuesta
- **Aprobación:** pendiente
- **JEV:** pendiente; ejecutar sobre el texto nuevo aislado y junto con la spec vigente.
- **Evidencia:** <hecho reproducible>
- **Causa:** <por qué ocurre>

| ID | Requisito nuevo | Estado |
|---|---|---|
| RF-0XX | <Comportamiento correctivo> | Pendiente |

### Criterios de aceptación

1. <Prueba que falla antes y pasa después.>
2. <Verificación en vivo si el defecto depende de integración real.>
```

En `plan.md`, añadir el diseño de la enmienda y sus decisiones. En `tasks.md`, continuar la numeración `T-NNN`; no reiniciarla.

## Idea aparcada

Usar una carpeta fuera de la secuencia normal, por ejemplo `999-idea`. Crear solo `spec.md` y encabezarla así:

```markdown
- **Estado:** Pendiente — idea por desarrollar, no aprobada
- **Aprobación:** ninguna. Sin la línea `**Aprobada:**` no se implementa.
- **Numeración:** 999 es un aparcadero; al promover la idea recibe el siguiente ID normal.
```
