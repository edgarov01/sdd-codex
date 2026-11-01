---
name: sdd
description: Gestiona desarrollo guiado por especificaciones (Specification-Driven Development) con constitución, componentes numerados, artefactos trazables y juicio JEV de verificabilidad. Usar cuando Codex deba iniciar SDD, convertir una idea o incidente en una especificación aprobable, planificar e implementar contra RF/RNF, auditar código, registrar evidencia de cierre o tramitar enmiendas sin perder el historial.
---

# SDD

Aplicar una cadena verificable de intención a evidencia:

`constitución → spec aprobada → plan → tareas → código → verificación → estados`

Tratar cada documento como un instrumento de trabajo vivo. Evitar documentación ceremonial: cada requisito debe influir en diseño, tareas o aceptación.

## JEV: puerta semántica de verificabilidad

JEV (Juicio de Especificación Verificable) es obligatorio antes de solicitar aprobación de una spec, antes de implementar el plan y las tareas, antes de aprobar una enmienda y antes del cierre técnico. También se activa si durante la construcción no puede determinarse el resultado esperado sin inventar comportamiento.

JEV no aprueba alcance, no comprueba el código y no sustituye pruebas. Evalúa si RF, RNF, criterios y condiciones de terminación tienen observaciones y oráculos suficientes. Leer y aplicar [references/jev.md](references/jev.md) cada vez que se alcance una de esas puertas. Si existe una herramienta o skill JEV, invocarla; si no, ejecutar su protocolo como una revisión separada y registrar la limitación.

### Cribado cuantitativo opcional con TypeSafe Jev

El modelo comercial **Jev** de TypeSafe no equivale al protocolo **JEV** de esta skill. Puede aportar un cribado aislado y cuantitativo de requisitos funcionales, pero no evalúa RNF, criterios, coherencia conjunta, tareas ni evidencia, y no devuelve los veredictos ni reformulaciones del protocolo canónico.

Usarlo solo cuando el usuario o el proyecto autorice enviar el texto de los RF al servicio externo y exista `TYPESAFE_API_KEY`. Leer [references/jev-typesafe.md](references/jev-typesafe.md) y ejecutar `scripts/juzgar.ps1 -Spec <ruta> -Online`; el modificador `-Online` expresa la autorización operativa y evita envíos accidentales. Usar `-SoloExtraer` para auditar cobertura sin red. La rúbrica se resuelve mediante `SDD_HOME → ~/.sdd →` copia local; [references/juicios-typesafe.md](references/juicios-typesafe.md) explica el contrato y conserva el respaldo.

El orden es `cribado opcional → revisión de extracción y avisos → JEV semántico completo`. Dar al juez semántico el texto fuente sin las puntuaciones ni conclusiones del cribado para no sesgar su revisión; conciliar ambos resultados después. Un resultado no disponible, parcial o sin requisitos válidos no significa que la spec haya pasado y nunca elimina una puerta JEV. Registrar el cribado previo a la aprobación en los metadatos de `spec.md`, no en un `tasks.md` todavía inexistente.

## Roles de modelos: solo Sol, nunca Astra

**Regla del usuario (2026-10-31): nunca usar `gpt-6-astra`**, en ningun papel: ni arquitecto, ni revisor, ni constructor, ni juez JEV, ni subagente. Por ahora solo `gpt-6.1-sol`: esfuerzo `medium` para programar y `high` para las revisiones adversariales. Si un encargo, una herramienta o un selector propone Astra (o "Default", que puede elegirlo), usar `gpt-6.1-sol` y decirlo en el resultado. Las menciones a Astra en `specs/001-juicios-jev/` son historia y no se aplican.

| Rol | Modelo | Responsabilidad |
|---|---|---|
| Arquitecto y revisor | Sol (`gpt-6.1-sol`), esfuerzo `high` | Analizar el problema; mantener constitucion y spec; despues de la aprobacion, definir arquitectura, interfaces, plan y tareas; revisar cambios y evidencia (revision adversarial); decidir el cierre tecnico. |
| Constructor | Sol (`gpt-6.1-sol`), esfuerzo `medium` | Implementar las tareas definidas, escribir y ejecutar las pruebas pertinentes, corregir hallazgos y registrar evidencia de construccion en tasks.md. |
| Juez JEV | Preferentemente un linaje distinto; si no esta disponible, otra instancia de Sol (`gpt-6.1-sol`, `high`) | Evaluar verificabilidad sin recibir la solucion preferida ni las conclusiones del autor; devolver puntuacion, confianza, veredicto y reformulacion minima; registrar modelo configurado, referencia de invocacion, independencia de instancia e independencia de linaje. |

### Coordinacion y entrega

1. El arquitecto prepara la especificacion. La aprobacion del alcance corresponde al usuario: una revision del modelo no la sustituye. Conservar cualquier aprobacion explicita ya recibida; no pedirla otra vez por cambiar de modelo.
2. Con la spec aprobada, el arquitecto prepara plan y tareas. Entrega al constructor el componente, los RF/RNF y T-NNN asignados, archivos que puede editar, interfaces, restricciones y criterios de verificacion.
3. El constructor construye dentro de ese alcance y devuelve archivos cambiados, tareas atendidas, comandos/resultados de pruebas, diferencias y bloqueos. No cambia requisitos ni decisiones arquitectonicas materiales por su cuenta: presenta el hallazgo al arquitecto. Una ampliacion de alcance sigue la puerta humana de enmiendas.
4. El revisor revisa codigo contra spec y evidencia. Devuelve hallazgos concretos al constructor para corregir; cierra solo cuando estan cubiertos los criterios obligatorios. El constructor actualiza la evidencia de sus tareas; el arquitecto mantiene el estado global coherente con la revision.
5. Evitar ediciones simultaneas del mismo archivo. Antes de cada delegacion, asignar un propietario de los archivos compartidos, incluidos spec.md, plan.md y tasks.md. El arquitecto puede revisar dependencias o preparar aceptacion mientras el constructor trabaja en archivos separados.

### Seleccion efectiva del modelo

Esta skill permite delegar entre arquitecto y constructor cuando las herramientas disponibles lo permitan. Usar subagentes para trabajo acotado dentro de la tarea actual; no crear nuevas tareas visibles al usuario salvo que este las solicite.

La skill no cambia el modelo de una conversacion ya iniciada. Si el modelo actual no es `gpt-6.1-sol` o no se puede identificar, no afirmar que es Sol; coordinar los roles mediante seleccion explicita cuando sea posible.

En entornos con `collaboration.spawn_agent`, seleccionar siempre `model: "gpt-6.1-sol"` (nunca `gpt-6-astra` ni el modelo por defecto), con el esfuerzo del rol, y usar `fork_turns: "none"` con un encargo autosuficiente, o una cantidad acotada compatible con el selector de modelo. Delegar solo subtareas concretas y compatibles con las restricciones de la herramienta. Si no se puede elegir `gpt-6.1-sol`, no delegar: hacer la subtarea en la conversacion actual y declararlo.

Para el juez JEV, usar siempre una instancia distinta del autor cuando exista esa capacidad. Si el inventario de herramientas ofrece un modelo de una familia o proveedor distinto capaz de cumplir el contrato de [references/jev.md](references/jev.md), preferirlo para añadir diversidad de errores. Si no existe, usar otra instancia de `gpt-6.1-sol`. Si tampoco existe otra instancia, ejecutar la pasada separada prevista por JEV y declarar la limitación. Registrar el modelo configurado, la referencia a la invocación y por separado si hubo independencia de instancia y de linaje.

Si el entorno no ofrece uno de los modelos o no permite seleccionarlo, explicar la limitacion y continuar el trabajo que si pueda realizarse en el rol disponible. Pedir una decision al usuario solo si la ausencia impide el siguiente paso requerido. No cambiar configuraciones globales ni instalar herramientas para forzar esta distribucion.

Registrar en plan.md los roles y modelos efectivamente utilizados, y en tasks.md quien construyo y quien reviso cuando exista delegacion. Distinguir siempre asignacion prevista de ejecucion real; no atribuir trabajo a un modelo que no se invoco.

## Seleccionar la operación

- **Iniciar SDD:** crear `specs/constitution.md` y `specs/README.md` si el proyecto aún no tiene el sistema.
- **Especificar:** transformar una necesidad, idea o incidente en `spec.md`.
- **Planificar:** producir `plan.md` para una spec ya aprobada.
- **Desglosar:** producir `tasks.md` trazable a RF/RNF y criterios.
- **Implementar:** ejecutar tareas aprobadas, probar y actualizar estados con evidencia.
- **Auditar:** comparar código, pruebas y comportamiento con la spec; registrar hallazgos.
- **Enmendar:** agregar requisitos correctivos sin reescribir la historia.
- **Aparcar una idea:** documentarla sin autorizar implementación.

Leer [references/methodology.md](references/methodology.md) para las reglas completas. Leer [references/templates.md](references/templates.md) al crear o reestructurar artefactos.

## 1. Reconstruir el contexto antes de escribir

1. Leer las instrucciones del repositorio (`AGENTS.md`, `CLAUDE.md` o equivalentes).
2. Leer la constitución, el índice de specs y los componentes relacionados.
3. Inspeccionar el código, pruebas, modelo de datos y comandos de verificación relevantes.
4. Revisar el estado real del repositorio. Preservar cambios del usuario y no asumir que documentos antiguos describen fielmente el código.
5. Identificar restricciones, dependencias, decisiones previas, siguiente ID de componente y, si aplica, siguiente migración realmente libre.

Si el proyecto ya contiene specs, ejecutar JEV una vez en modo auditoría para identificar deuda documental; no alterar automáticamente texto aprobado.

No copiar reglas particulares de otro proyecto como si fueran universales. Extraer el patrón y adaptar nombres, stack, políticas y niveles de riesgo al nuevo contexto.

## 2. Mantener los artefactos canónicos

Usar esta estructura salvo que el repositorio ya tenga una convención equivalente:

```text
specs/
  constitution.md
  README.md
  NNN-nombre-corto/
    spec.md
    plan.md
    tasks.md
```

- `constitution.md`: principios no negociables y precedencia.
- `README.md`: índice, alcance, fase, estado, dependencias y orden recomendado.
- `spec.md`: qué se necesita y por qué.
- `plan.md`: cómo se construirá y qué decisiones se tomaron.
- `tasks.md`: unidades ejecutables, cobertura, estado y evidencia.

Usar IDs estables: `P-N`, principio constitucional materializado como `P1`, `P2`, etc.; `HU-NNN`, historia de usuario; `RF-NNN`, requisito funcional; `RNF-NNN`, requisito no funcional; `R-NNN`, riesgo de alcance en `spec.md`; `D-NNN`, decisión o alternativa descartada; `RE-NNN`, riesgo de ejecución en `plan.md`; `T-NNN`, tarea; `B-NNN`, backlog; `H-NNN`, hallazgo; y `E-NNN-NNN`, enmienda. No renumerar IDs publicados solo por estética.

## 3. Escribir y aprobar la spec

Hacer que `spec.md` incluya:

1. Metadatos: fase, estado, aprobación, dependencias y efecto de esquema si existe.
2. Objetivo basado en el problema observable, no en la solución favorita.
3. Historias de usuario.
4. Requisitos funcionales `RF-NNN` verificables.
5. Requisitos no funcionales `RNF-NNN` medibles o comprobables.
6. Criterios de aceptación end-to-end.
7. Riesgos y mitigaciones.
8. Alternativas descartadas con motivo.
9. Backlog y preguntas abiertas fuera del compromiso actual.

No inventar aprobación, nombre de aprobador ni fecha. La puerta canónica es:

```markdown
- **Aprobada:** YYYY-MM-DD (persona)
```

Si falta aprobación, dejar la spec en `Pendiente` y detener la progresión a implementación. Presentar al usuario las decisiones materiales que necesitan confirmación. Una petición explícita posterior de aprobar satisface la puerta; registrarla en el documento.

Para ideas útiles pero inmaduras, crear solo la spec en un aparcadero fuera de la secuencia normal (por ejemplo `999-*`), marcarla **no aprobada** y no crear `plan.md` ni `tasks.md` hasta promoverla.

Antes de presentar la spec al usuario para aprobación, ejecutar las pasadas aislada y conjunta de JEV. Resolver los veredictos `BLOQUEA`; un `REVISAR` requiere aclaración o una decisión humana documentada. JEV nunca emite la aprobación.

## 4. Derivar plan y tareas

Crear `plan.md` solamente después de la aprobación. Vincular arquitectura, modelo de datos, interfaces, módulos, migraciones, seguridad, pruebas, riesgos de ejecución `RE-NNN` y orden de implementación con los RF/RNF. Cada `RE-NNN` registrado debe incluir mitigación o control y condición observable. Registrar decisiones como `D-NNN` y explicar por qué se descartaron opciones relevantes.

Crear `tasks.md` después del plan:

- Dividir por fases o cortes verticales que entreguen valor verificable.
- Asignar `T-NNN`, descripción concreta, cobertura y estado.
- Hacer que cada RF/RNF tenga al menos una tarea y que cada criterio tenga una verificación.
- Separar pruebas automatizadas, comprobaciones manuales y verificaciones en vivo.
- Incluir una fase de cierre: suite, tipos/build/lint, aceptación, actualización de estados e índice.
- Mantener backlog fuera de las tareas comprometidas.

Preferir tareas que describan una condición observable. Evitar “hacer backend” o “terminar UI” sin archivos, comportamiento o criterio.

Después de completar plan y tareas, ejecutar la pasada operativa de JEV. No entregar trabajo al constructor mientras falte la cadena `requisito → observación → método → evidencia` para un requisito obligatorio.

## 5. Implementar con trazabilidad

1. Ejecutar tareas en el orden del plan, salvo que nueva evidencia justifique cambiarlo.
2. Añadir o ajustar pruebas junto con cada comportamiento.
3. Actualizar estados `Pendiente → Parcial → Implementado` solo con evidencia.
4. Registrar comandos, resultados relevantes, pruebas manuales y limitaciones reales en `tasks.md`.
5. Actualizar el encabezado de `spec.md` y la fila de `specs/README.md` al cambiar el estado global.
6. No cerrar una tarea manual por inferencia a partir de una prueba automatizada.
7. Si no puede escribirse una aserción sin inventar comportamiento, dos implementaciones incompatibles parecen válidas o la prueba solo demuestra que algo ocurrió, detener esa tarea y ejecutar JEV como diagnóstico.

El código es la verdad de lo que existe; la spec es la verdad de lo aprobado. Si divergen, no ocultar la discrepancia: describirla, decidir si se corrige el código o se enmienda la spec y mantener el requisito incumplido como deuda hasta resolverlo.

## 6. Auditar y cerrar

Auditar en ambos sentidos:

- `spec → código/pruebas`: comprobar cada RF, RNF y criterio.
- `código → spec`: detectar comportamiento, esquema, decisiones o límites no documentados.

Registrar hallazgos `H-NNN` con severidad, evidencia y estado. Probar el contenido y efecto, no solo la existencia de filas, archivos o llamadas. Distinguir:

- **Implementado:** comportamiento y aceptación completos.
- **Parcial:** existe una parte útil, pero falta cobertura o aceptación.
- **Pendiente:** no existe o no fue aprobado.

No declarar el componente cerrado mientras queden criterios obligatorios pendientes. Puede estar “implementado en código” y conservar una aceptación manual pendiente si se expresa con precisión.

Antes del cierre, ejecutar la pasada de evidencia de JEV sobre la spec vigente y sus enmiendas. Un requisito obligatorio sin oráculo o sin evidencia correspondiente no puede quedar `Implementado`. En una spec aprobada, registrar el defecto como `H-NNN` y tramitar una enmienda en lugar de reescribir el requisito silenciosamente.

El validador es un contrato compartido entre adaptadores. Resolverlo mediante `SDD_HOME → ~/.sdd →` copia local y ejecutar, cuando exista Python:

```bash
python <skill-dir>/scripts/run_validate_sdd.py <project-root>
```

Usar `--strict` para convertir advertencias de trazabilidad en fallos. `run_validate_sdd.py --resolve-only` muestra la ruta seleccionada. Un `SDD_HOME` no vacío debe ser absoluto; si no aparece ningún validador, informar todas las rutas comprobadas. `scripts/validate_sdd.py` permanece como respaldo local. El validador es un apoyo estructural; no sustituye la revisión semántica.

## 7. Tramitar enmiendas e incidentes

No borrar decisiones pasadas para que el documento parezca lineal. Para un cambio correctivo:

1. Documentar evidencia y causa raíz.
2. Añadir `E-<componente>-<secuencia>` a la spec con estado y aprobación propios.
3. Agregar RF/RNF y criterios nuevos sin reciclar IDs.
4. Extender el plan con la solución y alternativas.
5. Añadir tareas nuevas y evidencia de verificación.
6. Actualizar el índice si cambia alcance, estado, dependencias o migración.

Ejecutar JEV sobre el texto nuevo antes de pedir aprobación de la enmienda: primero de forma aislada y después junto con la spec vigente.

Una spec `as-built` es una excepción para incidentes ya corregidos o trabajo previo autorizado. Marcarla explícitamente, explicar por qué no fue prospectiva y reconstruir evidencia verificable. No usar `as-built` para eludir la aprobación normal.

## 8. Entregar el resultado

Resumir al usuario:

- artefactos creados o modificados;
- decisiones que requieren aprobación;
- estado real y puerta siguiente;
- trazabilidad o validaciones ejecutadas;
- resultado de las puertas JEV y cualquier ID que no haya pasado;
- tareas o criterios todavía pendientes.

Si la metodología obliga a pausar por falta de aprobación, explicarlo de forma breve y pedir la aprobación concreta; no continuar a código.
