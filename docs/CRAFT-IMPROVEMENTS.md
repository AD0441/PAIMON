# Mejora de PAIMON con craft-anything · encargo del 1 de diciembre de 2026

## Alcance y ruta

Proyecto existente: `/Users/sebastian/Desktop/CODEX/PAIMON`, base `78b1c2b` (0.15.2, 33). Código fuente disponible: implementación directa con herramientas de código, siguiendo estudiar → construir → comparar. No se inicia un proyecto paralelo, constructor externo ni análisis de binarios. Se conserva Swift/SwiftUI, Foundation Models, SQLite, arquitectura por servicios y prioridad de captura.

## Evidencia de referencia

`offlyn-ai/mlx-swift-chain`, revisión `e10fa61013341e23d2fbd7d1b22aff9d98449530` (Apache 2.0): `MapReduceChain.swift`, `ChainExecutionOptions.swift`, `PromptBudgeter.swift` y `MemoryCheck.swift`, consultados mediante GitHub. El código evidencia reducción jerárquica, presupuesto de salida y concurrencia secuencial por defecto. Su estimación RAM física menos RSS propio no se adopta. El paquete tiene una dependencia de MLX que no hace falta para conservar el motor Apple de PAIMON. Se implementan mejoras propias inspiradas en esos patrones; no se copia su implementación ni se agrega la dependencia.

Fuente: https://github.com/offlyn-ai/mlx-swift-chain/tree/e10fa61013341e23d2fbd7d1b22aff9d98449530

## Observaciones sobre PAIMON

- `FoundationSummaryEngine.process` ya realiza compactación jerárquica en grupos de hasta ocho. Sus reducciones intermedias no se guardan separadamente: un fallo posterior puede obligar a repetirlas.
- Los checkpoints de Discurso ya persisten en SQLite, pero su vista no indica la cantidad de fragmentos procesados y pendientes.
- La protección de presión de memoria real de macOS y la compuerta de inferencia deben conservarse.

## Entrega elegida y criterios

1. Reutilizar compactaciones completas y verificables de las mismas fuentes y configuración, incluso al recrear el motor. Caché en SQLite, acotada por sesión y por tamaño; ninguna nueva grabación ni archivo auxiliar de datos.
2. Invalidar reutilización tras correcciones y reconstrucción explícita; nunca restaurar citas de otra sesión o de texto editado. Borrar una sesión elimina también su caché.
3. Mostrar avance real de Discurso desde su checkpoint actual, incluyendo estado desactualizado tras correcciones y una acción clara para continuar.
4. Comparar cantidad de llamadas con y sin reutilización, reanudación después de fallo y persistencia al reabrir. Comprobar generación Apple nativa con un corpus sintético si está disponible.

## Hipótesis y límites

La reutilización debe reducir solicitudes redundantes cuando las reducciones ya son válidas. No se promete un descenso de RAM equivalente: los servicios de Apple mantienen recursos fuera del proceso. No se incorpora un nuevo modelo, migración de MLX, compactación indiscriminada de Discurso ni actualización automática de dependencias. Las transcripciones privadas quedan fuera de las pruebas.

## Estado

Implementación y comparación automatizada completadas en 0.16.0 (34). La batería predeterminada registró 178 pruebas: 163 ejecutadas sin fallos y 15 opcionales omitidas. Se ejecutó aparte la nueva integración con Foundation Models: una más aprobada, 14 opcionales restantes sin ejecutar en esta versión.

La primera ejecución sobre 12 fuentes sintéticas generó tres reducciones en 20,581 s. Otra instancia del motor y de SQLite recuperó las tres con 0 solicitudes en 0,0021 s; los resultados fueron idénticos. La huella propia final fue 13,94 MiB, excluyendo los servicios Apple. Una sola repetición no demuestra una aceleración general ni ahorro de memoria.

Se comprobó además reanudación tras fallo posterior, claves de configuración/texto/relojes, rechazo de contenido sin respaldo, límites de tamaño y cantidad, aislamiento de sesiones, conservación de otros historiales y borrado/invalidez tras correcciones o reconstrucción. Los dobles de prueba se limitan a pruebas; la aplicación sigue generando con el motor real.

La compilación Release de revisión pasó y abrió una instancia nueva con identidad, preferencias y almacenamiento separados y audio sintético. El controlador visual falló dos veces al conectarse (`trusted Node process exited unexpectedly`), por lo que no se comprobó visualmente la vista ni se inspeccionó la ventana privada. La última repetición focalizada pasó (9 ejecutadas, 1 opcional omitida). La instancia aislada importó la muestra real de voz sintética, produjo un fragmento transcrito, terminó la síntesis y guardó cinco elementos en el snapshot (título, resumen general y tres hallazgos en el registro). Todas sus citas coinciden con el original. El proceso de revisión se cerró.

Release 0.16.0 (34) instalada y abierta en Aplicaciones, con firma ad hoc estricta válida. El ejecutable del ZIP coincide con el instalado. Se conservan solo los dos respaldos: actual 0.16.0 y anterior 0.15.2. La comprobación visual y el ensayo prolongado siguen pendientes; no se elevó el umbral de presión de memoria. [Registro estructurado](evidence/compaction-progress-validation.json).


## Cierre y continuidad

Publicada [PAIMON 0.16.0](https://github.com/AD0441/PAIMON/releases/tag/v0.16.0), marcada como última versión estable. `main` incorpora código y documentación; la etiqueta conserva el commit de fuente `a503b95`. Los SHA-256 calculados por GitHub coinciden con el ZIP local y su archivo de verificación. No se afirma una descarga pública independiente en esta comprobación. Se retiraron la app, datos y preferencias de la instancia temporal creada aquí, además de la copia temporal usada para subir la release; se conservan los fuentes, pruebas y registros de continuidad.

Estudio de referencia y mejora de compactaciones: completados. Pruebas de recuperación, privacidad y progreso: aprobadas. Revisión visual: pendiente por fallo de la herramienta; retomar con una nueva instancia aislada sintética, sin reutilizar otras revisiones ni abrir sesiones privadas.
