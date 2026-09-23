# Evidencia de calibración

`calibracion-aislada-28.json` conserva la calibración vigente del umbral de probabilidad de no verificabilidad. Contiene 14 requisitos funcionales reales y 14 variantes deliberadamente degradadas, evaluados de uno en uno el 2026-09-19.

La evidencia procede del componente equivalente del adaptador de Claude y se comparte porque la pregunta, los niveles y los umbrales son idénticos. No documenta la implementación del script de Codex; solo la población y el resultado que justifican el umbral común.

La presencia exclusiva de RF es el fundamento de `D-004`: estos datos no autorizan a puntuar RNF con la misma rúbrica.

`rubrica-typesafe-v1.json` es la línea base estructural de la configuración ejecutable `sdd-verificabilidad-rf-2026-09-19-v1`. Permite demostrar que una corrección documental no cambió silenciosamente la pregunta, los niveles ni los umbrales.

SHA-256 de `rubrica-typesafe-v1.json`: `ADE2FA9E6E4E1347ED96B31F61DCF7716983561E436B5B6BDE11B05F5B02DA3A`.

SHA-256 de `calibracion-aislada-28.json`: `96F342FF435D32D1E3FF18CB106EF5C8D4D57B64F29AFF450A12748FD6F0C80D`.

`contrato-compartido-2026-09-21.json` es el acta de cierre de E-001-001, regenerada tras la corrección de reproducibilidad de T-013. Conserva los 42 casos de contrato, las versiones reales de PowerShell, las fuentes esperadas y observadas, los códigos de salida, la prueba offline instrumentada, los hashes, los objetos de rúbrica originales, las configuraciones normalizadas y la cobertura RF vigente. `cobertura_powershell` declara además los motores cubiertos y sin cubrir, el total planificado y el total ejecutado.

SHA-256 de `contrato-compartido-2026-09-21.json`: `9A786ED77D1A984A7BBDB5015D108F4AE1B3C2D265F36F47BC8DD396B71C24D4`.
