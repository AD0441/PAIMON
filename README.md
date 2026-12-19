<div align="center">
  <img src="Resources/Brand/PAIMON-icon.png" width="112" alt="Icono de PAIMON">
  <h1>PAIMON</h1>
  <p><strong>Transcribe el audio de tu Mac y vuelve a lo que se dijo.</strong></p>
  <p>Resume la sesión, explora sus temas y argumentos, analiza texto y voz, y obtén respuestas con citas.</p>
  <p>
    <img alt="macOS 26 o posterior" src="https://img.shields.io/badge/macOS-26%2B-183B4A?style=flat-square&amp;logo=apple&amp;logoColor=white">
    <img alt="Apple Silicon" src="https://img.shields.io/badge/Apple_Silicon-arm64-365D72?style=flat-square">
    <img alt="Versión 0.17.0" src="https://img.shields.io/badge/versión-0.17.0-58616B?style=flat-square">
  </p>
  <p><a href="https://github.com/AD0441/PAIMON/releases/download/v0.17.0/PAIMON-0.17.0.zip"><strong>Descargar PAIMON 0.17.0</strong></a> · <a href="#descargar-instalar-y-ejecutar">Instalación</a> · <a href="#qué-nos-diferencia">Funciones</a> · <a href="#compilar-desde-el-código-fuente">Código fuente</a></p>
</div>

## Qué nos diferencia

PAIMON captura lo que ya suena en el Mac o transcribe una grabación que ya tienes. Sobre **una misma transcripción**, puedes preparar el acta de una reunión, comparar la polaridad del texto con lo que se estimó de la voz o preguntar quién quedó a cargo de una tarea. Con los modelos preparados, estas funciones trabajan **en el Mac, sin conexión, clave API ni telemetría**.

| Vista | Qué puedes hacer |
| --- | --- |
| **Resumen local** | Reúne ideas, acuerdos, tareas y preguntas abiertas en un informe con citas. [Ver el resumen](#resumen-local) |
| **Sentimientos** | Explora una polaridad textual contextual, busca sonidos como risas o aplausos y compara texto y voz en una misma línea de tiempo. [Ver el análisis](#sentimientos-de-la-transcripción) |
| **Revisión inteligente** | Revisa propuestas de corrección con contexto y glosario, y conserva el texto original. [Ver la revisión](#revisión-inteligente-de-transcripciones) |
| **Discurso** | Explora temas, argumentos, posturas, participación y recursos del lenguaje con citas. [Ver Discurso](#análisis-de-discurso) |
| **Asistente local** | Haz preguntas sobre lo conversado, sigue preguntando y abre el fragmento que respalda la respuesta. [Ver el Asistente](#asistente-local-de-la-transcripción) |

![Portada de PAIMON con su símbolo en un estudio de audio](docs/assets/promo/photographic-cover.png)

*Ilustración promocional generada con IA. Las capturas de la aplicación que aparecen más abajo corresponden a sesiones sintéticas.* [Procedencia de la portada](docs/assets/promo/photographic-cover.md).

## Descargar, instalar y ejecutar

1. Descarga el ZIP de **PAIMON 0.17.0** en un **Mac con Apple Silicon y macOS 26 o posterior**. [Descargar ZIP](https://github.com/AD0441/PAIMON/releases/download/v0.17.0/PAIMON-0.17.0.zip).
2. Descomprime el archivo y arrastra **PAIMON.app** a **Aplicaciones**. Si ya tienes PAIMON, ciérralo antes de reemplazar la app. El historial se conserva en el almacenamiento local. Si actualizas desde 0.14 o anterior, copia antes las respuestas del Asistente que quieras conservar: esas versiones solo las mantenían en memoria.
3. Abre PAIMON. En **Ajustes → Inteligencia**, elige español o inglés y pulsa **Comprobar disponibilidad**. Si faltan recursos de voz, ve a **Ajustes → Modelos** y pulsa **Autorizar descarga del idioma seleccionado**. Activa **Apple Intelligence** desde Ajustes del Sistema para usar el resumen de Apple, el Asistente, la nueva polaridad textual y las etiquetas de emoción.
4. Pulsa **Importar audio** para empezar con una grabación, o selecciona **Todo el sistema** o una aplicación abierta y pulsa **Iniciar**. Para capturar, concede el permiso de audio del sistema en macOS. Si activas el micrófono, concede también su permiso.
5. Pulsa **Detener** al terminar la captura y abre **Resumen**, **Sentimientos**, **Discurso** o **Asistente**. Para analizar el tono, pulsa **Analizar sentimientos**. Para consultar la sesión, escribe una pregunta y pulsa **Preguntar**.

La descarga tiene firma ad hoc. La notarización y las pruebas de instalación en otros Mac siguen pendientes. La compilación 35 se comprobó en un M1 de 8 GB con macOS 27.3: 189 pruebas distintas ejecutadas sin fallos, incluida una integración con Foundation Models real; 14 opcionales no se ejecutaron en este pase. La revisión manual de interfaz, macOS 26 y las sesiones prolongadas siguen pendientes. [Historial de versiones](https://github.com/AD0441/PAIMON/releases) · [Alcance de las pruebas](docs/CODE-QUALITY.md).

<details>
<summary>Verificar la descarga con SHA-256</summary>

Guarda el archivo de verificación en la misma carpeta que el ZIP y ejecuta el comando desde esa carpeta. [Descargar SHA-256](https://github.com/AD0441/PAIMON/releases/download/v0.17.0/PAIMON-0.17.0.zip.sha256).

```bash
shasum -a 256 -c PAIMON-0.17.0.zip.sha256
```

</details>

## Ayuda para empezar y seguir avanzando

**PAIMON 0.17.0 incluye ayuda completa en español e inglés, sin conexión y sin cargar modelos de IA.** Ábrela desde **Ayuda → Ayuda de PAIMON**, el acceso de la barra lateral o **⌘?**. Los botones **?** de Ajustes y Exportar abren la guía correspondiente. El idioma sigue **Ajustes → Apariencia → Idioma de la interfaz**.

- **Primer resultado guiado:** una grabación breve del presupuesto de un laboratorio, transcripción, resumen con citas y exportación.
- **Instrucciones por tarea:** captura y barra de menús, importación, correcciones, modelos, separación de voces, análisis, Asistente y eliminación de sesiones.
- **Un glosario de 39 términos:** polaridad, emociones, dBFS, Hz, embeddings, participación y otros conceptos, con unidades, ejemplos y límites de interpretación.
- **Recuperación por síntoma:** permisos, ausencia de texto, resumen pendiente, respuestas mal formadas y presión de memoria.

Las 23 entradas de cada idioma también se pueden leer aquí: **[Ayuda en español](docs/help/es.md)** · **[Help in English](docs/help/en.md)**. Comparten el contenido incluido en la app. [Integración y verificación](docs/HELP.md).

![Ayuda de PAIMON en inglés: guía de exportación con buscador y enlaces internos](docs/images/paimon-help-en.png)

## Más continuidad para tus sesiones

PAIMON 0.16.1 refuerza el procesamiento local y la recuperación ante errores, con la misma interfaz y sin dependencias nuevas.

- **Audio guardado mejor sincronizado.** Conserva los tiempos cuando cambia la frecuencia de entrada, por ejemplo al reanudar con otro formato.
- **Procesos locales cancelables.** Los canales de MLX y Parakeet trabajan por bloques y pueden interrumpirse también si el proceso tarda en responder o su entrada está llena.
- **Resúmenes con menos trabajo repetido.** El contexto final consulta una selección acotada del inicio y el final del registro. La recuperación continúa por páginas aunque haya más de 50 trabajos y fallen proveedores antiguos.
- **Borrado recuperable.** Una interrupción o un fallo de SQLite puede restaurar el audio retirado o completar la eliminación al abrir. Si falta terminar la limpieza, PAIMON lo indica.

Estas mejoras se comprobaron con procesos, audio PCM y sesiones sintéticas, además de Foundation Models real. No son una medición general de ahorro de memoria o energía. [Revisión y resultados](docs/CODE-QUALITY.md).

## De escuchar a entender

**Captura el audio del sistema o de una aplicación sin dispositivos virtuales y sin silenciar la reproducción.** Añade el micrófono si quieres registrar tu intervención. Puedes iniciar, pausar, reanudar o detener una sesión desde la barra de menús, y añadir un marcador mientras escuchas.

Si ya tienes el audio, usa **Importar audio** o arrastra un archivo WAV, M4A, AIFF o MP3. La importación trabaja por bloques y conserva el archivo original. Para grabaciones con volumen desigual, puedes activar **Normalizar volumen y comprimir picos** en **Ajustes → Audio y memoria**.

## Resumen local

**Desde 0.16.0, las compactaciones válidas se pueden reutilizar aunque cierres y abras PAIMON.** Si falla una etapa posterior, los grupos ya compactados no necesitan generarse otra vez cuando sus fuentes y configuración siguen iguales. La caché es local, tiene un límite pequeño por sesión y se borra con ella. Las correcciones y la reconstrucción explícita invalidan su reutilización.

La versión **0.15.1** corrigió un bloqueo causado por respuestas que incumplían la extensión de la síntesis. La solicitud pide una respuesta más breve y el único reintento se adapta al motivo del rechazo. Si falla un bloque posterior, se muestran los resúmenes parciales ya guardados y se conserva el punto de avance para reintentar.

**Revisa qué se decidió y qué queda pendiente.** PAIMON reúne el tema, los puntos clave, los acuerdos, las tareas y las preguntas abiertas que encuentra en la transcripción. Cambia entre **Ejecutiva**, **Completa** y **Acuerdos y pendientes** para revisar la misma sesión con distintos niveles de detalle.

![Transcripción con marcas de tiempo e informe de una reunión sintética en PAIMON](docs/images/paimon-session.png)

El resumen se actualiza durante la captura y prepara una síntesis al detenerla. Elige una plantilla de **Reunión**, **Clase** o **Video o podcast** para orientar el informe. Puedes añadir el objetivo de la sesión, su temario o términos que quieras conservar.

<details>
<summary>Ver cómo una cita abre su fragmento</summary>

Abre el icono de evidencia junto al hallazgo para revisar la cita y saltar al texto correspondiente. Si la sesión viene de un archivo importado y el original sigue disponible, también puedes escuchar el intervalo.

![Panel de evidencia de un hallazgo con su cita y marca de tiempo](docs/images/paimon-evidence.png)

</details>

**Copia el informe con formato para Word o Pages**, o expórtalo en **TXT, Markdown, PDF o JSON**. Markdown y PDF conservan los encabezados y el énfasis. En el diálogo de exportación puedes incluir **Sentimientos y datos vocales**, **Discurso y participación** y las **consultas, respuestas y citas del Asistente**. JSON usa el esquema 2 e incluye índices y puntajes originales, clases, intensidad, citas, tiempos, modelos, mediciones vocales e historial completo; los embeddings se representan por distancias, sin guardar los vectores completos. La exportación presenta datos existentes y no ejecuta análisis.

## Sentimientos de la transcripción

Abre **Sentimientos** y pulsa **Analizar sentimientos**. La polaridad local, generada con Apple Foundation Models, combina hasta 48 muestras distribuidas del texto con sus emociones y contexto. El índice va de **−1** (negativo) a **+1** (positivo): las frases factuales se representan como neutras (**0**); los extremos y valores intermedios (**±1/3, ±2/3**) son categorías ordinales, no probabilidades. Las muestras mixtas, inciertas o sin analizar no reciben un cero artificial. Las decisiones y los acuerdos sin juicio de valor quedan neutrales; las voces se analizan aparte.

![Gráfico de polaridad y etiquetas de emoción de seis fragmentos sintéticos](docs/images/paimon-sentiment.png)

*Esta captura conserva el análisis de una versión anterior y datos ilustrativos; no representa la nueva polaridad contextual.* Pulsa un punto para revisar la cita y su contexto. Las etiquetas de emoción describen expresiones del lenguaje; son estimaciones, no una lectura de cómo se siente una persona.

La nueva polaridad requiere **Apple Intelligence disponible**. No requiere descargar un modelo adicional ni usar una API. Si Apple Intelligence no está disponible, no se inventan índices. Los resultados previos de NaturalLanguage se conservan para exportación y se identifican como tales; pulsa **Volver a analizar** para obtener la gráfica nueva. JSON también conserva el puntaje original de Apple para auditoría.

### Voz y vista Mixto

En **Sentimientos → Voz**, revisa intensidad, altura tonal y pausas. Elige qué sonidos quieres detectar en **Ajustes → Modelos → Análisis vocal → Sonidos por detectar**. Puedes buscar risas, aplausos y otras categorías del catálogo de Apple.

En **Mixto**, compara la polaridad de la transcripción con las etiquetas experimentales del modelo vocal elegido. Los dos gráficos comparten escala y cursor. Pulsa un punto para volver al fragmento o escuchar el intervalo si el audio está disponible.

![Dos gráficos alineados en PAIMON: polaridad textual arriba y categorías de voz abajo](docs/images/paimon-mixed.png)

*Vista Mixto con datos sintéticos.* La voz se analiza si conservas el audio o puedes vincular el original. El modelo opcional de voz se descarga, activa o borra desde **Ajustes → Modelos → Emociones de voz**. Sus etiquetas son estimaciones del modelo y no determinan cómo se siente una persona.

En **Ajustes → Modelos → Emociones de voz** puedes descargar, seleccionar o borrar **emotion2vec+ Base** (94 MB), **Large** (195 MB) y **Wav2Vec2 Base SUPERB ER** (122 MB). Solo se carga el elegido. Los embeddings opcionales de Large y SUPERB permiten comparar patrones vocales y explorar cambios entre intervalos; no son probabilidades de emoción. SUPERB se entrenó en inglés y su uso en español es experimental. [Modelos, embeddings y mediciones](docs/VOCAL-MODELS.md).

## Análisis de discurso

**Discurso muestra ahora el avance guardado:** fragmentos revisados, porcentaje y el botón **Continuar análisis** cuando queda trabajo. El conteo procede del checkpoint de SQLite; no es una estimación de tiempo restante.

Desde **0.15.2**, Discurso procesa lotes pequeños y guarda cada avance. Una respuesta incompleta recibe un único reintento con menos contenido y una salida más breve; al volver a pulsar **Analizar discurso**, continúa desde el último bloque confirmado. Los resultados parciales se conservan y aparecen mientras se procesa. El aviso de interpretaciones omitidas indica que faltaban citas verificables.

**Sigue las ideas y vuelve a sus citas.** La pestaña **Discurso** organiza la conversación en seis vistas:

- **Mapa de temas:** temas y subtemas, con sus primeros y últimos momentos.
- **Mapa de argumentos:** propuestas, razones, objeciones y respuestas, con los vínculos que el modelo logra identificar.
- **Evolución de posturas:** mantenimiento, modificación, aceptación o abandono expresados explícitamente. El silencio no cuenta como acuerdo.
- **Participación:** tiempo neto de habla, turnos y promedio por turno, por fuente y hablante cuando hay diarización.
- **Recursos discursivos:** definiciones, analogías, ejemplos, generalizaciones, dudas y expresiones de certeza.
- **Preguntas y respuestas:** preguntas planteadas y respuestas vinculadas cuando su referencia es clara.

El análisis usa **Apple Foundation Models en el Mac**. Pulsa **Analizar discurso** para una sesión terminada o importada. Activa **Discurso automático** antes de iniciar una captura para obtener resultados provisionales por bloques, cada cinco minutos de forma predeterminada, con consolidación al terminar. En Ajustes puedes elegir dos, cinco o diez minutos. PAIMON conserva el avance y consulta un contexto acotado de hallazgos previos; no reenvía toda la transcripción en cada actualización.

Las citas exactas permiten abrir el pasaje de respaldo. En la exportación a TXT, Markdown, PDF o JSON, activa **Discurso y participación** para incluir esos resultados. No se infieren intenciones ni se evalúa la credibilidad de los hablantes. [Funcionamiento y límites](docs/DISCOURSE-LIVE.md).

## Voz durante la captura

**Analiza muestras de voz sin tener que conservar la grabación.** Antes de pulsar **Iniciar**, activa **Vocal en vivo**. En **Ajustes → Modelos → Análisis durante la captura** puedes elegir una ventana de tres segundos cada 15, 30 o 60 segundos; el intervalo inicial es de 30 segundos.

En **Sentimientos → Voz** se muestran las mediciones de intensidad, altura tonal y nivel bajo, los sonidos seleccionados de Sound Analysis y, si está activado e instalado, el modelo de emociones de voz elegido. Los embeddings opcionales de Large y SUPERB permiten comparar la muestra con la anterior: la distancia indica un cambio de patrón vocal, no una probabilidad de emoción.

Las mediciones y etiquetas se guardan aunque **Guardar audio** esté apagado. Ese control también aparece junto a **Iniciar**: actívalo si quieres escuchar o repetir el análisis después. El muestreo no cubre toda la sesión. Bajo presión de recursos o con inferencia ocupada se omite o aplaza trabajo opcional; con Parakeet activo se posponen las inferencias vocales y el discurso para priorizar la transcripción. Las métricas de señal siguen disponibles cuando hay recursos.

## Revisión inteligente de transcripciones

Pulsa **Revisar transcripción** para que Apple Intelligence proponga correcciones usando el contexto y tu glosario, en el Mac. Revisa el original, el reemplazo y su motivo antes de aceptar o rechazar cada propuesta. Puedes elegir **Ortografía y puntuación**, **Contexto y terminología** o **Revisión completa**.

**El original se conserva.** Las propuestas no se aplican automáticamente; las correcciones aceptadas mantienen los tiempos y hablantes. También puedes exportar el texto original sin correcciones. [Cómo funciona la revisión](docs/TRANSCRIPT-REVIEW.md).

## Asistente local de la transcripción

Abre **Asistente** y pregunta, por ejemplo, **«¿Quién enviará la cotización y cuándo?»**. Puedes seguir preguntando sobre esa sesión. Pulsa una cita con su hora para volver al fragmento original. Si los pasajes consultados no respaldan una respuesta, PAIMON te lo indica.

![Dos respuestas del Asistente local con citas que abren el fragmento de los 42 segundos](docs/images/paimon-assistant.png)

El Asistente usa Apple Intelligence en el Mac. En sesiones largas consulta una selección de pasajes relevantes. Las consultas y respuestas nuevas se guardan en SQLite junto con la sesión: la vista muestra las últimas doce, mientras que la exportación incluye el historial completo. Al eliminar la sesión se elimina también ese historial. Las doce consultas que versiones anteriores mantenían solo en memoria no se pueden recuperar. Si editas la transcripción, las respuestas anteriores quedan marcadas como previas a la edición. Las consultas se pausan durante la captura, la importación o la presión de memoria.

## Trabaja con tus sesiones

- **Encuentra una frase.** Busca dentro de una sesión o en todo el historial con **⌘⇧F**. Cada resultado de la búsqueda global te lleva al fragmento. Las marcas de tiempo ayudan a ubicar el pasaje en la grabación.
- **Corrige y marca.** Edita el texto reconocido o restaura el original sin cambiar sus tiempos. Usa **⌘⇧M** para marcar un momento y añadir una nota.
- **Separa voces.** Instala los recursos de diarización desde **Ajustes → Modelos** y activa **Separar voces** antes de capturar o importar. Puedes poner un nombre a las voces que PAIMON logra distinguir. [Requisitos de la diarización](docs/DEPENDENCIES.md#diarización-local-opcional).
- **Conserva o elimina el historial.** Las sesiones, transcripciones, informes y notas se guardan en el Mac. El audio de captura se guarda solo si activas **Guardar audio de próximas sesiones**. Eliminar una sesión retira sus datos y grabaciones de PAIMON. Tus originales y exportaciones se administran por separado.

## Procesamiento local y opciones de configuración

**Apple SpeechTranscriber** transcribe en español o inglés según el idioma que selecciones. El motor de **Apple Foundation Models** genera el resumen. Apple Intelligence también se usa para el Asistente y las etiquetas de emoción. La polaridad textual actual se estima con Apple Foundation Models cuando Apple Intelligence está disponible; los puntajes originales de NaturalLanguage se conservan como referencia histórica.

En **Ajustes → Modelos** puedes preparar alternativas locales. **Parakeet Redux** transcribe audio multilingüe y **MLX con Qwen 1.5B** genera resúmenes. Las descargas se inician al solicitarlas y se pueden borrar desde la app. [Motores, tamaños y preparación](docs/DEPENDENCIES.md).

<details>
<summary>Proveedor externo de resumen opcional</summary>

Google AI (Gemini) está desactivado por defecto. Si decides usarlo, guarda tu propia clave en **Ajustes → Google AI**, en el Llavero de macOS, y selecciona ese motor para la sesión que quieres resumir. El proveedor recibe fragmentos de texto, contexto y resúmenes previos por Internet. La captura, el reconocimiento de voz, el análisis de sentimientos y el Asistente siguen ejecutándose en el Mac. [Configuración y requisitos del proveedor](docs/DEPENDENCIES.md#google-ai-opcional--sin-sdk-externo).

</details>

## Compilar desde el código fuente

Abre `LocalAudioIntelligence.xcodeproj` y selecciona el esquema **LocalAudioIntelligence** con destino **My Mac**. La compilación publicada se preparó con Xcode 27.2, SDK macOS 27.2 y Swift 6.4, con destino mínimo macOS 26.0 y arquitectura arm64.

```bash
./script/build_and_run.sh            # compilar y abrir
./script/build_and_run.sh --install  # instalar en Aplicaciones
./script/test.sh                     # ejecutar las pruebas
```

Las validaciones y sus límites se describen en el [registro de esta versión](docs/CODE-QUALITY.md). La polaridad contextual se contrastó con casos de español e inglés; esto no garantiza precisión general. Las inferencias de Apple requieren sus funciones disponibles en el Mac.

- [Requisitos y estado](docs/REQUIREMENTS.md) · [Limitaciones](docs/LIMITATIONS.md)
- [Arquitectura y privacidad](docs/ARCHITECTURE.md) · [Mediciones en Apple Silicon](docs/PERFORMANCE.md)

## Apariencia y proyecto

PAIMON ofrece interfaz en **español e inglés** y cuatro paletas en **Ajustes → Apariencia**. El modo claro u oscuro sigue la configuración de macOS.

<details>
<summary>Ver las paletas de PAIMON</summary>

![Ajustes de apariencia con las paletas Petróleo, Salvia, Cobre y Grafito](docs/images/paimon-appearance.png)

</details>

<div align="center">
  <p><strong>Creado por Sebastián Pastén F.</strong></p>
  <p><a href="docs/BRAND.md">Identidad de PAIMON</a> · <a href="docs/FAMILY.md">Familia de aplicaciones</a> · <a href="https://www.sebastianpasten.com/desarrollos-aplicaciones-para-mac-software-sdr">Más aplicaciones para Mac</a></p>
  <p><a href="https://ko-fi.com/C0C51WQ1T0"><img src="https://ko-fi.com/img/githubbutton_sm.svg" alt="Apoyar el desarrollo en Ko-fi"></a></p>
</div>
