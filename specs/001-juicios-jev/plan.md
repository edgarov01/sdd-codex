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
