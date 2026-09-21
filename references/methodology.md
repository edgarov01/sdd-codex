# Metodología SDD trazable

## Contenido

1. Principios
2. Fuentes de verdad
3. Ciclo de vida
4. Identificadores
5. Calidad de una spec
6. Calidad de un plan
7. Calidad de las tareas
8. Estados y evidencia
9. Auditoría
10. Enmiendas e incidentes
11. Antipatrones

## 1. Principios

### Prospectiva por defecto

Definir el comportamiento antes del código. La secuencia normal es:

```text
necesidad → aclaración → spec → aprobación → plan → tareas → implementación → aceptación
```

La aprobación es una decisión humana, no una conclusión del agente. No fabricar la línea de aprobación.

### Trazabilidad bidireccional

Cada requisito debe llegar a tareas, pruebas y evidencia. Cada comportamiento material del código debe tener respaldo en un requisito o una enmienda. La matriz no necesita ser un documento separado: la columna `Cubre` de `tasks.md` puede cumplir esa función.

### Evidencia sobre declaraciones

“Implementado” requiere observar el efecto. Contar registros no prueba su contenido; un build verde no prueba un flujo de usuario; un mock no prueba una integración real. Elegir la evidencia proporcional al riesgo.

### Historia preservada

Conservar decisiones, alternativas y hallazgos que evitan repetir debates o errores. Corregir documentos obsoletos, pero no borrar la explicación de cómo cambió el alcance.

### Alcance disciplinado

Separar el compromiso actual del backlog. Una buena spec dice qué no hará y qué preguntas siguen abiertas.

## 2. Fuentes de verdad

| Pregunta | Fuente principal |
|---|---|
| ¿Qué reglas nunca debe violar el proyecto? | `constitution.md` |
| ¿Qué fue aprobado? | `spec.md` y sus enmiendas aprobadas |
| ¿Cómo se decidió construirlo? | `plan.md` |
| ¿Qué falta y qué se verificó? | `tasks.md` |
| ¿Qué existe realmente hoy? | código, datos, ejecución y pruebas |
| ¿Cuál es el mapa global? | `specs/README.md` |

Si código y spec divergen, el código describe el estado real, pero no convierte automáticamente la divergencia en una decisión aprobada. Registrar la deuda y resolverla corrigiendo el código o aprobando una enmienda.

## 3. Ciclo de vida

### Iniciar el sistema

1. Extraer entre 5 y 12 principios no negociables del producto y del entorno.
2. Numerarlos `P1`, `P2`, etc. —instancias del patrón canónico `P-N`— y declarar que prevalecen ante conflicto.
3. Crear el índice de componentes con ID, alcance, fase, estado y dependencias.
4. Definir el formato de aprobación y los estados.

La constitución debe contener restricciones duraderas: privacidad, arquitectura, compatibilidad, seguridad, responsabilidad humana o disciplina de pruebas. No llenarla con detalles de una sola pantalla.

### Especificar

1. Investigar el problema y el sistema existente.
2. Separar necesidad de solución.
3. Identificar decisiones de producto que no deben asumirse.
4. Redactar resultados observables.
5. Revisar conflictos con constitución y componentes relacionados.
6. Ejecutar JEV en pasadas aislada y conjunta, y corregir defectos de verificabilidad.
7. Solicitar aprobación explícita.

### Planificar

1. Mapear RF/RNF a arquitectura y archivos probables.
2. Diseñar datos, interfaces, límites y fallos.
3. Elegir alternativas y documentar sus motivos.
4. Registrar como `RE-NNN` cada riesgo de ejecución identificado, con mitigación o control y condición observable.
5. Diseñar pruebas antes del desglose.
6. Ordenar cortes que den valor y reduzcan riesgo temprano.
7. Después de crear las tareas, ejecutar JEV operativo sobre la cadena requisito, observación, método y evidencia antes de implementar.

### Implementar

1. Empezar por las tareas irreversibles o de mayor riesgo solo si su diseño está resuelto.
2. Mantener servicios o unidades de negocio probables de probar sin toda la aplicación cuando el stack lo permita.
3. Probar invariantes y contenido, no solo caminos felices.
4. Actualizar estado y evidencia durante el trabajo, no al final de memoria.
5. Activar JEV de diagnóstico cuando el resultado esperado no pueda deducirse sin inventar comportamiento.

### Cerrar

1. Ejecutar pruebas específicas y suite de regresión.
2. Ejecutar verificaciones estáticas/build.
3. Probar criterios manuales o en vivo cuando son necesarios.
4. Auditar spec↔código.
5. Ejecutar JEV de evidencia sobre la spec vigente y lo registrado.
6. Actualizar spec, tasks e índice con redacción precisa.

## 4. Identificadores

| Prefijo | Significado | Regla |
|---|---|---|
| `P-N` | Principio constitucional; se materializa como `P1`, `P2`, etc. | Global al proyecto |
| `HU-NNN` | Historia de usuario | Expresa actor, necesidad y valor |
| `RF-NNN` | Requisito funcional | Comportamiento observable |
| `RNF-NNN` | Requisito no funcional | Calidad, restricción o garantía verificable |
| `R-NNN` | Riesgo de alcance en `spec.md` | Incluye efecto y mitigación o aceptación explícita |
| `D-NNN` | Decisión o alternativa descartada | Incluye motivo y consecuencias |
| `RE-NNN` | Riesgo de ejecución en `plan.md` | Incluye mitigación o control y condición observable |
| `T-NNN` | Tarea | Ejecutable y trazable |
| `B-NNN` | Backlog | Fuera del compromiso aprobado |
| `H-NNN` | Hallazgo | Incluye severidad, evidencia y estado |
| `E-NNN-NNN` | Enmienda | Secuencia por componente |

Los IDs son locales al componente, excepto los principios. Usar referencias cruzadas como `024·RF-008` cuando se alude a otro componente.

## 5. Calidad de una spec

Un RF bueno responde: ¿qué verá o podrá hacer el usuario o sistema?, ¿en qué condiciones?, ¿qué ocurre al fallar? Evitar mezclar implementación accidental salvo que sea una restricción de producto.

Un RNF bueno incluye una prueba posible: tiempo, aislamiento, ausencia de red, compatibilidad, seguridad, idempotencia, degradación o accesibilidad. Evitar “rápido”, “seguro” o “escalable” sin umbral ni método.

Los criterios de aceptación deben recorrer flujos completos y cubrir:

- camino principal;
- error o degradación relevante;
- aislamiento y seguridad;
- persistencia o migración;
- experiencia visible;
- regresión automatizada;
- verificación manual cuando una máquina no basta.

Las alternativas descartadas guardan decisiones con coste de reversión o alta probabilidad de volver a discutirse.

Antes de solicitar aprobación, aplicar el protocolo de [jev.md](jev.md). JEV debe evaluar cada RF, RNF y criterio de forma aislada y después el conjunto. Un defecto `BLOQUEA` impide presentar la spec como aprobable hasta corregirlo o reclasificar el elemento; JEV no sustituye la decisión humana de aprobación.

## 6. Calidad de un plan

El plan traduce requisitos al sistema real. Incluir solo secciones aplicables:

- arquitectura y límites;
- modelo de datos y migración;
- backend/servicios/API;
- frontend y estados de interfaz;
- integraciones y contratos;
- seguridad y privacidad;
- decisiones `D-NNN`;
- estrategia de pruebas;
- riesgos de ejecución `RE-NNN`, cada uno con mitigación o control y condición observable;
- orden de implementación.

Explicar las trampas silenciosas: órdenes de operaciones, zonas horarias, transacciones, paginación después de unir fuentes, idempotencia, fallos nativos o estados imposibles. Esas observaciones producen las mejores pruebas.

## 7. Calidad de las tareas

Cada tarea debe caber en una unidad revisable y decir:

- qué cambia;
- dónde o en qué capa;
- qué requisito cubre;
- cómo se sabrá que terminó;
- estado actual.

Agrupar por fases con cortes útiles. Terminar cada fase con pruebas relevantes. La última fase debe incluir aceptación, regresión, documentación de estado e índice.

Antes de entregar las tareas a implementación, aplicar JEV en modo operativo. La mera presencia de un ID en la columna `Cubre` no demuestra que exista una forma objetiva de cerrar la tarea.

Ejemplo de trazabilidad:

```markdown
| ID | Tarea | Cubre | Estado |
|---|---|---|---|
| T-006 | Rechazar consultas de otro espacio y probar el aislamiento | RF-004, RNF-002, criterio 5 | Pendiente |
```

## 8. Estados y evidencia

Usar tres estados base:

- `Pendiente`: no iniciado, no aprobado o sin evidencia.
- `Parcial`: existe valor, pero falta parte del requisito o su aceptación.
- `Implementado`: requisito completo y verificado en el nivel exigido.

Puede añadirse contexto sin ocultar el estado: “Implementado en código; aceptación manual T-028 pendiente”. No usar porcentajes vagos.

Registrar evidencia con fecha cuando dependa de un entorno vivo. Incluir cantidades y resultados útiles, sin pegar logs enormes. Si una prueba fue bloqueada, decirlo y mantenerla pendiente.

## 9. Auditoría

### Spec hacia código

Para cada RF/RNF:

1. localizar implementación;
2. localizar pruebas;
3. ejecutar o inspeccionar evidencia;
4. verificar criterios asociados;
5. clasificar estado real.

### Código hacia spec

Buscar:

- campos o migraciones no documentados;
- comportamiento adicional;
- restricciones nuevas;
- fallos tolerados;
- decisiones técnicas con efecto de producto;
- diferencias entre prueba y uso real.

### Hallazgos

Usar severidad consistente: crítica, alta, media, baja e informativa. Un hallazgo debe contener condición, efecto, evidencia y estado. Al corregirlo, registrar qué cambió y qué prueba falla con el código anterior cuando eso sea viable.

## 10. Enmiendas e incidentes

Una enmienda añade una mini-cadena SDD dentro del componente:

```text
evidencia → causa → requisitos nuevos → aprobación → plan → tareas → verificación
```

Mantener el mismo archivo y agregar secciones fechadas cuando el contexto histórico importe. Si crece demasiado, usar un documento enlazado, pero conservar en la spec el resumen, estado y aprobación.

Evaluar con JEV el texto nuevo antes de solicitar aprobación de la enmienda: primero aislado y después integrado con la spec vigente. Si JEV encuentra un defecto en texto ya aprobado, conservarlo como hallazgo y no reescribir la historia sin la enmienda correspondiente.

Para incidentes ya corregidos, una spec `as-built` debe declarar la excepción, el incidente, la evidencia, la solución real y las pruebas. Luego vuelve al flujo normal para ampliaciones futuras.

## 11. Antipatrones

- Escribir plan y tareas antes de aclarar o aprobar el problema.
- Marcar aprobación implícita por haber recibido una petición ambigua.
- Crear requisitos que son nombres de archivos sin comportamiento.
- Tener RF/RNF sin tarea o tarea sin cobertura.
- Confundir tests unitarios con aceptación en vivo.
- Marcar todo “Implementado” al terminar de escribir código.
- Cambiar IDs existentes y romper referencias históricas.
- Borrar alternativas y hallazgos resueltos.
- Meter backlog dentro del alcance mediante una tarea “opcional”.
- Reservar migraciones con meses de antelación; calcular la siguiente al implementar.
- Actualizar la spec para esconder un bug sin aprobación.
