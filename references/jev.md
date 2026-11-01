# JEV — Juicio de Especificación Verificable

JEV es una revisión semántica independiente que juzga si un requisito, criterio o tarea permite distinguir objetivamente entre cumplimiento y fallo. No evalúa si el código ya cumple, no sustituye pruebas y no aprueba el alcance en nombre del usuario.

En esta skill, **JEV** nombra el protocolo completo descrito aquí. El modelo **Jev** de TypeSafe es solo un cribado cuantitativo opcional: no satisface por sí mismo ninguna puerta de este protocolo. Cuando se use, seguir [jev-typesafe.md](jev-typesafe.md) y mantener independientes la entrada y las conclusiones del juez semántico.

## Cuándo ejecutarlo

JEV es obligatorio en estas puertas:

1. **Antes de solicitar la aprobación de una spec.** Evaluar todos los RF, RNF y criterios de aceptación del borrador.
2. **Después de preparar plan y tareas, antes de implementar.** Confirmar que cada requisito tiene un oráculo y un método de verificación, y que cada tarea tiene una condición observable de terminación.
3. **Antes de aprobar una enmienda.** Evaluar primero el texto nuevo de forma aislada y después junto con la spec vigente.
4. **Antes del cierre técnico.** Contrastar la spec vigente, incluidas sus enmiendas, con las verificaciones y evidencias registradas.

Ejecutarlo también como diagnóstico cuando el constructor no pueda decidir qué resultado espera la spec, dos implementaciones incompatibles parezcan satisfacerla, no se pueda escribir una aserción sin inventar comportamiento o una prueba solo demuestre que «algo ocurrió».

Al incorporar SDD a un proyecto existente, usar JEV una vez en modo auditoría para priorizar deuda documental. Este análisis no reabre ni cambia automáticamente requisitos aprobados.

## Modos de evaluación

Usar dos pasadas complementarias sobre una spec:

- **Aislada:** presentar un solo RF, RNF o criterio, con el mínimo contexto de dominio imprescindible. Detecta texto que solo parece preciso porque el lector rellena huecos usando el resto del documento.
- **Conjunta:** presentar el componente completo. Detecta contradicciones, duplicados, dependencias implícitas y criterios que no cubren los requisitos.

Para plan y tareas usar una tercera pasada **operativa**, centrada en la cadena:

```text
requisito → observación esperada → método de verificación → evidencia conservada
```

Para el cierre usar una pasada **de evidencia**, que determine si lo registrado demuestra el contenido y el efecto exigidos, no solo la existencia de archivos, filas, llamadas o tests verdes.

## Qué debe juzgar

Para cada elemento, comprobar:

1. condición, estímulo o contexto de aplicación;
2. comportamiento o resultado esperado;
3. resultado observable desde una interfaz o límite definido;
4. oráculo que separa aprobado de fallido;
5. error, degradación o ausencia relevante, cuando aplique;
6. alcance suficientemente acotado para una verificación;
7. clasificación correcta: un principio, riesgo, decisión, objetivo o nota de alcance no debe llevar ID de RF/RNF solo para parecer ejecutable.

Señalar términos subjetivos sin definición observable, entre ellos «adecuado», «intuitivo», «robusto», «explicar», «fácil» o «no sugerir». El término no es un defecto por sí solo si el mismo texto define su medición u observación.

## Escala y salida

Puntuar la verificabilidad global de cada elemento de `0` a `2`:

- `0`: no verificable; falta el resultado observable o no existe oráculo.
- `1`: parcialmente verificable; la intención se entiende, pero faltan condiciones, límites o criterios de decisión.
- `2`: verificable; una persona independiente puede diseñar una comprobación y decidir su resultado sin inventar comportamiento.

La puntuación sirve para ordenar la revisión, no para aprobar mecánicamente. Acompañarla de confianza entre `0` y `1` y de este veredicto:

- `BLOQUEA`: no hay resultado observable, no hay oráculo, el elemento mezcla obligaciones incompatibles o está clasificado en el artefacto equivocado.
- `REVISAR`: existe una comprobación parcial, pero quedan decisiones materiales implícitas.
- `PASA`: el elemento admite una comprobación independiente y determinista dentro de su alcance.

Devolver una fila por elemento:

| ID | Puntuación | Confianza | Veredicto | Defecto o fortaleza | Observación que lo demuestra | Reformulación mínima |
|---|---:|---:|---|---|---|---|

No proponer una reformulación que amplíe el alcance o elija una decisión de producto no tomada. Cuando falte esa decisión, formular la pregunta concreta para el usuario.

## Contrato de invocación

Cuando el entorno exponga una herramienta o skill capaz de ejecutar este protocolo completo, invocarla con el texto fuente sin resumir y solicitar la salida anterior. No tratar una herramienta como JEV completo solo porque su producto o modelo se llame Jev.

Si existe `collaboration.spawn_agent` pero no una herramienta JEV dedicada, crear un juez independiente en contexto limpio con `fork_turns: "none"` y un nombre como `jev_<componente>_<puerta>`. Si el inventario ofrece un modelo de una familia o proveedor distinto del autor capaz de cumplir este contrato, preferirlo; los linajes distintos tienden a fallar de forma distinta. Si no existe, usar otra instancia con `model: "gpt-6.1-sol"` en esfuerzo `high` (nunca `gpt-6-astra`: regla del usuario del 2026-10-31). El encargo debe identificar los archivos fuente, incluir solo el contexto de dominio imprescindible, prohibir ediciones y pedir el formato de salida de esta referencia. La instancia autora conserva la decisión final y comprueba que el juez evaluó todos los IDs.

No delegar JEV al constructor que implementó el comportamiento ni entregar al juez la solución preferida, los hallazgos esperados o las conclusiones del autor. Si no existe ninguna capacidad independiente, ejecutar el mismo juicio como una pasada separada y declarar que no hubo independencia de instancia.

La solicitud mínima es:

```text
Actúa como JEV. Evalúa exclusivamente la verificabilidad del texto adjunto, no su conveniencia ni su implementación. Haz una pasada aislada por cada RF, RNF y criterio, y luego una pasada conjunta. Para cada elemento devuelve ID, puntuación 0–2, confianza 0–1, veredicto PASA/REVISAR/BLOQUEA, evidencia textual del juicio y reformulación mínima sin ampliar alcance. Señala los elementos que pertenecen a principios, riesgos, decisiones u objetivos en vez de RF/RNF.
```

La ausencia de una instancia independiente no autoriza a omitir JEV: ejecutar la revisión separando explícitamente el rol de autor del rol de juez y registrar la limitación.

## Efecto sobre el ciclo

- Una spec no aprobada se corrige directamente y se vuelve a evaluar.
- No solicitar aprobación mientras exista un `BLOQUEA` sin resolver o sin una decisión explícita del usuario sobre su reclasificación.
- Un `REVISAR` exige resolver la ambigüedad o dejar documentada la decisión humana antes de aprobar.
- JEV no puede emitir la aprobación humana.
- En una spec ya aprobada, no reescribir el requisito silenciosamente: registrar un `H-NNN` y tramitar una enmienda si cambia el compromiso.
- En cierre, un elemento obligatorio sin oráculo o sin evidencia correspondiente no puede quedar `Implementado`.

## Evidencia que se conserva

La pasada previa a la aprobación ocurre antes de que exista `tasks.md`: registrarla en los metadatos de `spec.md` con fecha, modalidades, cantidad de elementos por veredicto e IDs que no pasaron. Registrar en `tasks.md` las pasadas operativa, diagnóstica y de cierre con la misma información.

Conservar el razonamiento detallado solo para hallazgos o decisiones que afecten el componente; evitar pegar salidas extensas sin consecuencia.

Si se usó una herramienta, skill, modelo o subagente independiente, registrar el modelo configurado y una referencia a la invocación. Declarar por separado `independencia_instancia: sí/no` e `independencia_linaje: sí/no`; una no implica la otra. Si no existe otra instancia, ejecutar una pasada separada, registrar ambas como `no` y explicar la limitación. No atribuir independencia a una revisión realizada por la misma instancia sin separación de rol.
