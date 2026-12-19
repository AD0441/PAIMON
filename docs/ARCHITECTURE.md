# Arquitectura y privacidad · PAIMON 0.17.0

El producto se llama **PAIMON**, con el descriptor **Local Audio Intelligence** y el lema **Transformando sonido en conocimiento.** El nombre visible, el ejecutable y el bundle `.app` usan PAIMON. Se conserva `local.audio.intelligence` como identidad de preferencias y permisos, así como la carpeta de datos anterior para evitar migraciones innecesarias. La marca vigente se conserva en `Resources/Brand` mediante fuentes SVG/PNG reproducibles; los iconos anteriores quedan en el historial de Git. El ICNS generado se carga mediante los mecanismos nativos de macOS. No intervienen modelos ni recursos remotos en la identidad visual.

## Dominios de ejecución

- `AppModel` es `@MainActor @Observable`: estado de pantalla y comandos MVVM.
- `AudioCaptureService` es un actor que crea el process tap privado, configura `.unmuted` y un dispositivo agregado privado. Filtra por bundle ID en macOS 26; permite elegir una salida por UID. Un proceso que no emite audio no producirá voz. No hay captura de contenido protegido garantizada.
- Los callbacks Core Audio y AVAudioEngine escriben en anillos SPSC en C, con almacenamiento preasignado, atomics acquire/release y sin asignaciones, bloqueos, Swift Tasks, acceso a disco ni inferencia. Cada fuente tiene un productor y un consumidor. El único `@unchecked Sendable` protege este handle opaco y documenta su invariante.
- El productor vacía los anillos cada 40 ms en una cola acotada de 256 bloques. La inferencia consume independientemente. Se informa de pérdidas; nunca hay acumulación PCM ilimitada. Las fuentes usan hostTime convertido al mismo reloj monotónico. Pausa conserva el hueco temporal.
- Los motores implementan `TranscriptionEngine`. SpeechAnalyzer recibe `AnalyzerInput` incremental y produce parciales/finales con rangos. FluidAudio recibe frases separadas por VAD energético con histéresis y límite de 15 s, sin solapamientos artificiales.
- `SummarizationEngine` permite Foundation Models, MLX local opcional y Google AI remoto opcional. La UI utiliza el mismo protocolo y el coordinador persiste sus resultados. Cada generación local utiliza una sesión nueva. Para Foundation Models, en 26.4+ se cuentan tokens de prompt, instrucciones y esquema; en 26.0 se limita conservadoramente el tamaño. La ruta Apple v4 procesa solo el lote nuevo con un esquema compacto: título, resumen general obligatorio de hasta 650 caracteres y hasta cuatro puntos con referencias locales. No pide al modelo que reproduzca citas. Los puntos previos se conservan fuera de la generación. El cursor solo avanza cuando el resultado válido está guardado.
- `SessionStore` es un actor SQLite en WAL. Conserva transcripción original, ajustes de sesión, resúmenes versionados y cursor incremental. Recupera sesiones interrumpidas al abrir. Nunca comparte punteros SQLite con UI ni callbacks.
- `InferenceGate` serializa las inferencias opcionales y resúmenes, con hasta ocho esperas y cancelación de entradas en cola. La captura no entra en esa compuerta. `SummaryCoordinator` agrupa solicitudes pendientes de la misma sesión; la petición final no se descarta cuando otra generación está en curso. Los modelos de Apple son gestionados por el sistema; la aplicación no fuerza su descarga ni garantiza el acelerador interno.

## Memoria

Anillos fijos, lotes pequeños, 300 fragmentos, 120 hallazgos y 50 sesiones por página, lecturas de SQLite paginadas, exportaciones incrementales, una sesión de generación por solicitud, cancelación/finalización y liberación explícita. Los parciales y medidores se agrupan cada 300 ms; los finales se guardan antes de enviarse a la interfaz. Si se llena la cola de persistencia, la entrega de un final espera hasta tres segundos y, si no progresa, informa del fallo; no descarta el texto silenciosamente. Avisos de presión de memoria cancelan inferencias de forma cooperativa y posponen resúmenes; la temperatura elevada también los pospone con ahorro activado. Se muestran footprint y estado térmico muestreados cada cinco segundos. La memoria del modelo nativo puede residir en procesos del sistema y no aparecer en el RSS de la aplicación.

## Resumen remoto opcional y presión de RAM

Google AI se ofrece para trasladar la inferencia del resumen fuera del Mac cuando la memoria disponible limita el uso del modelo local, especialmente en equipos con 8 GB compartidos. No modifica la captura ni el reconocimiento local de voz, no libera por sí solo recursos de otros procesos y no se han medido ahorros de RAM o batería.

La selección requiere habilitación global y consentimiento por sesión; las sesiones históricas conservan su proveedor. `googleSummarySelected` evita migrar automáticamente los ajustes locales anteriores a un motor externo. La clave se guarda únicamente en el Llavero de ese Mac. No se envía texto por detectar presión de memoria ni hay selección automática de Google.

La protección de memoria es común a todos los proveedores: `AppModel.updateSummary` aplaza las solicitudes mientras `pressure` esté activo y el coordinador cancela cooperativamente las inferencias. Los trabajos finales permanecen en SQLite. Tras un aviso, la recuperación automática espera 15 s de presión normal y se aplaza mientras haya captura o importación. Cada interrupción consecutiva durante un resumen aumenta la espera a 30, 60 y hasta 120 s. Una nueva advertencia cancela la espera. También se revisa la cola al reabrir la app y la acción Actualizar guarda la solicitud final antes de llamar al motor. Google evita la inferencia local del resumen, pero no constituye una vía para omitir esta protección durante un estado crítico.

## Herramientas de sesión

Hay tres capas: transcripción original, memoria narrativa acotada y registro estructurado duradero. Foundation Models condensa los resúmenes parciales al superar ocho. La síntesis final recibe también una selección acotada de decisiones, tareas, preguntas y conceptos, incluyendo el comienzo de la sesión; el informe conserva el registro completo aunque la síntesis breve omita detalles. SQLite v3 guarda hechos y cursor en una transacción e importa las versiones antiguas en lotes reanudables. Cada plantilla tiene su registro, con citas originales y revisiones. Se limita a una inferencia pesada a la vez y un reintento con menos puntos, manteniendo obligatorio el resumen general. El exceso de contexto reduce recursivamente los lotes, sin avanzar el cursor del bloque hasta completarlo. No vuelve a mandar toda la transcripción en cada actualización. Una versión de procesamiento invalida el cursor de resultados antiguos: la primera actualización vuelve a leer el original, conservando las versiones anteriores. Un resultado de solo título no puede marcarse como final.

El planificador consulta solo el contenido nuevo: intervalo configurable o al menos 6.000 bytes pendientes después de un minuto. Sin texto nuevo no ejecuta inferencia. Detener vacía primero el reconocimiento y encola la síntesis detrás de las actualizaciones en curso. Los trabajos finales pendientes sobreviven al reinicio y a la presión de memoria en `summary_final_jobs`. `summary_metrics` retiene hasta 2.000 mediciones locales con tiempos, CPU del cliente, footprint, lotes, reducciones de contexto y categoría de resultado; no guarda prompts ni audio. Los signposts de la categoría `Summary` permiten correlacionar trabajo con Instruments.

Las exportaciones leen hallazgos por páginas de 120. Un archivo temporal privado de citas permite escribir un único anexo al final, con referencias estables, sin retener todas las citas en RAM. Se elimina al acabar o fallar. El portapapeles reúne el documento a petición del usuario para ofrecer TXT, HTML y RTF con negritas y tabla de tareas.

Las referencias `S0`, `S1`, etc. se resuelven a texto y tiempos originales por código. `Finding.additionalEvidence` permite conservar varios respaldos; su ausencia mantiene compatibilidad con los archivos anteriores. Los popovers y los anexos TXT/Markdown/PDF muestran todas esas referencias. Una comprobación léxica conservadora descarta afirmaciones sin vocabulario relevante compartido con sus fuentes. No es una prueba de implicación semántica: las interpretaciones siguen requiriendo revisión humana.

Los marcadores tienen hora, nota y referencia opcional al fragmento; no alteran la transcripción ni intervienen en la inferencia. Se consultan en páginas de 100 y las exportaciones recorren todas las páginas. El borrado de una sesión elimina también sus marcadores.

La búsqueda global usa FTS5 con tokenización Unicode sin distinción de acentos. Los triggers de SQLite indexan únicamente fragmentos definitivos y mantienen altas, correcciones y eliminaciones en la misma transacción. La migración del historial conserva un cursor y procesa 100 filas por lote, con pausas de 50 ms; se pospone durante captura o presión de memoria y puede continuar tras reiniciar. La UI espera 300 ms tras escribir, cancela resultados obsoletos y limita cada consulta a 50 resultados. El núcleo acota la entrada y usa un progress handler de SQLite con presupuesto de 50 ms, comprobado cada 1.000 pasos de la máquina virtual. Una consulta excedida informa del fallo y permite refinarla.

Cada plantilla añade instrucciones breves a la generación existente. Los límites de contexto cuentan estas instrucciones. No se carga otro modelo ni se aumenta el número de inferencias de las actualizaciones habituales. Un cambio explícito de plantilla invalida el cursor del resumen al pulsar Actualizar, conserva versiones anteriores y vuelve a leer la transcripción original.

El reloj de captura empieza después de preparar los dispositivos y permisos. Se descarta el preroll acotado de esa preparación; la duración termina al cerrar las fuentes, antes de finalizar el reconocimiento y el resumen. Las pausas conservan su hueco temporal y las dos fuentes mantienen un reloj común.

## Privacidad

El modo predeterminado no envía datos ni incluye telemetría. La descarga explícita de recursos de Apple usa `AssetInstallationRequest.downloadAndInstall`. Google AI es una excepción opcional autorizada por el usuario: solo las sesiones que seleccionan ese motor pueden enviar texto, y además requiere que la habilitación global permanezca activa. Su cliente comienza desactivado, emplea URLSession efímera, rechaza redirecciones, usa un host HTTPS fijo y transmite la clave en una cabecera. La clave se guarda con Security en el Llavero, sin sincronización, nunca dentro de AppSettings ni de SQLite. El cliente limita las solicitudes a 96 KB y las respuestas a 256 KB, tiene timeout de 90 segundos, permite una solicitud a la vez y limita los fallos HTTP 500/502/503/504 a dos reintentos con espera exponencial de 2/4 s más variación aleatoria. Respeta Retry-After hasta 30 s; si el servidor pide más, termina sin reintentar antes de tiempo. No reintenta errores de clave/cuota, timeouts ni otros fallos ambiguos de red. Deshabilitarlo o revocar la clave cancela también las esperas. El estado de reintento se consulta desde el sondeo existente de progreso, sin otra tarea periódica. Las pruebas de conexión consultan metadatos de un modelo, sin transcripciones. Los workers opcionales usan carpetas locales; FluidAudio usa `loadLocal`, que falla si faltan archivos. MLX impone `HF_HUB_OFFLINE`, `TRANSFORMERS_OFFLINE`, rechaza IDs de repositorio y no permite código remoto del tokenizador.

Audio no guardado por defecto. Si se activa, cada fuente se escribe a CAF en disco, con un índice JSONL de posición, fuente y reloj. SQLite, audio y resúmenes se guardan bajo `~/Library/Application Support/LocalAudioIntelligence`. Los exports solo se escriben donde indique NSSavePanel.

La eliminación borra la fila de sesión y en cascada los fragmentos, los resúmenes, los hallazgos, los marcadores, los trabajos pendientes, las métricas y el vínculo al audio importado. Retira el texto del índice FTS5 y elimina la carpeta de grabaciones de PAIMON. SQLite usa `secure_delete` en las tablas y el índice, y trunca WAL. Las páginas libres se reutilizan mientras haya historial. Al borrar la última sesión se compacta la base. El alcance es el almacenamiento de PAIMON. Los originales, las exportaciones, los respaldos y las instantáneas se administran por separado.

La exportación prepara el documento en un directorio temporal del volumen de destino. El archivo auxiliar de citas pierde su nombre de inmediato y se libera al cerrar su descriptor, incluso si termina el proceso. El documento terminado se mueve o reemplaza en la ruta que elige el usuario.

## Concurrencia y compilación

Swift language mode 6, strict concurrency complete, aislamiento predeterminado no aislado y Approachable Concurrency desactivado. Solo UI en MainActor. Servicios con actores y valores Sendable. Las tareas largas se crean explícitamente fuera del actor de UI. En Xcode el módulo de interfaz desactiva explicit modules para evitar el escaneo adelantado del módulo del paquete local; el núcleo conserva la configuración de SwiftPM.

El acceso `PAIMON.app` del proyecto es un enlace a `/Applications/PAIMON.app`, para evitar que File Provider altere el bundle firmado. `Versiones` conserva únicamente `PAIMON-actual.zip` y `PAIMON-anterior.zip`. El instalador compara versión, número de compilación e identidad de firma; una recompilación de la misma versión solo reemplaza la copia actual. Los ZIP se extraen y verifican antes de instalar; el directorio temporal se elimina al salir. Las copias físicas obsoletas se envían a la Papelera. Las salidas de empaquetado se excluyen de SwiftPM y Git.

## Preparación e importación · 0.5.0

SessionContext guarda objetivo, temario y glosario acotados. Se añade como orientación no probatoria a los motores Apple, MLX y Google. Un hash estable del contexto, el motor y el modelo identifica cada snapshot; cambiarlo invalida el cursor para reconstruir desde la transcripción. Los snapshots antiguos se decodifican con identidad opcional.

AudioFileTranscriber abre archivos con AVAudioFile, utiliza un único búfer de 4.096 frames y entrega finales a SQLite mediante una cola acotada. La importación de Apple espera espacio en su cola de AnalyzerInput; la captura en vivo conserva su política anterior de informar saturación. Las pruebas diagnósticas retienen su alimentación a ritmo real. Importación y captura son excluyentes. Los finales pendientes se vacían al interrumpir la lectura; una cancelación conserva la sesión como interrumpida. No se crea una grabación adicional.

El progreso deriva del cursor persistido, los finales originales y sus tiempos. Las vistas ejecutiva y completa filtran el mismo registro sin inferencia adicional. Los términos se calculan fuera de MainActor sobre hasta 300 fragmentos y 100.000 caracteres, con un retardo de 500 ms y cancelación de resultados obsoletos; se presentan como una muestra de la vista. Las búsquedas locales utilizan la misma comparación Unicode sin acentos que el historial.

El editor de contexto usa una sheet con borrador local y tamaño fijo; cancelar no modifica el contexto guardado. La cabecera conserva su altura y prioridad de layout. El comando Nueva sesión reemplaza el grupo estándar de nueva ventana para que ⌘N limpie la selección en lugar de crear otra ventana con el mismo modelo.

## Dimensiones de la ventana · 0.5.1

Cada columna de NavigationSplitView recibe un GeometryReader y un marco igual al espacio propuesto. Así el tamaño intrínseco de los contenidos no expande la navegación fuera de la ventana. La cabecera y el pie reservan su altura, y el espacio restante contiene dos paneles SwiftUI con divisor ajustable y proporción en SceneStorage. El divisor limita los anchos, usa coordenadas globales durante el arrastre y permite ajuste por accesibilidad. Se conserva la barra nativa unificada y el título lógico, retirando únicamente su representación duplicada. No añade modelos, sondeos ni inferencias. Los registros temporales de coordenadas usados para diagnosticar el fallo se retiraron del código final.

## Aislamiento y preferencias · 0.6.0

AppModel admite almacén, preferencias, cliente de credenciales y motor de resumen inyectados para las pruebas. La configuración habitual conserva sus rutas e identificadores. La compilación `PAIMON_REVIEW` usa otro bundle, SQLite temporal, preferencias y servicio de Llavero; no accede al historial ni a la clave de la instalación. No se distribuye ese código de preparación.

Paleta e idioma de interfaz son campos opcionales compatibles con ajustes anteriores. El catálogo nativo cambia los controles SwiftUI; no modifica el idioma de reconocimiento ni el texto persistido. Los tokens de selección impiden que resultados antiguos sustituyan otra sesión. Disponibilidad del motor y estado del informe son propiedades distintas.

La caché Speech conserva únicamente metadatos positivos de recursos por 60 s; no contiene audio, texto ni objetos de modelos. El resumen v4 añade una regresión léxica para una advertencia de aprobación inventada observada durante revisión; no sustituye la revisión humana.

## Discurso y análisis vocal durante la captura · 0.14.0

DiscourseAnalyzer usa generación estructurada nativa, fuentes F1–F8 y posiciones de salida U1–U10 separadas de las referencias previas P1–P12. Los dominios enumerados evitan referencias libres; los identificadores de salida se derivan de su posición, sin pedir al modelo otro campo redundante. Cada hallazgo necesita una cita literal. Se rechazan vínculos sin objetivo y estados ambiguos. La cita explícita fija el estado y su rótulo; no se reutiliza una interpretación contradictoria. En 26.4+ se cuenta prompt, instrucciones y esquema contra contextSize; antes se aplica una cota conservadora. Cada lote usa una sesión nueva y la compuerta común de inferencia.

SQLite conserva discourse_findings, discourse_state y una cola de trabajos finales. El cursor, los hallazgos y la revisión de texto/contexto se comprueban en una transacción. Las correcciones invalidan la caché; los resultados previos no se exportan como actuales. Las vistas y exportaciones consultan páginas. Participación une intervalos por hablante/fuente sin contar dos veces el solape ni sumar pausas al tiempo hablado.

RecordingPipeline entrega PCM también a una cola opcional bufferingNewest(12), consumida por LiveVocalSession sin esperar la inferencia en el consumidor de transcripción. LiveVocalSampler mantiene hasta tres segundos a 16 kHz por fuente y detecta discontinuidades. La inferencia vocal usa performIfIdle: nunca añade una espera detrás de otra generación. Core ML CPU-only y SoundAnalysis se ejecutan sucesivamente; el modelo propio se libera antes del clasificador de sonidos. Cancelación, presión y pausa invalidan la ventana pendiente. Solo se retiene el último embedding por fuente para calcular una distancia.

live_vocal almacena tiempos, métricas, etiquetas, identificador del modelo y distancia; no PCM ni embeddings. Todas las tablas nuevas dependen de la sesión con ON DELETE CASCADE y conservan el mecanismo existente de eliminación/compactación SQLite. Guardar audio sigue siendo una decisión independiente, apagada por defecto. La cola final de Discurso se recupera cuando terminan los resúmenes y hay recursos; una generación rechazada conserva el cursor para un reintento explícito.

## Polaridad y exportación integral · 0.15.0

El índice textual v2 usa SystemLanguageModel.default y un protocolo SentimentTagging inyectable. NativePolarityScorer conserva valores NaturalLanguage independientes, con un objeto por tarea y un ámbito que termina antes de inferir. La generación combina clasificación, intensidad ordinal, cita, etiquetas y contexto por lote; no usa las puntuaciones nativas como valores predeterminados ni convierte datos ausentes a neutralidad.

assistant_turns guarda cada pregunta/respuesta con revisión y evidencia; vocal_analysis guarda el último conjunto derivado por fuente, sin PCM ni vectores de embedding. Ambas tablas dependen de sessions mediante ON DELETE CASCADE. Los snapshots vocales conservan modelo, mediciones, categorías, sonidos y distancias. Vincular un audio nuevo invalida el snapshot previo en la misma transacción.

SessionExporter conserva flujos paginados para historial y muestras vocales. El JSON v2 incluye métodos, unidades, índices nulos explícitos y fechas ISO 8601. Se valida la existencia y revisión de la sesión y sellos de análisis/historial antes de publicar el archivo temporal. El historial previo a una edición se exporta como histórico; las respuestas nuevas con evidencia obsoleta se rechazan.

MemoryPressureLevel distingue normal/warning/critical. La presión booleana se deriva de ese único estado. Normal inicia una espera configurable con backoff acotado; un aviso nuevo cancela la recuperación. El usuario no cambia los umbrales que fija macOS. [Detalles](POLARITY-EXPORT.md).

## Recuperación del resumen · 0.15.1

La generación mantiene la validación de 35–650 caracteres para la síntesis y la comprobación de evidencia. El objetivo del prompt se reduce a 80–450 caracteres para dejar margen. El rechazo distingue extensión, falta de respaldo, aprobación inventada, acuerdo sin evidencia y ausencia de puntos. Se permite un solo reintento de respuesta con una instrucción específica para el motivo, sin reenviar el resultado rechazado ni ampliar el contexto de la sesión. El modelo y las comprobaciones de citas siguen siendo locales.

La API de esquema dinámico puede devolver `GenerationError` incluso en un sistema reciente. El reconocimiento de desbordamiento y de fallo de decodificación admite tanto esos errores como los tipos nuevos; la recuperación no depende solamente del número de versión del sistema. Si un bloque posterior falla, AppModel recarga el avance y los hallazgos ya confirmados antes de mostrar el error. No se avanza el cursor del bloque rechazado.

`LAICheck --diagnose-summary-block UUID /ruta/diagnostico.json` es una herramienta explícita para diagnóstico local del primer lote de una sesión autorizada. Devuelve únicamente cantidades, tiempos y motivos de rechazo; no escribe audio, texto, nombres ni resúmenes. No es una operación automática de la app ni usa servicios externos.

## Recuperación de Discurso · 0.15.2

El generador está desacoplado mediante `DiscourseGenerating`: disponibilidad, ajuste al contexto y generación. La implementación Apple conserva una sola inferencia pesada en la compuerta compartida. Los lotes parten de cuatro unidades; una respuesta ilegible o sin citas válidas recibe un único reintento sobre un prefijo menor, con esquema de hasta dos elementos. El esquema normal admite cuatro. Ambos conservan el máximo de 900 tokens y las validaciones originales.

El bucle consume únicamente las fuentes realmente procesadas, conserva las restantes y confirma el cursor después del último fragmento completo. Los avances válidos notifican a la vista, incluso antes de terminar toda la sesión. Los modelos de prueba reproducen el mismo `GeneratedContent` sin el campo obligatorio `target`, además de cancelación, presupuesto reducido y error permanente. Se conserva `apple-discourse-2` para aprovechar los checkpoints existentes.

## Compactaciones reutilizables · 0.16.0

`SummaryCompactionCaching` desacopla el motor nativo de la persistencia. `SessionSummaryCompactionCache` guarda únicamente reducciones verificadas de tipo resumen general/tema en SQLite. La clave incluye texto y evidencia ordenados, relojes, instrucciones, plantilla, contexto e idioma; excluye los identificadores aleatorios del resultado. Una reducción se comprueba de nuevo al recuperarla. Los errores de caché no descartan una generación válida; la cancelación sí detiene el trabajo.

El esquema SQLite 6 agrega `summary_compactions`, con hasta 16 entradas de 96 KiB por sesión. Las correcciones, eliminaciones de fragmentos y renombrados de voces invalidan la caché; las citas se contrastan con la sesión al guardar. El borrado de sesión actúa por cascada y la reconstrucción explícita vacía su caché antes de comenzar. Añadir contenido nuevo conserva los grupos anteriores que no cambiaron. No se guardan pesos, PCM ni archivos auxiliares.

Discurso obtiene su progreso con un conteo indexado de filas y el cursor confirmado. «Revisados» incluye los fragmentos descartados deliberadamente como duplicados o parciales. Tras una corrección se muestra la necesidad de actualizar y se reinicia el conteo vigente. La barra no expresa calidad, cobertura semántica ni tiempo restante.


## Persistencia y procesos · 0.16.1

SQLite concentra preparación, binding y transacciones síncronas. SessionSchema conserva el esquema 7 fuera del inicializador; la conexión pasa a ser propiedad del actor solo tras completarlo. El contexto final usa los índices para seleccionar tres filas iniciales y tres recientes por categoría, y decodifica como máximo 24 hallazgos.

La cola final pagina por (created, session) con una cota capturada al comenzar. Cada coordenada se intenta una vez por pase; borrar trabajos completados no desplaza un OFFSET y los proveedores fallidos no bloquean la siguiente página. Las guardas comprueban tipos, identidad y orden canónico.

El journal de eliminación no usa FK con sessions. Registra una intención antes de retirar audio, renombra dentro del mismo volumen durante el DELETE y recupera conforme al estado confirmado. El barrido trabaja en páginas de 50 secuencias estables y usa temporalmente timeout cero. El mantenimiento captura secuencias concretas en una tabla TEMP de enteros antes del checkpoint y retira solo esas intenciones; las purgas concurrentes posteriores se conservan. La tabla TEMP desaparece con la conexión y no guarda transcripción ni PCM.

LocalWorker usa descriptores no bloqueantes, bloques de hasta 16 KiB y framing por bytes. Las esperas ceden con backoff acotado, el deadline usa ContinuousClock y el cierre se comparte en una tarea no cancelada con el solicitante. El límite por respuesta es 2 MB. Los callers actuales usan 30/180 s; se rechazan plazos inválidos o superiores a un día.


## Ayuda local · 0.17.0

HelpBook carga los recursos JSON es/en del bundle LAICore, también disponibles en SwiftPM. Es solo lectura y no conoce SessionStore, inferencia o red. HelpNavigation mantiene selección y consulta de la ventana auxiliar; HelpView presenta contenido SwiftUI. Los accesos usan openWindow con un ID estable y la preferencia AppLanguage existente. Las copias públicas Markdown se generan del mismo recurso con script/export_help.py. ExportSheet aplica AppTheme explícitamente para respetar el idioma en su presentación modal. No hay migración de datos ni dependencias adicionales.
