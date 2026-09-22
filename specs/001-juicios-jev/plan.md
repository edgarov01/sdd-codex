# 001 — Juicios JEV y vocabulario trazable · Plan técnico

## 1. Arquitectura y límites

La corrección afecta documentación ejecutiva de la skill, no el contrato de red ni la rúbrica:

```text
SKILL.md
  ├─ vocabulario y roles
  ├─ references/methodology.md  → reglas completas
  ├─ references/templates.md    → artefactos que generará Codex
  ├─ references/jev.md          → selección y registro del juez
  └─ specs/                     → razones, decisiones y evidencia de la propia skill
```

## 2. Backend e interfaces

| Área/archivo | Cambio | Cubre |
|---|---|---|
| `SKILL.md` | Añadir `P-N` y `RE-NNN`; matizar el rol del juez. | RF-001, RF-006, RF-007 |
| `references/methodology.md` | Definir `RE-NNN` y separar riesgo de alcance `R-NNN` de riesgo de ejecución. | RF-001, RF-002 |
| `references/templates.md` | Numerar riesgos del plan y eliminar `P-001` de preguntas abiertas. | RF-002, RF-003 |
| `references/jev.md` | Preferir diversidad de linaje con respaldo explícito y registro de independencia. | RF-006, RF-007 |
| `specs/001-juicios-jev/` | Conservar decisiones y evidencia de calibración. | RF-004, RF-005 |

## 3. Decisiones

| ID | Decisión | Motivo y consecuencia |
|---|---|---|
| D-009 | `P-N` nombra el patrón; los IDs concretos siguen siendo `P1`, `P2`, etc. | Mantiene compatibles las referencias existentes como `P4` y evita inventar una migración. |
| D-010 | Las preguntas abiertas quedan sin prefijo estable. | Evita ocupar `P` con dos significados sin ampliar unilateralmente el vocabulario compartido. |
| D-011 | La independencia se registra en dos ejes: instancia y linaje. | Una instancia limpia evita contaminación de contexto; otro linaje añade diversidad de errores. Ninguna implica la otra. |

## 4. Pruebas

- Buscar usos de `P-001` y comprobar que no queden en plantillas operativas.
- Buscar `RE-NNN` en el vocabulario, metodología y plantilla de plan.
- Ejecutar `scripts/juzgar.ps1 -SoloExtraer` sobre esta spec y comprobar que detecta únicamente RF vigentes sin red.
- Ejecutar `scripts/validate_sdd.py` con `--strict` sobre la skill.
- Ejecutar `quick_validate.py` de `skill-creator` con Python en modo UTF-8.

## 5. Matriz de verificación para JEV operativo

| Requisito/criterio | Observación esperada | Método | Evidencia que se conservará |
|---|---|---|---|
| RF-001 / criterio 1 | Los dos archivos contienen las once familias, sus significados y la distinción `R`/`RE`. | Lista de comprobación contra RF-001 y búsqueda textual dirigida. | Lista contrastada y coincidencias resumidas en `tasks.md`. |
| RF-002 / criterio 2 | La plantilla contiene las cuatro columnas exigidas y el ejemplo `RE-001`. | Inspección de la tabla de riesgos de ejecución. | Encabezado y fila de ejemplo conservados. |
| RF-003 / criterio 3 | Preguntas abiertas no tiene columna ID ni ningún identificador `P`. | Inspección de sección y búsqueda `P-[0-9]`. | Resultado de búsqueda y encabezado observado. |
| RF-004 / criterio 5 | Existen los cinco artefactos, las seis decisiones y el corpus exacto. | Inventario, conteo por clase y SHA-256. | Rutas, conteos y hash en `tasks.md`. |
| RF-005 / criterio 6 | La extracción detecta exactamente RF-001…RF-007 y el código excluye estados no vigentes antes de construir `$requisitos`. | Ejecutar `-SoloExtraer` sobre esta spec; inspeccionar la comparación con `no_vigente`, la construcción de `$requisitos` y la iteración de la ruta de preguntas. | Campos `estado`, `completo`, cobertura y líneas funcionales resumidas. |
| RF-006, RF-007 / criterio 4 | La política define selección y respaldo; el acta identifica invocación, modelo y ambos ejes. | Lectura cruzada y acta de la revisión independiente. | Resultado JEV con referencia a `/root/jev_sdd_001_operativa`. |
| RNF-001 / criterio 9 | La configuración identificada conserva pregunta, tres niveles y umbrales. | Parsear el último bloque JSON de `juicios-typesafe.md`, compararlo estructuralmente con `evidencia/rubrica-typesafe-v1.json` y calcular el SHA-256 de la base. | Igualdad estructural, hash, ID, número de niveles y umbrales. |
| RNF-002 / criterio 6 | La extracción local completa sin clave ni envíos y JEV conserva una ruta degradada sin independencia. | Ejecutar `-SoloExtraer` en un proceso con `TYPESAFE_API_KEY` ausente; inspeccionar que la rama sale antes de la autorización, lectura de clave e `Invoke-RestMethod`; leer el último párrafo del contrato JEV. | Condición de entorno, JSON de cobertura, orden de ramas y regla degradada resumidos. |
| RNF-003 / criterio 8 | Las tres adaptaciones enumeradas siguen presentes. | Inventario y búsqueda de la tabla de roles. | Rutas existentes y coincidencia de roles. |

## 6. Riesgos de ejecución

| ID | Riesgo de ejecución | Mitigación o control | Condición observable |
|---|---|---|---|
| RE-001 | Reemplazar `P1` por `P-001` rompería referencias históricas como `P4`. | Cambiar solo la declaración del patrón y el uso conflictivo en preguntas. | Las constituciones siguen usando `P1`…`Pn`. |
| RE-002 | Portar decisiones sin comprobar el script de Codex podría documentar un contrato falso. | Verificar cada afirmación contra `juzgar.ps1` y sus referencias. | `-SoloExtraer`, la iteración de `$requisitos` y la lectura del contrato coinciden con la spec. |
| RE-003 | La recomendación de otro linaje podría bloquear JEV donde no exista. | Mantener otra instancia de Astra como respaldo explícito. | El texto contiene una ruta válida sin otro proveedor. |

## 7. Orden de implementación

1. Crear la autodocumentación y someter spec, plan y tareas a JEV independiente.
2. Corregir vocabulario y plantillas.
3. Corregir la política del juez.
4. Ejecutar validaciones, registrar evidencia y cerrar estados.

## Enmienda E-001-001 — Plan de resolución compartida

### Arquitectura

```text
resolver artefacto
  1. %SDD_HOME%/<ruta relativa>
  2. %USERPROFILE%/.sdd/<ruta relativa>
  3. <skill-dir>/<respaldo local>
  4. error con todas las rutas comprobadas
```

El validador y la rúbrica usan la misma precedencia, pero cada uno conserva su ruta relativa y respaldo. `juzgar.ps1` sigue siendo implementación local; solo cambia su lector de configuración.

### Cambios por archivo

| Área/archivo | Cambio | Cubre |
|---|---|---|
| `SKILL.md` | Sustituir la invocación fija del validador por la resolución compartida y documentar el respaldo. | RF-008, RNF-004, criterio 14 |
| `scripts/juzgar.ps1` | Resolver la rúbrica, leer JSON puro o bloque JSON, normalizar campos y emitir la ruta usada. | RF-008 a RF-010, RNF-005, criterios 10 a 13 |
| `references/juicios-typesafe.md` | Actualizar la copia local para que sea equivalente al contrato compartido y explicar su función de respaldo. | RNF-004, criterio 13 |
| `references/jev-typesafe.md` | Documentar precedencia, fuente registrada y comandos offline. | RF-008, RF-010 |
| `scripts/validate_sdd.py` | Conservar sin cambios como respaldo local. | RNF-004, criterio 14 |

### Matriz de verificación

| Requisito/criterio | Observación esperada | Método | Evidencia que se conservará |
|---|---|---|---|
| RF-008 / criterios 10–12 | Cada escenario elige la primera ruta existente y un fallo total enumera todas. | Directorios temporales controlados y ejecución del resolver. | Tabla de escenario, ruta elegida y código de salida. |
| RF-009 / criterio 13 | JSON puro y bloque Markdown producen el mismo objeto normalizado. | Ejecutar `-SoloExtraer` contra ambas fuentes y comparar configuración. | IDs, campos normalizados y resultado de igualdad. |
| RF-010 / criterios 10–11 | La salida contiene ruta e ID de la fuente real. | Inspección del JSON producido. | `rubrica_ruta` y `rubrica_id`. |
| RNF-004 / criterio 14 | Los dos respaldos locales existen y el validador resuelto pasa en estricto. | Inventario, hash y ejecución. | Rutas, hashes y resumen del validador. |
| RNF-004 / criterio 13 | La copia local y el JSON compartido contienen exactamente las mismas claves y valores antes de cualquier normalización del lector. | Parsear el bloque JSON local y el archivo compartido, y comparar recursivamente los objetos originales sin renombrar aliases. | Hashes, objetos originales y resultado de igualdad exacta. |
| RNF-005 / criterio 15 | Ambas versiones de PowerShell extraen sin leer la clave ni usar red y quick_validate pasa. | `scripts/test_shared_contract.ps1`; inspección de que `-SoloExtraer` termina antes de la rama de clave; mock que falla si se invoca red o lectura de clave. | Versiones, casos ejecutados, códigos, orden de ramas y resultados resumidos. |
| Criterio 16 | La cobertura vigente contiene RF-001…RF-010 y ningún ID adicional. | Ejecutar `-SoloExtraer` sobre la spec enmendada. | Listas `detectados`, `enviados`, `juzgados` y `fallidos`. |

### Riesgos de ejecución

| ID | Riesgo de ejecución | Mitigación o control | Condición observable |
|---|---|---|---|
| RE-004 | Una variable `SDD_HOME` vacía o relativa resuelve fuera del lugar esperado. | Tratar vacío como ausente; rechazar cualquier valor no absoluto antes de comprobar archivos. | El caso relativo falla sin seleccionar fuente y las rutas elegidas son absolutas. |
| RE-005 | Windows PowerShell 5.1 interpreta de forma distinta JSON o rutas con caracteres no ASCII. | Leer configuración con UTF-8 explícito y probar una ruta temporal con acentos. | La extracción devuelve el mismo ID y umbrales en 5.1 y 7. |
| RE-006 | Las pruebas alteran o eliminan el `~/.sdd` real. | Ejecutar los escenarios de `~/.sdd`, respaldo y ausencia total en procesos hijos con `HOME` y `USERPROFILE` aislados en directorios temporales; no mover ni renombrar el directorio real. | Los hashes de los artefactos reales no cambian tras la suite. |
| RE-007 | Un directorio compartido parcial mezcla fuentes sin que la prueba lo detecte. | Incluir dos casos: solo validador compartido y solo rúbrica compartida; comprobar la ruta elegida de cada artefacto. | Cada caso selecciona por artefacto la primera ruta existente esperada. |

### Orden de implementación

1. Aprobar esta enmienda después de JEV aislado y conjunto.
2. Implementar el resolver y el lector dual en `juzgar.ps1`.
3. Actualizar prosa y copia local de la rúbrica; mantener el validador local.
4. Crear y ejecutar `scripts/test_shared_contract.ps1` con todos los casos enumerados en el criterio 15, incluidas fuentes parciales y perfiles aislados.
5. Ejecutar validadores, JEV de evidencia y actualizar estados.
