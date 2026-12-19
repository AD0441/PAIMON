# Limitaciones pendientes · PAIMON 0.17.0

- Se compila para macOS 26.0+, pero este equipo ejecuta macOS 27.3. Hace falta repetir las pruebas en macOS 26 y una sesión de varias horas antes de considerar una distribución estable.
- El idioma de interfaz español/inglés no traduce transcripciones ni informes guardados. Mensajes de frameworks y cuadros de macOS pueden seguir el idioma del sistema.
- La captura por aplicación y global se comprobó en Release aislada. Quedan por probar el micrófono, ambas fuentes, los controles de pausa y reanudación desde la barra y el binario distribuido con sus permisos.
- SpeechTranscriber 26 no ofrece el cambio automático de español/inglés mediante su inicializador de un locale. Se selecciona el idioma; la detección multilingüe corresponde al backend opcional Parakeet.
- VAD energético con histéresis, no clasificación neuronal de voz. Música o ruido pueden activarlo. Las pausas y sus huecos temporales se conservan.
- La diarización opcional agrupa voces por fuente y por sesión. El usuario asigna los nombres. Las voces simultáneas y los turnos breves pueden quedar sin etiqueta. La precisión, la latencia en vivo y el consumo con los modelos Core ML están por medir.
- No hay cancelador acústico con referencia de altavoz. Se evita el bucle de monitorización, pero la captación física de altavoces requiere audífonos. Sistema y micrófono conservan marcas temporales y grupos de voz separados. Se marca como posible eco un texto idéntico de al menos cinco palabras que se solape entre fuentes; se conserva el original y se omite su duplicado del resumen. Esto no elimina ecos acústicos con transcripciones diferentes.
- Los modelos pueden interpretar mal citas válidas. La aplicación rechaza IDs y citas inexistentes y elimina responsables/fechas fuera de la cita; no puede garantizar matemáticamente la ausencia de inferencias incorrectas. Las preguntas abiertas se evalúan sobre el contexto acotado disponible.
- La ruta Apple v4 exige síntesis general y añade una comprobación léxica conservadora de relevancia. Las citas se toman del texto original y pueden ser varias por afirmación. Esto reduce errores como citas introductorias ajenas al punto, pero no prueba toda relación semántica ni corrige errores del reconocimiento de voz. El backend MLX opcional conserva su esquema anterior; no se validó con pesos reales y no tiene la misma comprobación obligatoria de síntesis de la ruta Apple v4.
- La memoria de inferencia conserva hasta 80 elementos. El registro duradero conserva los hallazgos extraídos y se consulta en páginas de 120; copiar y exportar recorren todo el registro de la plantilla actual. La síntesis breve recibe una selección acotada de hechos, no necesariamente todos. Las preguntas registradas y los compromisos pueden necesitar revisión si una intervención posterior los resuelve o modifica; no hay un motor completo de conciliación semántica de estados.
- La síntesis final integra evidencia acumulada y lotes pendientes; no vuelve a leer todo el audio ni toda la transcripción en una sola solicitud.
- Los workers externos no están notarizados. Su tiempo de carga puede aumentar la latencia, especialmente Parakeet al liberar pesos entre frases para reducir memoria. La cola acotada informa de pérdidas si la inferencia no alcanza el ritmo. Debe medirse con modelos instalados.
- Ni SpeechAnalyzer ni Foundation Models publican una selección contractual de ANE/Metal por operación. Core ML permite unidades de cómputo; eso no demuestra ejecución íntegra en ANE. Falta perfil Core ML completo para el backend opcional.
- El permiso de audio del sistema depende de TCC y de una identidad de firma estable. Una firma ad hoc puede necesitar nueva autorización tras recompilar. Para distribución conviene Developer ID/notarización. No se solicita ni instala un driver virtual.
- La aplicación usa mecanismos de error visibles; la recuperación de audio perdido no es posible si no se guardó audio. Una caída solo conserva fragmentos definitivos confirmados en SQLite.
- Si cambia físicamente el dispositivo de audio durante una sesión, puede ser necesario detenerla y volver a iniciarla; no se garantiza la reconfiguración automática del formato tras desconexiones.
- La búsqueda global devuelve hasta 50 coincidencias por consulta, con palabras del mismo fragmento. La primera indexación del historial se pospone mientras se captura o hay presión de memoria; hasta completarla, los resultados históricos pueden ser parciales. Las nuevas transcripciones se indexan al guardarse. El rendimiento se midió con 1.200 fragmentos sintéticos; faltan historiales de gran tamaño.
- Cambiar la plantilla de una sesión existente requiere pulsar Actualizar resumen y puede necesitar varias inferencias por su extensión. Las plantillas orientan el modelo; no garantizan que se generen todas las secciones si no hay evidencia.

- Google AI está desactivado por defecto. Sus pruebas automatizadas usan respuestas controladas y no utilizan claves ni conversaciones del usuario. En la app se observó la finalización de un resumen con Google AI seleccionado y una clave configurada por el usuario; no se midieron cuota, latencia remota ni calidad semántica. Las citas se validan localmente, pero eso no demuestra toda relación semántica.
- La opción de clave propia de Google AI evita ejecutar en el Mac la inferencia del resumen; no se han medido sus ahorros de RAM. No libera memoria por sí sola ni cambia automáticamente de proveedor. El control actual aplaza todos los motores de resumen mientras hay presión de memoria, incluido Google AI; el trabajo final pendiente puede recuperarse cuando baja esa presión. La captura y la transcripción continúan siendo locales y necesitan recursos del Mac.
- La importación admite los formatos de audio que AVAudioFile pueda decodificar; no extrae pistas de video ni importa URLs de Internet. Su velocidad depende del motor. Se conserva el texto confirmado tras una cancelación; reanudar exactamente desde un archivo interrumpido todavía requiere volver a importarlo como una sesión nueva.
- Los términos frecuentes representan una muestra acotada de la vista, no un índice semántico de toda la sesión. La vista ejecutiva muestra una selección de los hallazgos de la página; copiar y exportar conservan el registro completo.

- La revisión aislada encontró una espera del servicio nativo al preparar una importación. Las repeticiones posteriores finalizaron tras mejorar cancelación y caché de metadatos; falta un ensayo prolongado de fallos del servicio. La extracción también puede omitir datos presentes, incluidos responsables: revisa siempre la evidencia.

## Discurso y voz durante la captura · 0.14.0

- Discurso usa Apple Foundation Models y requiere Apple Intelligence disponible para el idioma seleccionado. No tiene fallback remoto ni a MLX. El modelo puede omitir elementos o vincularlos incorrectamente aunque las citas existan; el análisis no prueba la validez de un argumento.
- Los cambios de postura se admiten solo con una expresión explícita de un único estado, una propuesta vinculada y coincidencia de términos. Se omiten negaciones, condicionales, expresiones ambiguas y referencias sin términos comunes. Este criterio conservador no cubre todas las maneras de hablar ni resuelve pronombres de forma completa.
- La actualización consulta hasta doce hallazgos previos relevantes por lote. Un vínculo lejano puede quedar fuera del contexto. Las vistas son listas de temas y relaciones con evidencias, no diagramas de nodos. El contador de referencias agrupa hallazgos, no menciones lingüísticas exhaustivas.
- Participación depende de los turnos atribuidos por diarización. Se unen solapes de la misma voz y fuente; los porcentajes se calculan por fuente, con posible solape entre personas. No equivale a presencia en la reunión ni a importancia de sus aportes.
- Vocal en vivo toma tres segundos por fuente cada intervalo. No cubre todo el audio ni reutiliza automáticamente esos resultados en el gráfico Mixto de análisis completo. Sin Guardar audio no puede escucharse ni repetirse una muestra descartada.
- Las emociones usan Core ML en CPU según la configuración medida previamente. No se afirma uso del ANE. El modelo se libera tras cada muestra; en Large el coste de carga puede ser relevante. Las etiquetas son experimentales y no miden estados psicológicos reales.
- La compuerta ocupada omite esa inferencia vocal sin acumularla. Con Parakeet se conservan solo métricas de señal en vivo y se pospone Discurso hasta terminar. Bajo presión de memoria o calor se reduce trabajo opcional.
- Al detener se descarta la ventana vocal aún incompleta o en proceso. La transcripción confirmada y los resultados derivados guardados permanecen. Falta un ensayo prolongado con ambas fuentes, modelos opcionales y macOS 26.

## Polaridad revisada e historial · 0.15.0

- El nuevo índice requiere Apple Intelligence disponible y una selección de hasta 48 muestras. No sustituye un estudio completo de todas las intervenciones ni una evaluación humana; mixto, incierto y no analizado quedan sin índice. Los valores ordinales no son probabilidades.
- La muestra de validación es sintética y pequeña. Que diferencie hechos, elogios, críticas y negaciones en esos ejemplos no garantiza exactitud en conversaciones reales, ironía, citas extensas o español chileno.
- Los valores originales NaturalLanguage se conservan como referencia, aunque pueden clasificar negativamente lenguaje factual. Los registros antiguos deben recalcularse para la gráfica nueva y se identifican al exportar.
- El historial del Asistente solo se conserva desde esta versión. Los mensajes anteriores que no se guardaron en disco no pueden recuperarse tras cerrar la versión antigua. Las respuestas históricas pueden perder vigencia al editar el texto y se marcan como tales.
- La exportación incluye resultados ya calculados, sin inferencia. No guarda ni exporta PCM por activar análisis; tampoco conserva vectores vocales completos. Para volver a calcular voz se necesita el audio original o archivado.
- No se elevó el umbral de presión de memoria de macOS. Ajustar la espera de recuperación no demuestra que sea seguro mantener modelos bajo advertencia o presión crítica. Falta una prueba prolongada de memoria total, servicios Apple y otras apps en el M1 de 8 GB.
- La revisión visual de los controles nuevos sigue pendiente en esta iteración; se han compilado y probado las rutas de datos. [Alcance](POLARITY-EXPORT.md).

## Corrección de síntesis · 0.15.1

La reducción del prompt y el reintento dirigido corrigen el rechazo de extensión reproducido. El modelo aún puede producir resultados insuficientes o interpretaciones incorrectas. Se mantienen la verificación de citas y la negativa a publicar una síntesis sin respaldo. Un bloque válido inicial no demuestra que una sesión privada completa esté finalizada. Las comprobaciones nuevas de interfaz son de estado y datos; no se realizó una revisión visual de los controles en esta iteración.

## Discurso por lotes pequeños · 0.15.2

Las pruebas nativas con un corpus sintético denso y evolución explícita pasaron; no se volvió a procesar la transcripción privada del usuario para esta corrección. Reducir lotes y recuperar una respuesta incompleta no garantiza interpretar correctamente cada argumento. El contexto sigue limitado a doce hallazgos seleccionados; relaciones distantes pueden quedar sin identificar. La compactación adicional del contexto mediante otro modelo no está implementada en esta versión. La revisión visual, las sesiones prolongadas y macOS 26 continúan pendientes.

## Reutilización de compactaciones · 0.16.0

La caché evita solicitudes solo cuando coinciden las fuentes y configuración. No acelera un primer resumen ni reemplaza la validación de citas. Está limitada a las compactaciones del motor Apple; no cambia MLX, Google AI o la extracción de Discurso. Una prueba sintética con 12 fuentes pasó de tres solicitudes nativas a cero al repetirla, con idénticos resultados; no es un benchmark general de latencia, RAM total o energía. La huella del cliente no incluye los servicios de modelos de Apple.

La barra de Discurso cuenta filas revisadas, no hallazgos extraídos. Un 100 % puede incluir interpretaciones rechazadas por falta de evidencia; los avisos se conservan. Siguen pendientes la precisión con sesiones reales largas, macOS 26 y una prueba sostenida de memoria global.


## Calidad y eliminación · 0.16.1

Las pruebas de pipes comprueban el protocolo con procesos sintéticos; no son un benchmark nuevo de pesos Parakeet/MLX. El contexto final conserva la selección anterior, ahora mediante consultas acotadas, sin demostrar mayor precisión semántica.

El borrado retira datos y audio gestionados por PAIMON. Si SQLite sigue en uso o falla la retirada de archivos, el journal permanece y se muestra limpieza pendiente para reintentar al abrir. Una colisión preserva las copias ambiguas. Las pruebas siembran estados de interrupción y provocan errores de commit; no simulan un corte eléctrico ni certifican borrado físico de SSD o snapshots externos.

La validación usa macOS 27.3 y PCM/sesiones sintéticas. Siguen pendientes macOS 26, captura prolongada y mediciones de recursos totales. [Revisión detallada](CODE-QUALITY.md).


## Ayuda y localización · 0.17.0

La ayuda está completa en español e inglés, pero no traduce el contenido de las sesiones. Los informes copiados y exportados conservan algunos encabezados en español; la guía lo explica con las etiquetas reales. Los paneles del sistema siguen el idioma de macOS. La revisión cubrió menú, cambio de idioma, búsqueda, accesos contextuales y una exportación real sintética; no todos los artículos, VoiceOver o tamaños, ni preparación desde cero de permisos/modelos. [Verificación](HELP.md).
