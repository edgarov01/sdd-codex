# TypeSafe Jev como cribado opcional

TypeSafe Jev es un modelo System One que devuelve decisiones tipadas y distribuciones de probabilidad. En SDD se usa, cuando está autorizado, como señal auxiliar sobre la verificabilidad aislada de requisitos funcionales. El protocolo JEV canónico sigue siendo [jev.md](jev.md).

## Límite y autorización

El script envía a `https://api.typesafe.ai/v1/systemone` el texto de cada RF vigente, uno por petición, junto con la rúbrica resuelta. No envía la spec completa ni necesita escribir en el proyecto.

La resolución por defecto comprueba, para la rúbrica, `<SDD_HOME>/rubrica/verificabilidad-rf.json`, `~/.sdd/rubrica/verificabilidad-rf.json` y el respaldo [juicios-typesafe.md](juicios-typesafe.md), en ese orden. `SDD_HOME` vacío se ignora y un valor relativo es un error. La salida identifica `rubrica_ruta` y `rubrica_id`.

Ejecutarlo solo si el usuario o la política del proyecto permite transmitir esos textos a TypeSafe y existe `TYPESAFE_API_KEY` en el proceso. No enviar secretos, datos personales ni información contractual sensible sin autorización específica. La presencia de una clave no demuestra por sí sola autorización para transmitir el contenido actual; por eso el script exige `-Online`.

## Ejecución

Desde PowerShell:

```powershell
powershell -NoProfile -File <skill-dir>\scripts\juzgar.ps1 -Spec <ruta-al-spec.md> -Online
```

Para comprobar la cobertura sin clave ni red:

```powershell
powershell -NoProfile -File <skill-dir>\scripts\juzgar.ps1 -Spec <ruta-al-spec.md> -SoloExtraer
```

Por defecto solo se lee la clave heredada por el proceso. Usar `-PermitirClaveUsuario` únicamente cuando se necesite leer deliberadamente la variable del perfil de Windows.

`-Rubrica <ruta>` conserva una anulación explícita para pruebas o recuperación; esa ruta también queda registrada en la salida.

El script:

- reconoce filas `RF-NNN` en la tabla canónica de tres columnas `ID | Requisito | Estado` y declaraciones de una línea en listas de enmienda;
- omite estados no vigentes configurados en la rúbrica;
- hace una petición aislada por RF para evitar que otros requisitos alteren el estado evaluado;
- escribe JSON por stdout y un resumen humano por stderr;
- nunca modifica la spec ni concede aprobación.

## Lectura de la salida

Revisar primero `estado`, `disponible`, `completo` y `cobertura`.

- `disponible=false`: no hubo ningún juicio válido. Continuar con JEV semántico; no interpretar el código de salida cero como aprobación.
- `estado=extraccion`: se usó `-SoloExtraer`; la salida sirve para auditar IDs, no contiene juicios.
- `completo=false`: hubo omisiones, fallos o respuestas inválidas. Revisar `avisos` y los IDs de cobertura antes de usar los números.
- `no_verificable`: suma de la probabilidad de todos los niveles excepto el nivel superior. Solo esta cantidad produce `marcado` cuando supera estrictamente el umbral.
- `confianza`: concentración del reparto. Una confianza baja genera un aviso porque puede indicar niveles solapados, requisito multidimensional o falta de contexto; no marca por sí sola.
- `puntuacion`: media ponderada de los niveles. Es descriptiva y no decide.
- `probabilidades`: dato de origen que permite auditar las cantidades derivadas.
- `modelo_respuesta`: modelo informado por el servicio. Conservarlo en la evidencia porque un alias puede cambiar.
- `rubrica_id` y `rubrica_ruta`: identidad y ubicación de la fuente realmente usada.

Comparar los valores sin redondear; el script redondea solo al presentar. Una distribución inválida o incompleta se trata como fallo visible, nunca como resultado favorable.

## Relación con el JEV canónico

El cribado cubre solo RF aislados. Después siempre se ejecuta el protocolo de [jev.md](jev.md) sobre:

- RF, RNF y criterios, en pasadas aislada y conjunta;
- plan y tareas, en pasada operativa;
- spec vigente y evidencia, en cierre;
- cualquier diagnóstico activado durante la construcción.

Para preservar independencia, no entregar al juez semántico puntuaciones, marcas ni conclusiones del cribado. El arquitecto las concilia después y decide si un desacuerdo exige aclaración, no si el requisito queda aprobado.

## Evidencia mínima

Antes de la aprobación, registrar en los metadatos de `spec.md`: fecha, rúbrica, modelo o modelos de respuesta, cobertura, IDs marcados y avisos materiales. No pegar la salida completa si no cambia ninguna decisión. Las pasadas posteriores se registran en `tasks.md` según el protocolo JEV.

## Fuente y mantenimiento

El endpoint, la estructura `state/model/questions` y las respuestas `score/probabilities/confidence` se verificaron contra la documentación oficial de TypeSafe el 2026-09-19. Antes de cambiar el contrato del script, revisar `https://docs.typesafe.ai/introduction/quickstart` y `https://docs.typesafe.ai/primitives/score`.

No convertir precios, alias o versiones observadas en garantías de la skill. Si cambia la pregunta o alguno de los niveles, la calibración deja de ser comparable y debe medirse de nuevo.
