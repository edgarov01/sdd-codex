# 001 — Juicios JEV y vocabulario trazable

- **Fase:** v1
- **Estado:** Implementado
- **Modalidad:** as-built. El protocolo y el cribado existían antes de que la skill se documentara a sí misma; esta spec reconstruye el compromiso y registra las decisiones que ya gobernaban su comportamiento.
- **JEV:** 2026-09-20 — puertas operativa y de evidencia, instancia independiente sin independencia de linaje: 19 PASA, 0 REVISAR, 0 BLOQUEA.
- **Cribado RF opcional:** no aplica a esta corrección documental; no sustituye JEV.
- **Depende de:** ninguna
- **Migración:** ninguna
- **Aprobada:** 2026-09-20 (usuario de la sesión)

## 1. Objetivo

Hacer que la skill SDD para Codex conserve el vocabulario y las decisiones que necesita para producir artefactos interoperables con sus adaptadores hermanos, sin convertir diferencias legítimas de runtime en falsa divergencia.

El componente también separa dos controles distintos: el protocolo JEV semántico, obligatorio y ejecutable sin red, y el cribado cuantitativo opcional de TypeSafe, limitado a requisitos funcionales. La propia skill conserva el motivo de ese límite y la evidencia de calibración para que ampliar el script a RNF no vuelva a parecer una corrección inocua.

## 2. Historias de usuario

- **HU-001** — Como autor que alterna entre agentes, quiero IDs con una semántica común para que las referencias cruzadas sobrevivan al cambio de adaptador.
- **HU-002** — Como mantenedor de la skill, quiero encontrar las alternativas descartadas y su motivo antes de modificar el script o la metodología.
- **HU-003** — Como aprobador, quiero saber si el juez fue independiente de instancia y de linaje para interpretar el alcance real de la revisión.

## 3. Requisitos funcionales

| ID | Requisito | Estado |
|---|---|---|
| RF-001 | La skill declara estas familias y significados: `P-N`, principio constitucional materializado como `P1`…`Pn`; `HU-NNN`, historia de usuario; `RF-NNN`, requisito funcional; `RNF-NNN`, requisito no funcional; `R-NNN`, riesgo de alcance en `spec.md`; `D-NNN`, decisión o alternativa descartada; `RE-NNN`, riesgo de ejecución en `plan.md`; `E-NNN-NNN`, enmienda; `T-NNN`, tarea; `H-NNN`, hallazgo; y `B-NNN`, backlog. | Implementado |
| RF-002 | Cada riesgo de ejecución registrado en `plan.md` tiene ID `RE-NNN`, mitigación o control y condición observable. | Implementado |
| RF-003 | Las preguntas abiertas no reutilizan el prefijo `P`; se presentan sin ID estable mientras no exista un prefijo compartido aprobado. | Implementado |
| RF-004 | La skill mantiene `specs/constitution.md`, `specs/README.md` y `specs/001-juicios-jev/{spec,plan,tasks}.md`; el componente conserva `D-001` a `D-006` y el archivo de calibración identificado en el criterio 5. | Implementado |
| RF-005 | `scripts/juzgar.ps1` extrae y puntúa exclusivamente filas RF vigentes. Los RNF, criterios, coherencia conjunta, tareas y evidencia se revisan mediante `references/jev.md`, no mediante ese script. | Implementado |
| RF-006 | Cuando existe capacidad de revisión en otra instancia, el juez JEV se ejecuta en ella. Si el inventario ofrece además un modelo de una familia o proveedor distinto del autor capaz de recibir el contrato de `references/jev.md`, se prefiere ese modelo; en caso contrario se usa otra instancia de Astra y se registra el motivo del respaldo. Si no existe otra instancia, se aplica la pasada separada de RNF-002 y se declara la limitación. | Implementado |
| RF-007 | La evidencia JEV registra el modelo configurado en la invocación, la referencia a esa invocación, `independencia_instancia: sí/no` e `independencia_linaje: sí/no`; nunca atribuye una independencia que no existió. | Implementado |

## 4. Requisitos no funcionales

| ID | Requisito | Estado |
|---|---|---|
| RNF-001 | El bloque `sdd-verificabilidad-rf-2026-09-19-v1` de `references/juicios-typesafe.md` es JSON-equivalente a `evidencia/rubrica-typesafe-v1.json`, incluida la pregunta, los tres niveles y los umbrales `no_verificable: 0.5` y `confianza_aviso: 0.6`. | Implementado |
| RNF-002 | Sin `TYPESAFE_API_KEY` y sin invocar servicios externos, `scripts/juzgar.ps1 -SoloExtraer` completa la extracción; el cribado queda opcional y `references/jev.md` ordena ejecutar JEV como pasada separada en la instancia disponible, declarando si no hubo independencia. | Implementado |
| RNF-003 | La corrección conserva estas adaptaciones de Codex: referencias agrupadas en `methodology.md` y `templates.md`, roles Astra/Sol y el validador `scripts/validate_sdd.py`. | Implementado |

## 5. Criterios de aceptación

1. La lista de IDs de `SKILL.md` y la tabla de `references/methodology.md` contienen las once familias y los significados exactos definidos por RF-001; ambos distinguen `R-NNN` de `RE-NNN`.
2. La plantilla de `plan.md` contiene una tabla con columnas para ID `RE-NNN`, riesgo de ejecución, mitigación o control y condición observable.
3. La sección de preguntas abiertas de la plantilla no tiene columna de ID ni contiene un identificador con prefijo `P`.
4. `references/jev.md` y la tabla de roles contienen la preferencia, el respaldo y los cuatro datos de registro de RF-006 y RF-007. La revisión de este componente conserva además la referencia de invocación y declara independencia de instancia y de linaje.
5. Existen los cinco artefactos de RF-004, `D-001` a `D-006`, y `evidencia/calibracion-aislada-28.json` contiene exactamente 28 entradas —14 `real` y 14 `degradado`— con SHA-256 `96F342FF435D32D1E3FF18CB106EF5C8D4D57B64F29AFF450A12748FD6F0C80D`.
6. Ejecutar `scripts/juzgar.ps1 -Spec specs/001-juicios-jev/spec.md -SoloExtraer` devuelve `estado=extraccion`, `completo=true`, detecta exactamente `RF-001` a `RF-007` y deja vacíos `enviados`, `juzgados` y `fallidos`.
7. `python -X utf8 <skill-creator>/scripts/quick_validate.py <skill-dir>` termina con código 0 y `python scripts/validate_sdd.py <skill-dir> --strict` termina con código 0, cero errores y cero advertencias.
8. Tras la corrección siguen existiendo `references/methodology.md`, `references/templates.md`, la sección de roles Astra/Sol y `scripts/validate_sdd.py`.
9. El último bloque JSON de `references/juicios-typesafe.md`, parseado como objeto, es igual a `evidencia/rubrica-typesafe-v1.json`; la evidencia registra además el SHA-256 del archivo base.

## 6. Riesgos y límites

| ID | Riesgo | Mitigación |
|---|---|---|
| R-001 | Confundir diversidad de linaje con garantía de calidad. | Mantener el contrato JEV, registrar el modelo y tratar la preferencia como cobertura adicional, no como aprobación automática. |
| R-002 | Copiar literalmente la spec de otro adaptador y documentar un comportamiento que Codex no tiene. | Reconstruir esta spec contra los archivos instalados y portar solo decisiones y evidencia compartidas. |
| R-003 | Convertir la autodocumentación en una segunda fuente de verdad incoherente. | Vincular cada requisito a archivos y verificaciones en `plan.md` y `tasks.md`; actualizar mediante enmienda cuando cambie el compromiso. |

## 7. Alternativas descartadas

| ID | Alternativa | Motivo |
|---|---|---|
| D-001 | Ejecutar el cribado mediante un hook automático. | Las puertas son conversacionales y requieren autorización sobre el contenido enviado; un evento de archivo no conoce ese contexto. |
| D-002 | Incrustar la rúbrica TypeSafe en el script. | La rúbrica es una definición discutible y calibrada; separarla permite revisar sus cambios como cambios metodológicos. |
| D-003 | Cachear juicios por texto de requisito. | Una caché puede presentar como actual una respuesta de otro modelo o versión de rúbrica y ocultar la deriva. |
| D-004 | Puntuar también los RNF. | La calibración vigente contiene 14 RF reales y 14 variantes degradadas de esos RF. Los RNF pertenecen a otra población; puntuarlos con los mismos umbrales produciría una medición sin respaldo. |
| D-005 | Automatizar con la misma rúbrica otros juicios SDD. | Clasificar evidencia, alcance, enmiendas o duplicidad son preguntas distintas y necesitan contrato y calibración propios. |
| D-006 | Hacer que el script escriba sus resultados en los documentos. | El cribado informa, no decide ni muta el canon. El agente o la persona registra solo la evidencia que corresponde y conserva la responsabilidad. |
| D-007 | Copiar íntegramente las specs del adaptador de Claude. | Los scripts y contratos operativos difieren; una copia literal daría trazabilidad aparente sobre comportamiento ajeno. |
| D-008 | Exigir siempre otro linaje para JEV. | La disponibilidad no está garantizada y la medición disponible corresponde a revisión adversarial amplia, no a la aplicación aislada de la rúbrica JEV. Se adopta preferencia con respaldo, no bloqueo. |

## 8. Backlog

- **B-001** — Medir el mismo corpus JEV con varios linajes para decidir si la preferencia debe convertirse en requisito.
- **B-002** — Diseñar, si se necesita, un prefijo compartido para preguntas abiertas.

## 9. Preguntas abiertas

| Pregunta | Cuándo se resuelve |
|---|---|
| ¿La revisión adversarial amplia debe convertirse en una puerta separada de JEV en Codex? | Cuando exista una medición reproducible y un mecanismo disponible en este runtime. |
