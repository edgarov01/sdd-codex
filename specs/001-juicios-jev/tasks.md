# 001 — Juicios JEV y vocabulario trazable · Tareas

Estado: `Pendiente` | `Parcial` | `Implementado`.

## Puerta JEV operativa

Superada el 2026-09-20: 19 PASA, 0 REVISAR, 0 BLOQUEA. Instancia separada `gpt-6-astra`; independencia de instancia: sí; independencia de linaje: no.

## Fase 1 — Autodocumentación

| ID | Tarea | Cubre | Estado |
|---|---|---|---|
| T-001 | Crear constitución, índice y componente as-built con aprobación explícita. | RF-004 | Implementado |
| T-002 | Conservar `D-001` a `D-006`, el archivo de 28 entradas cuyo conteo por clase y SHA-256 coinciden con el criterio 5 y la línea base JSON de RNF-001. | RF-004, RF-005, RNF-001, criterios 5 y 9 | Implementado |
| T-003 | Ejecutar JEV aislado, conjunto y operativo en una instancia distinta; conservar informe para todos los elementos, referencia de invocación, modelo configurado y ambos ejes de independencia; resolver todo `BLOQUEA` y cada `REVISAR` no aceptado explícitamente. | RF-006, RF-007 | Implementado |

## Fase 2 — Vocabulario y plantillas

| ID | Tarea | Cubre | Estado |
|---|---|---|---|
| T-004 | Añadir `P-N` y `RE-NNN` al vocabulario y explicar `R-NNN` frente a `RE-NNN`. | RF-001, RF-002, criterio 1 | Implementado |
| T-005 | Convertir los riesgos técnicos del plan en tabla `RE-NNN`. | RF-002, criterio 2 | Implementado |
| T-006 | Eliminar `P-001` de preguntas abiertas sin introducir un prefijo unilateral. | RF-003, criterio 3 | Implementado |

## Fase 3 — Independencia del juez

| ID | Tarea | Cubre | Estado |
|---|---|---|---|
| T-007 | Documentar el criterio de selección, el respaldo Astra y los cuatro campos de RF-007; terminar cuando la política y el acta de esta ejecución contengan esos datos. | RF-006, RF-007, criterio 4 | Implementado |

## Fase final — Cierre

| ID | Tarea | Cubre | Estado |
|---|---|---|---|
| T-008 | Ejecutar los comandos exactos de criterios 6 y 7 con la condición de entorno de RNF-002; comparar estructuralmente la configuración con la base de RNF-001; conservar comandos, códigos de salida, hash y resultados esperados. | criterios 6, 7 y 9, RNF-001, RNF-002 | Implementado |
| T-009 | Verificar cada fila de la matriz del plan; actualizar a `Implementado` solo los requisitos con la evidencia indicada; comprobar las tres adaptaciones de RNF-003 y ejecutar JEV de evidencia con cero `BLOQUEA` antes del cierre. | Todos | Implementado |

## Evidencia de verificación

### JEV previo — primera pasada

- **Invocación:** `/root/jev_sdd_001_operativa`
- **Modelo configurado:** `gpt-6-astra`
- **Independencia de instancia:** sí
- **Independencia de linaje:** no
- **Resultado:** 6 PASA, 11 REVISAR, 0 BLOQUEA. Se estrecharon obligaciones, líneas base, criterios y matriz antes de implementar; la puerta permanece pendiente de reevaluación.

### JEV previo — puerta operativa superada

- **Invocación:** `/root/jev_sdd_001_operativa`, tercera evaluación
- **Modelo configurado:** `gpt-6-astra`
- **Independencia de instancia:** sí
- **Independencia de linaje:** no; el entorno de subagentes disponible solo ofrecía modelos de la misma familia
- **Resultado:** 19 PASA, 0 REVISAR, 0 BLOQUEA. Implementación autorizada por la puerta JEV.

### Implementación y comprobaciones — 2026-09-20

- `SKILL.md`, `references/methodology.md` y `references/templates.md` declaran las once familias de RF-001, distinguen `R-NNN` de `RE-NNN` y dan a `RE-NNN` mitigación/control y condición observable.
- La sección de preguntas abiertas de la plantilla no tiene columna de ID ni reutiliza `P`; los principios concretos siguen siendo `P1`, `P2`, etc.
- `references/jev.md` y la tabla de roles prefieren otro linaje, conservan otra instancia de Astra como respaldo y exigen modelo, referencia de invocación e independencia de instancia y linaje por separado.
- `python -X utf8 C:\Users\edgar\.codex\skills\.system\skill-creator\scripts\quick_validate.py C:\Users\edgar\.codex\skills\sdd` → código 0, `Skill is valid!`.
- `python scripts/validate_sdd.py <skill-dir> --strict` → código 0, `1 componentes, 0 errores, 0 advertencias`.
- `juzgar.ps1 -Spec specs/001-juicios-jev/spec.md -SoloExtraer`, con `TYPESAFE_API_KEY` ausente en el proceso → `estado=extraccion`, `completo=true`, RF-001…RF-007 detectados y `enviados`, `juzgados`, `omitidos` y `fallidos` vacíos. La rama `-SoloExtraer` termina en las líneas 221–238 antes de autorización, lectura de clave e `Invoke-RestMethod` (líneas 241–276).
- El filtro `no_vigente` se construye antes de la extracción y omite estados coincidentes antes de añadir elementos a `$requisitos`; la ruta de red itera únicamente `$requisitos`.
- El bloque ejecutable de `references/juicios-typesafe.md` es JSON-equivalente a `evidencia/rubrica-typesafe-v1.json`. SHA-256 de la base: `ADE2FA9E6E4E1347ED96B31F61DCF7716983561E436B5B6BDE11B05F5B02DA3A`.
- `calibracion-aislada-28.json` contiene 28 entradas: 14 `real` y 14 `degradado`. SHA-256: `96F342FF435D32D1E3FF18CB106EF5C8D4D57B64F29AFF450A12748FD6F0C80D`.
- Se conservaron `references/methodology.md`, `references/templates.md`, los roles Astra/Sol y `scripts/validate_sdd.py`.

### JEV de evidencia y cierre

- **Invocación:** `/root/jev_sdd_001_operativa`, contraste final
- **Modelo configurado:** `gpt-6-astra`
- **Independencia de instancia:** sí
- **Independencia de linaje:** no
- **Resultado:** 19 PASA, 0 REVISAR, 0 BLOQUEA. El juez confirmó que la evidencia permite cerrar T-009 y el componente.

## Hallazgos

| ID | Severidad | Hallazgo | Estado |
|---|---|---|---|
| H-001 | Media | La plantilla usaba `P-001` para preguntas abiertas mientras `P` designa principios constitucionales. | Cerrado por RF-001 y RF-003. |
| H-002 | Alta | La ausencia de `D-004` junto al script permitió intentar ampliar el cribado a RNF pese a que la calibración solo cubre RF. | Cerrado por RF-004, RF-005 y la evidencia versionada. |

## Backlog

Ver `B-001` y `B-002` en `spec.md`.

## Enmienda E-001-001 — Contrato compartido

### Puerta JEV

Superada el 2026-09-21. Pasadas aislada y conjunta: 12 PASA, 0 REVISAR, 0 BLOQUEA en cada una; matriz operativa sin bloqueos. Enmienda aprobada por el usuario de la sesión el 2026-09-21; implementación autorizada.

| ID | Tarea | Cubre | Estado |
|---|---|---|---|
| T-010 | Ejecutar JEV aislado y conjunto de E-001-001; registrar modelo, invocación e independencia. | Puerta de enmienda | Implementado |
| T-011 | Implementar resolución `SDD_HOME → ~/.sdd → local` y lectura dual de rúbrica en `juzgar.ps1`; emitir ruta e ID reales. | RF-008 a RF-010, criterios 10–13 | Implementado |
| T-012 | Actualizar `SKILL.md`, `jev-typesafe.md` y la copia local de la rúbrica; conservar el validador local. | RNF-004, criterio 14 | Implementado |
| T-013 | Crear y ejecutar `scripts/test_shared_contract.ps1` en PowerShell 5.1 y 7 con todos los casos del criterio 15; conservar por caso fuente esperada/real, resultado, código y prueba de que no se leyó clave ni se invocó red. | RNF-005, criterios 10–15 | Implementado |
| T-014 | Ejecutar quick_validate, criterio 16, validador SDD resuelto y JEV de evidencia; resolver todo hallazgo y satisfacer cada fila de la matriz antes de actualizar estados e índice. | Todos | Implementado |

### Evidencia JEV previa a aprobación — 2026-09-21

- **Invocación:** `/root/jev_sdd_shared_contract`, reevaluación tras corregir línea base, cobertura, aliases y matriz.
- **Modelo configurado:** `gpt-6-astra`.
- **Independencia de instancia:** sí.
- **Independencia de linaje:** no acreditada.
- **Pasada aislada:** 12 PASA, 0 REVISAR, 0 BLOQUEA.
- **Pasada conjunta:** 12 PASA, 0 REVISAR, 0 BLOQUEA.
- **Puerta operativa:** superada después de exigir igualdad exacta de los objetos originales para RNF-004 y reservar la normalización de aliases para RF-009.
- **Aprobación humana:** 2026-09-21 (usuario de la sesión).

### Implementación, pruebas y cierre — 2026-09-21

- **Construcción:** agente principal `/root`; **revisión independiente:** `/root/sdd_jev_constructor_review`. La revisión final terminó sin hallazgos bloqueantes ni revisables después de cubrir `SDD_HOME=~\relative`, aliases fraccionarios, sobre JSON, acta del validador y limpieza estricta de temporales.
- `scripts/run_validate_sdd.py` y `scripts/juzgar.ps1` resuelven cada artefacto por `SDD_HOME → ~/.sdd → local`; `juzgar.ps1` conserva la ruta y el ID reales, lee JSON puro o el bloque Markdown y normaliza ambos esquemas de aliases.
- `scripts/test_shared_contract.ps1` terminó con código 0 tanto invocado desde Windows PowerShell 5.1 como desde PowerShell 7. El acta `evidencia/contrato-compartido-2026-09-21.json` conserva 42 casos, versiones 5.1.26100.9444 y 7.6.5, fuentes esperadas/reales, códigos, mocks fail-fast de clave/red, objetos originales, configuraciones normalizadas, cobertura y hashes. SHA-256 vigente del acta: `9A786ED77D1A984A7BBDB5015D108F4AE1B3C2D265F36F47BC8DD396B71C24D4`.
- `quick_validate.py` → código 0, `Skill is valid!`; validador resuelto con `--strict` → código 0, `1 componentes, 0 errores, 0 advertencias`. Los validadores compartido y local conservan SHA-256 `5829132B9F840C56040713633F841E592202B8150CC674D8D9658A44BC914BA6`.
- La rúbrica compartida tiene SHA-256 `2EAFB42AA44C43DA1C091A79E67D6FF714625AB089ADADB81AD9BFD9D0824288`; el respaldo Markdown, `4A514DFE0DBAFEF50569712FF61618F7985E22C5D00DEBC1F40BF1E9ECAF9797`. Sus objetos JSON originales son iguales antes de normalizar aliases.
- Criterio 16: RF-001…RF-010 exactos; `enviados`, `juzgados` y `fallidos` vacíos; `completo=true`; ruta compartida e ID `sdd-verificabilidad-rf-2026-09-20-v1` preservados.

### JEV de evidencia final

- **Invocación:** `/root/jev_sdd_shared_contract`, revisión final de evidencia.
- **Modelo configurado:** `gpt-6-astra`.
- **Independencia de instancia:** sí.
- **Independencia de linaje:** no.
- **Resultado:** pasadas aislada, conjunta y de evidencia con 12 PASA, 0 REVISAR, 0 BLOQUEA; puertas operativa y de evidencia superadas. No quedaron hallazgos que impidan el cierre.

### Corrección de reproducibilidad de T-013 — 2026-09-22

- **Construcción:** `/root/sdd_jev_constructor_review` en rol Sol, limitado a `scripts/test_shared_contract.ps1`; **revisión y evidencia:** `/root`. No se modificaron `juzgar.ps1`, `run_validate_sdd.py` ni la spec.
- El arnés decodifica explícitamente como UTF-8 las tuberías redirigidas de los procesos hijos. El comando `cd ~/.codex/skills/sdd && powershell -NoProfile -ExecutionPolicy Bypass -File scripts/test_shared_contract.ps1`, ejecutado desde Git Bash, terminó con código 0; los tres casos cuya fuente contiene `contrato-á` conservaron `á` tanto en el valor esperado como en el real.
- La suite detecta Windows PowerShell 5.1 y PowerShell 7 por separado. Ejecuta `6 + 18 × motores disponibles` casos y el acta declara motores cubiertos, motores sin cubrir, 42 casos planificados y casos efectivamente ejecutados. Con ambos motores ejecutó 42 de 42; al ocultar `pwsh` ejecutó 24 de 42, terminó con código 0 y registró PowerShell 7 como `sin_cubrir`.
- El acta fue regenerada desde Git Bash con 42 casos ejecutados, ambos motores cubiertos y SHA-256 `9A786ED77D1A984A7BBDB5015D108F4AE1B3C2D265F36F47BC8DD396B71C24D4`.
- **JEV de evidencia:** `/root/jev_sdd_shared_contract`, modelo configurado `gpt-6-astra`, independencia de instancia: sí, independencia de linaje: no; 4 PASA, 0 REVISAR, 0 BLOQUEA para codificación, denominador de motores, reproducción Git Bash y preservación de los scripts operativos.
