# Rúbrica cuantitativa para TypeSafe Jev

Esta referencia explica la rúbrica compartida y conserva una copia local de respaldo para `scripts/juzgar.ps1`. La fuente preferida se resuelve mediante `SDD_HOME`, después `~/.sdd/rubrica/verificabilidad-rf.json` y finalmente el bloque JSON de este archivo. El juicio responde solo a cuánto puede comprobarse un requisito funcional observando el sistema. No decide si el requisito es correcto, importante, aprobado o implementado.

## Escala

| Nivel | Posición | Descripción |
|---|---:|---|
| 0 | 0 | Solo se puede opinar; pide mejorar o gestionar algo sin decir qué será cierto. |
| 1 | 1 | Afirma algo, pero otra persona todavía debe decidir por su cuenta qué cuenta como cumplimiento. |
| 2 | 2 | Describe una observación concreta sobre el sistema funcionando. |

La puntuación es la media ponderada de los niveles. La decisión auxiliar usa `P(no verificable)`, calculada como la suma de todos los niveles salvo el último.

## Umbrales

| Cantidad | Valor | Efecto |
|---|---:|---|
| Probabilidad de no ser verificable | 0.5 | Marca solo cuando es estrictamente superior. |
| Confianza | 0.6 | Por debajo genera aviso; no marca. |

La confianza mide cuánto se concentra la distribución, no la probabilidad de que el juicio sea correcto. Una confianza baja puede indicar que el requisito mezcla dimensiones o que falta información.

## Procedencia y límites

El umbral `0.5` se eligió sobre 28 ejemplos del proyecto SQLite: 14 requisitos reales y 14 variantes deliberadamente vagas, evaluados de uno en uno. Separó esos dos grupos en esa muestra. No valida casos intermedios escritos de buena fe, otros dominios ni futuras versiones del modelo.

Preservar literalmente la pregunta y los niveles si se quiere comparar con esa calibración. Cualquier cambio obliga a volver a medir. La calibración justifica una señal de revisión, no una puerta automática.

Los requisitos retirados conservan su ID histórico, pero no deben generar ruido en ejecuciones futuras. `no_vigente` contiene fragmentos buscados en la celda de estado, sin distinguir mayúsculas.

## Copia local del contrato compartido

Este objeto debe permanecer JSON-equivalente a `rubrica/verificabilidad-rf.json` en el directorio SDD compartido. Cambiar la pregunta, niveles o umbrales exige un `rubrica_id` nuevo y coordinación entre adaptadores.

```json
{
  "rubrica_id": "sdd-verificabilidad-rf-2026-09-20-v1",
  "modelo": "jev-latest",
  "plazo_segundos": 60,
  "umbrales": {
    "no_verificable": 0.5,
    "confianza": 0.6
  },
  "no_vigente": ["descartad", "retirad", "sustituid", "reemplazad", "derogad", "anulad", "obsolet"],
  "pregunta": {
    "instrucciones": "Hasta que punto el requisito de software en `CAMPO` describe algo que alguien puede comprobar observando el sistema funcionando, en lugar de solo opinar si se cumple.",
    "niveles": [
      "Solo se puede opinar sobre si se cumple. Pide mejorar, gestionar, manejar, controlar o integrar algo, sin decir que sera cierto del sistema cuando este hecho.",
      "Afirma algo que deberia ser cierto, pero no de forma que otra persona pueda comprobarlo sin decidir por su cuenta que cuenta como cumplido.",
      "Describe una observacion concreta que alguien puede hacer sobre el sistema funcionando, con los valores, limites o comportamientos que la hacen comprobable."
    ]
  }
}
```
