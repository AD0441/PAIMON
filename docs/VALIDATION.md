# Validación de PAIMON

## Desarrollo · Acuerdos y pendientes

Pasaron 94 pruebas y la compilación Release arm64 con firma verificada. La nueva vista consulta acuerdos, compromisos y preguntas abiertas directamente en el registro de hallazgos. La prueba de AppModel guardó 120 ideas antes del primer acuerdo y verificó que aparecieran dos páginas de resultados filtrados. También comprobó que dos tareas con el mismo texto y distintos responsables se mostraran por separado y conservaran sus citas.

## Desarrollo · síntesis compacta y audio difícil · 10 de noviembre de 2026

Foundation Models recibe pares de identificador y texto. Una medición previa con el tokenizador local dio 328 frente a 287 tokens para el bloque de 12 fuentes sintéticas. Se conserva el esquema de respuesta y la validación de citas. Si al agrupar los hallazgos para la síntesis queda un grupo de un solo elemento, este pasa a la siguiente etapa directamente. Se ahorra una solicitud por cada grupo de ese tipo.

Pasaron 93 pruebas, incluida la importación con Apple Speech en ambos modos. Los dos ensayos nativos de resumen se cancelaron cuando macOS notificó presión de memoria. El efecto sobre la latencia y la calidad de la generación local requiere completar esas pruebas. La [comparación de audio difícil](PERFORMANCE.md#normalización-con-audio-difícil--10-de-noviembre-de-2026) se completó con tres variantes sintéticas.

## Instalación local 0.7.0 (16) · nivel del audio importado y limpieza de sesiones

La compilación 16 quedó instalada en Aplicaciones. Se verificaron la firma, la copia portátil y el respaldo de la compilación 15.

Pasaron 93 pruebas en el M1 de 8 GB y compiló Release arm64 con firma verificada. En la instancia aislada se comprobó que el interruptor de nivel parte apagado y que se puede activar y desactivar en Configuración. SpeechTranscriber reconoció la muestra española en ambos modos. La prueba de señal verificó ganancia para audio bajo, compresión de picos, silencios, tiempos y conservación exacta del archivo original. Queda por medir la precisión con grabaciones ruidosas.

Se probó el borrado con dos sesiones sintéticas. Desaparecieron el texto original y revisado, la búsqueda, el resumen, las notas, el vínculo al audio, las métricas, el trabajo pendiente y las grabaciones con sus tiempos. Se conservó la otra sesión y los archivos externos. Al vaciar el historial, se recuperó espacio de SQLite y quedó vacío el archivo WAL antes de reabrir la base. También pasó la exportación de los cuatro formatos y el reemplazo de un JSON existente.

## Candidata publicada 0.7.0 (15) · 9 de noviembre de 2026

Pasaron 90 pruebas, con 79 del núcleo y 11 de AppModel. La batería incluyó importación real en español con el motor nativo. Xcode compiló Release arm64 en el M1 de 8 GB con macOS 27.3. El destino mínimo es macOS 26.0.

El instalador actualizó Aplicaciones y verificó la firma estricta del bundle y de los dos ZIP extraídos. El ejecutable y el Info.plist del ZIP actual coinciden con los de la copia instalada. El proyecto conserva el enlace a Aplicaciones, el ZIP actual 0.7.0 (15) y el anterior 0.6.0 (13). El ZIP de la candidata tiene SHA-256 `54df730893c6db224535a38ddaaf38a66a6eb9b37afd85c57163985f748595fb`. [Descarga y checksum](https://github.com/AD0441/PAIMON/releases/tag/v0.7.0-rc.1).

El recorrido de captura descrito abajo corresponde a la compilación 14 aislada. La repetición con el paquete distribuido y la prueba en macOS 26 quedan pendientes.

## Captura en Release aislada · 9 de noviembre de 2026

Xcode compiló Release arm64 con destino macOS 26.0. Se ejecutó en el M1 de 8 GB con macOS 27.3. La instancia PAIMON_REVIEW 0.7.0 (14) usó almacenamiento temporal y firma ad hoc verificada. Su identificador es local.audio.intelligence.review.releasecapture y su CDHash es 6b6e8dd4250037e54d07ea98c59320e21281cca1. El modo de revisión mantiene separado el historial y deja Google AI desactivado. La firma y el identificador pertenecen a la instancia aislada.

- **Aplicación específica.** Se seleccionó PAIMON Audio Fixture y se comprobó iniciar, pausar, reanudar y detener. Los dos pases de la muestra guardaron dos fragmentos definitivos completos de la fuente Sistema. Los tiempos quedaron dentro de la sesión de 35,20 s. Foundation Models guardó una síntesis final.
- **Audio global.** Se seleccionó Todo el sistema. La sesión de 13,31 s guardó un fragmento definitivo de Sistema y una síntesis final. La captura se detuvo cerca del final de la reproducción y el texto quedó una palabra más corto que la muestra. El ensayo verifica el tap global y la síntesis. Falta repetir con margen tras el final del audio para verificar la cobertura.
- **Barra de menús.** En la prueba manual asistida se observó la sesión activa en SQLite y luego terminada y visible al volver a la ventana. La sesión de 69,65 s guardó un fragmento completo de Sistema, una síntesis final y cinco citas cotejadas con el texto y sus intervalos. El control remoto no observó individualmente Pausar y Reanudar en el menú.

Las tres sesiones mantuvieron el micrófono apagado y el audio sin guardar. SQLite pasó la comprobación de integridad. Se cotejaron las 14 citas de los resúmenes finales y quedaron cero sesiones activas y cero síntesis en cola. Quedan por verificar el micrófono, ambas fuentes, cada control de pausa/reanudación en la barra y el paquete de distribución.

## Recuperación de resúmenes bajo presión de memoria · 9 de noviembre de 2026

Pasaron 90 pruebas en M1 de 8 GB con macOS 27.3. Son 79 pruebas del núcleo, incluida la importación española con el motor nativo, y 11 de AppModel. Las nuevas regresiones verifican que una advertencia cancela una espera programada, que el control de captura permanece habilitado durante la espera y que la acción Actualizar conserva la solicitud final después de un fallo del motor. Xcode compiló Release en arm64 con destino mínimo macOS 26.0 y la firma pasó la verificación estricta.

El diagnóstico de la grabación de 35:37 muestreó presión normal durante 15 s antes de llamar al motor local. macOS notificó nivel 2 después de 2,09 s de intento y se canceló la generación antes del primer bloque. SQLite pasó `PRAGMA quick_check`, con 166 segmentos, cero síntesis y un trabajo final pendiente. Este ensayo mide la reacción del motor en esas condiciones de memoria. La política nueva de reintentos se verificó por separado en las pruebas de AppModel.

## Revisión de transcripciones · 9 de noviembre de 2026

En M1 de 8 GB con macOS 27.3 pasaron las 88 pruebas (79 del núcleo y 9 de AppModel) y compiló el proyecto Xcode en Debug. La regresión comprueba que el texto revisado aparezca en búsqueda y exportación, que la restauración conserve el intervalo y que una exportación con resumen desactualizado se detenga.

La instancia aislada importó la muestra sintética española con SpeechTranscriber. Se comprobó el inicio de reproducción desde una cita y que el control de detener desapareciera al concluir. Se corrigió un fragmento desde la ventana, se vio el aviso de actualización y Foundation Models regeneró el acuerdo con el texto revisado. SQLite conservó el texto reconocido, el vínculo al archivo y la misma revisión en la transcripción y el resumen. Quedaron cero trabajos pendientes de la muestra sintética. Estos cambios se validaron en desarrollo.

En un reintento de la grabación de 35:37, la síntesis comenzó con presión normal. A los 2,03 s la presión subió a nivel 2 y el diagnóstico canceló la inferencia. La base pasó la comprobación de integridad, conservó los 166 segmentos y mantiene un trabajo final pendiente.

## Candidata local 0.7.0 (14) · 9 de noviembre de 2026

**Xcode Release:** compilación arm64 exitosa en macOS 27.3, con destino mínimo macOS 26.0. Se comprobó el identificador del bundle, la versión, las descripciones de permisos y la firma ad hoc. Tras extraer el ZIP, el ejecutable y el Info.plist coincidieron con el original y la firma estricta volvió a pasar. El paquete local es `PAIMON-0.7.0-candidata.zip`. SHA-256: `a44786ba4373bf88bf89cb86990ad08c09dcb6d23a98abf8e4c48afece265f59`. Durante esa comprobación, Aplicaciones conservaba la versión 0.6.0 (13).

**Grabación de 35:37:** el diagnóstico con el núcleo de la candidata importó el audio local en 22,02 s, guardó 166 segmentos definitivos y registró cero avisos. Al comenzar la fase de resumen, macOS estaba en presión de memoria de nivel 2. El diagnóstico aplazó la inferencia y verificó una base SQLite íntegra con un trabajo final pendiente. La síntesis larga queda por probar cuando el sistema vuelva a presión normal.

Pendientes del paquete Release: captura de una app, audio global, micrófono, ambas fuentes y barra de menús con la firma de la candidata. También quedan por validar captura continua prolongada y ejecución en macOS 26. Los resultados previos de la instancia Debug aislada conservan su alcance.

## Lote de transcripción y síntesis · 9 de noviembre de 2026

**87 pruebas aprobadas** en M1 de 8 GB y macOS 27.3, con 78 del núcleo y 9 de AppModel. La nueva regresión suspende el motor de resumen para comprobar que el texto ya está guardado y que la sesión queda libre para consulta. El trabajo final persiste mientras se genera el informe y se retira al completarse. El motor de voz nativo se ejecutó con la muestra española.

**Xcode Debug aislado:** se importó la muestra sintética y se observó «Transcripción lista», la acción de copiar la transcripción completa y Exportar habilitados. Foundation Models guardó una síntesis final. El resumen general separó la compra acordada del envío de la cotización. El informe clasificó ambos como decisión y tarea, respectivamente, y conservó a Ana y el viernes como datos de la fuente. Las citas de los hallazgos se cotejaron con SQLite. Quedaron cero trabajos pendientes.

La preparación de captura comunica la fase de voz, micrófono o audio del sistema y ofrece abrir Ajustes del Sistema durante la preparación de una fuente. El lote está en código de desarrollo. La comprobación de permisos con este binario y el recorrido de la versión instalada siguen pendientes.

## Desarrollo · 9 de noviembre de 2026

**85 pruebas aprobadas** en Apple M1 de 8 GB, macOS 27.3. Incluyen 77 del núcleo, con importación española real, y 8 de AppModel. La regresión de recuperación se ejecutó en dos estados, importando y finalizando. En ambos, el aviso de presión normal llegó mientras la app estaba ocupada. Al quedar libre, la síntesis se ejecutó, se guardó el resultado final, se retiró el trabajo de la cola y se conservó el fragmento original. La prueba usa un motor controlado para reproducir el orden de eventos sin forzar presión del sistema. El cambio pertenece al código de desarrollo.

**Captura sintética aislada:** en macOS 27.3, el build Debug de desarrollo `local.audio.intelligence.review.stage` obtuvo permiso de audio. El diagnóstico capturó su propia reproducción mediante Core Audio y guardó un definitivo en 11,46 s de sesión. Recibió 1.053 búferes, 769 con señal y 539.136 frames. Foundation Models guardó una síntesis final con cinco referencias cotejadas contra SQLite.

**Controles con fuente específica:** se seleccionó PAIMON Audio Fixture y se verificaron Iniciar, Pausar, Reanudar y Detener en la ventana. Se guardaron dos segmentos de sistema, de 30,05 a 34,54 s y de 47,23 a 57,79 s, dentro de la sesión de 76,78 s. La síntesis final tuvo ocho referencias cotejadas contra SQLite. En ambos recorridos se desactivó el micrófono, no se guardó audio y quedaron cero trabajos finales pendientes. La captura global, el micrófono, la barra de menús y la firma del binario instalado quedan por verificar en esta versión.

[Ensayos locales de rendimiento y duración](PERFORMANCE.md#grabación-real--9-de-noviembre-de-2026).

## Versión 0.6.0 (13)

**Release: BUILD SUCCEEDED.** Se instaló en `/Applications/PAIMON.app` y el proyecto quedó enlazado a esa copia. Firma estricta comprobada en la app y en los dos ZIP extraídos: actual 0.6.0 (13), anterior 0.5.1 (12). Solo se conservan esos dos archivos. [Resultado y SHA-256](evidence/performance-install-verification.json).

**84 pruebas aprobadas:** 77 del núcleo y 7 de AppModel, estas últimas con 13 casos. Incluyen regresiones de respuestas tardías entre sesiones, disponibilidad separada del documento, búsqueda cancelable, conservación de marcadores/evidencias, compatibilidad de preferencias, cuatro paletas, idioma de interfaz y argumentos del catálogo. También se comprueba cerrar el flujo de importación si falla el guardado inicial y rechazar una advertencia de aprobación ausente que el modelo añadía sin respaldo. [Registro](evidence/performance-tests.log).

**Motores reales:** SpeechTranscriber importó la muestra sintética española y produjo los términos esperados. Foundation Models v4 procesó doce fragmentos sintéticos: resumen general, los tres temas y citas originales, seis hallazgos; 38,19 s y 10,25 MB de footprint final del cliente. Estas cifras excluyen los servicios de modelos de Apple y no representan una reunión completa. El resultado está incorporado a la verificación enlazada arriba.

**Interfaz aislada:** bundle `local.audio.intelligence.review`, SQLite, preferencias y servicio de Llavero separados. Se comprobaron las cuatro paletas, español/inglés sin cambiar reconocimiento `es-ES`, persistencia al relanzar, icono y pie lateral, destino de Ko-fi, renombrado, búsqueda, contexto abrir/cancelar y salto de cita al original. Ventanas de 1240 × 800 y aproximadamente 1000 × 702 puntos conservaron título, controles y pie; también se revisó apariencia oscura. Las tres capturas públicas actuales usan exclusivamente esa muestra sintética. El código de preparación de Review está excluido de la compilación distribuida.

Una importación anterior de Review quedó esperando al servicio nativo. Se añadió cancelación explícita durante la preparación y caché positiva de metadatos de recursos durante 60 s, invalidada al instalar o comprobar manualmente. Las siguientes importaciones finalizaron. No se afirma que todos los posibles bloqueos del servicio de macOS estén eliminados.

**Instruments:** Time Profiler de 10 s en Review en reposo, sin captura ni inferencia activa. Una observación separada de 10,12 s registró 0,40 % de un núcleo, RSS entre 19,61 y 20,33 MB; `sample` informó footprint 64,4 MB y pico de proceso 95,1 MB. Son medidas distintas; no se suman ni prueban ahorro, energía o estabilidad durante horas. La traza permanece temporal y no se publica.

**Alcance pendiente:** no se repitió Core Audio/micrófono con la firma de build 13, ni reuniones de varias horas, macOS 26, pesos FluidAudio/MLX o una petición real de Google. La captura histórica siguiente conserva su versión. La firma es ad hoc, sin notarización; TCC puede requerir renovar el permiso al actualizar. La entrega sigue como versión preliminar [0.6.0](https://github.com/AD0441/PAIMON/releases/tag/v0.6.0).

Entorno actual: Apple M1, 8 GB, macOS 27.2 build 26B118, Xcode 27.1; deployment macOS 26.0 arm64. [Entorno registrado](evidence/performance-environment.json).

## Versión 0.5.1 (12) · ajuste de ventana

**Release: BUILD SUCCEEDED.** Firma estricta de la app instalada y de los dos ZIP extraídos: PASS. Actual: 0.5.1 (12); anterior: 0.5.0 (11). Las recompilaciones de la misma versión conservaron el archivo anterior intacto. [Verificación histórica de 0.5.1](https://github.com/AD0441/PAIMON/blob/v0.5.1/docs/evidence/performance-install-verification.json).

La regresión se reprodujo en la app instalada: el área útil tenía 748 puntos de alto, pero NavigationSplitView calculaba 1.593 y centraba el contenido fuera de la ventana. Se acotaron ambas columnas al espacio que reciben. Después, navegación y área útil coincidieron en 748 puntos; al reducir la ventana también coincidieron en 650. Se retiraron del código final las mediciones temporales, que solo registraban rectángulos.

**Revisión visual: PASS.** Sesión vacía y sesión guardada; cabecera, controles, título único, marca de PAIMON y firma visibles. Tamaños observados: 1.240 × 800, 1.440 × 870, 1.440 × 702 y 1.000 × 702 puntos, con barra de herramientas incluida. Se probaron el menú nativo de redimensionado, abrir/cancelar Contexto en tamaño pequeño y aumentar/reducir el divisor por accesibilidad. La proporción del divisor se conserva en SceneStorage. No se publicaron capturas de la conversación del usuario.

Esta corrección modifica únicamente la composición de la interfaz y su versión. La batería de 75 pruebas de los motores y la persistencia sigue siendo la referencia de 0.5.0; no se presenta como una nueva prueba de captura, reconocimiento o Gemini.

## Versión 0.5.0 (11)

**75 pruebas aprobadas**, con Swift 6 y el mismo M1 de referencia. Incluyen las 55 anteriores y cobertura de Google desactivado por defecto, consentimiento por sesión, compatibilidad de los valores locales anteriores, claves fuera de URL/cuerpo, consultas de conexión sin transcripción, JSON truncado y bloqueado, cuotas, tamaño máximo de respuesta, revocación en curso y durante lectura de la clave, referencias originales y rechazo de responsables o acuerdos no respaldados. También comprueban contexto acotado, identidad estable, reconstrucción al cambiar de motor/contexto, vista ejecutiva sin modificar hallazgos, términos con acentos, progreso persistido, importación con búferes de hasta 4.096 frames y conservación de finales al interrumpir. [Registro histórico](https://github.com/AD0441/PAIMON/blob/v0.5.1/docs/evidence/performance-tests.log).

**Importación nativa real: PASS.** `PAIMON_TEST_NATIVE_IMPORT=1 ./script/test.sh` leyó `Tests/Fixtures/spanish-synthetic.aiff` mediante AVAudioFile y SpeechAnalyzer, sin alimentación artificial a ritmo real, produjo texto definitivo en español y lo guardó en SQLite. Se comprobaron micrófonos, cotización y viernes. La batería completa terminó en 1,051 s en esta ejecución; no es una medición general de velocidad para grabaciones largas. En el ejecutor restringido no se podían consultar los idiomas del sistema; la misma prueba fuera de esa restricción pasó. No se descargaron recursos.

**Google AI:** pruebas de contrato con transporte y clave sintéticos; estas pruebas automatizadas no envían conversaciones ni usan credenciales del usuario. Un fallo HTTP 503 informado por el usuario motivó la regresión de recuperación: 503/502 seguidos de éxito, mismos datos POST, máximo tres intentos, Retry-After largo sin repetición temprana, cancelación al revocar la clave durante la espera y ningún reintento para 400/401/403/404/429. En la app instalada se observó posteriormente «Síntesis final actualizada», con la casilla de Google AI seleccionada y sin error pendiente. La clave fue configurada por el usuario; no se incluye contenido de esa sesión en las evidencias. Esto confirma la finalización observada, sin medir cuotas, latencia remota ni auditar la calidad semántica. Los dobles de transporte solo están en las pruebas. La aplicación implementa HTTPS al endpoint oficial. [Estrategia oficial de reintentos](https://ai.google.dev/gemini-api/docs/troubleshooting).

**Release: BUILD SUCCEEDED.** Instalación y firma estricta verificadas, incluidos ambos ZIP extraídos. La recompilación de 0.5.0 (11) conservó intacto el ZIP anterior 0.4.0 (10). [Verificación de 0.5.0](https://github.com/AD0441/PAIMON/blob/6583215/docs/evidence/performance-install-verification.json).

**Interfaz de contexto: PASS.** En Release se comprobaron abrir, cancelar un borrador, guardar y volver a abrir. El contexto aparece en una sheet separada y los controles de captura y los paneles permanecen visibles. ⌘N limpia la selección sin abrir otra ventana. Se usó un borrador sintético sin modificar la transcripción del usuario. La captura en vivo de 0.4.0 sigue siendo evidencia histórica; la importación de un archivo no se presenta como una nueva prueba de Core Audio.

## Publicación histórica · 0.5.1

La versión publicada en esa etapa fue [0.5.1 (12)](https://github.com/AD0441/PAIMON/releases/tag/v0.5.1). El ZIP publicado corresponde al paquete actual verificado, no a una nueva compilación de los motores. Se adjunta SHA-256 para comprobar su integridad. La firma sigue siendo ad hoc, sin Developer ID ni notarización. El icono y las dos imágenes adjuntas son recursos públicos existentes: las capturas mantienen su condición histórica de 0.4.0 y usan únicamente la muestra sintética. No se adjuntan sesiones privadas, credenciales ni pesos de modelos.

Google AI es una alternativa manual para evitar inferencia local del resumen cuando la RAM limita su uso; la protección actual aplaza todos los proveedores mientras detecta presión de memoria. No se ha medido un ahorro de RAM ni se valida un cambio automático de motor. Los resultados de las pruebas se conservan con su versión; la publicación de documentación no representa otra prueba de audio o inferencia.

## Entorno histórico · 0.5.x

MacBook Pro con Apple M1 y 8 GB de memoria unificada. Sistema instalado: macOS 27.2, build 26B5101f. Xcode 27.1, build 27A9275, Swift 6.4. Deployment target del producto: macOS 26.0, arm64. No se afirma haber ejecutado la aplicación en macOS 26: esa validación sigue pendiente.

Xcode se instaló desde la App Store oficial y completó la configuración inicial con la licencia aceptada por el usuario. Los scripts seleccionan su toolchain con `DEVELOPER_DIR`; el selector global del equipo aún apunta a Command Line Tools. Cambiarlo globalmente requiere la contraseña de administrador: `sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer`. Esto no impide ejecutar los scripts del proyecto.

## Compilación

### Rendimiento y estabilidad · versión 0.4.0 (10)

Compilación Release con Xcode: **BUILD SUCCEEDED**. Instalación en Aplicaciones, acceso de la aplicación junto al proyecto y ZIP portátil. El acceso del proyecto sigue a la app instalada porque File Provider volvía a añadir FinderInfo e invalidaba el bundle copiado. El ZIP se extrae y verifica con `codesign --verify --deep --strict`. [Compilación e instalación](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/performance-release-build.log), [verificación histórica](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/performance-install-verification.json), [entorno anónimo](evidence/performance-environment.json).

**55/55 pruebas aprobadas**, con los 35 casos anteriores y cobertura nueva de finalización durante actualización manual, agrupación de solicitudes, cancelación, reducción de contexto, registro duradero, migración, cola final persistente, contrapresión de texto, paginación, reconstrucción sin resucitar hechos descartados, cancelación por memoria de sesiones activas y en cola, restauración de preferencias de diagnóstico y acuerdos frente a asuntos pendientes en español e inglés. [Registro histórico](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/performance-tests.log).

**SpeechTranscriber real desde archivo: PASS.** La muestra sintética produjo el segmento definitivo completo. Tiempo total 10,50 s, CPU del cliente 0,22 s y RSS máximo 20,06 MB; excluye los servicios de modelos del sistema. [Medición](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/performance-file-asr.json), [texto](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/performance-file-asr.log).

**Foundation Models real: PASS.** Doce fragmentos sintéticos, tres temas cubiertos, síntesis general, seis hallazgos y citas tomadas del original. La última repetición, con procesamiento v3, tardó 18,49 s con footprint del cliente de 9,80 MB. El informe conserva negritas, puntos y un único anexo al final. [Medición](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/performance-native-summary.json), [informe](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/performance-native-summary.md).

**Cargas aceleradas de 10/30/60/120/240 minutos: PASS**, hasta 1.440 fragmentos y decisiones exportadas, sin pendientes ni crecimiento de las páginas visibles por encima de sus límites. Se usa un motor determinista de diagnóstico y texto sintético: no es una reunión real de cuatro horas. [Mediciones y alcance](PERFORMANCE.md), [JSON](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/performance-long-sessions.json).

**Cadena completa real de captura: PASS en build 9.** Core Audio Process Tap → SpeechTranscriber → SQLite → Foundation Models → JSON: 1.052 búferes, 538.624 frames, 769 búferes con señal, un segmento definitivo completo y cinco hallazgos. Preparación 0,41 s y captura 11,33 s. Búsqueda, marcador y tiempos comprobados; audio sin guardar. Footprint final del cliente 64,19 MB, sin los servicios del modelo de Apple. Se revisaron en la interfaz texto parcial, texto definitivo, resumen, negritas e iconos de evidencia. [Resultado](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/performance-capture-validation.json), [sesión sintética](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/performance-capture-validation.session.json).

Las repeticiones anteriores fallaron sin búferes tras esperar en `AudioDeviceCreateIOProcIDWithBlock`. TCC registró que la firma ad hoc de la compilación no coincidía con la autorización almacenada, aunque el interruptor de PAIMON estaba activado. El usuario autorizó renovar el permiso y completó Touch ID; repetir el mismo binario pasó. No se reinició el servidor de audio ni se modificó la base de TCC. Se conservan [fallo inicial](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/performance-capture-repeat.json), [fallo antes de renovar](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/performance-capture-before-renewal.json) y [diagnóstico de firma](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/performance-capture-permission-mismatch.json). Build 9 también excluye del reloj la espera de cierre de dispositivos: la muestra pasó de 101,21 s inflados a 11,33 s de captura.

La revisión del resumen detectó que «Falta decidir dónde instalar los equipos» había tomado el acuerdo de otra frase como justificación. **Build 10 / procesamiento Apple v3** valida la decisión contra la frase que contiene el acuerdo. Las dos regresiones cubren español, inglés y el decodificador alternativo. La repetición con Foundation Models real clasificó correctamente comprar micrófonos como decisión, enviar cotización como tarea e instalación como pregunta abierta. [Resultado nativo](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/performance-pending-decision-native.log). Actualizar reconstruye los snapshots Apple anteriores al procesamiento v3 desde el original.

**Captura y controles de Release build 10: PASS.** Tras desbloquear macOS se reprodujo la muestra con la fuente global y el micrófono apagado. La app instalada mostró texto parcial y un único fragmento definitivo idéntico a la muestra, sin duplicados y con tiempos válidos. Pausar → Reanudar → Detener funcionaron desde la interfaz; la sesión terminó a los 25,07 s. Se exportó JSON mediante el diálogo real y se comprobó su contenido. Audio sin guardar y cero sesiones activas al finalizar. La primera tentativa bloqueada se conserva como sesión interrumpida; no se borró contenido del usuario. [Comprobaciones](evidence/performance-release-ui-validation.json), [exportación sintética](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/performance-release-ui.session.json).

**Resumen de esa sesión: aplazado y recuperado posteriormente.** En la comprobación inicial, macOS informó nivel 2 y la interfaz mostró «Síntesis en espera hasta que baje la presión de memoria». Se verificó el trabajo final persistido en SQLite; la primera exportación, conservada como evidencia histórica, contiene la transcripción y ningún hallazgo. Posteriormente se observó el resumen final v3 en la app: cinco hallazgos, citas comprobadas contra el original y cero trabajos pendientes. Se capturaron la vista principal y el popover de evidencia. No se forzó la inferencia ni se cerraron apps del usuario. El disparador exacto de esa recuperación y la transición de presión no se registraron de forma independiente; en la observación posterior el indicador global seguía en nivel 2. [Recuperación y alcance](evidence/performance-summary-recovery.json), [captura de la app](images/paimon-session.png), [citas](images/paimon-evidence.png).

Para repetir sin cambiar la firma de Release: `./script/open_audio_fixture.sh`, elegir **PAIMON Audio Fixture** en PAIMON instalada, **Iniciar**, **Reproducir muestra**, esperar a que termine y **Detener**. Mantener macOS desbloqueado y comprobar **Privacidad y seguridad → Grabación de audio del sistema y pantalla → Sólo grabación de audio del sistema**. No volver a compilar después de autorizar ese binario. El diagnóstico DEBUG completo sigue disponible con `./script/validate_local_audio.sh`, pero una firma ad hoc distinta puede necesitar renovación del permiso.

También faltan sesiones reales prolongadas y macOS 26. Las pruebas de Core Audio de versiones anteriores se conservan abajo como evidencia histórica.

### Corrección de síntesis · versión 0.3.2

El caso reportado conservaba 27 fragmentos y 6 minutos 20 segundos de transcripción, pero sus snapshots finales contenían solo un tema y un punto. El primer lote había aceptado únicamente un título. La validación anterior comprobaba que una cita existiera, sin exigir suficiente relación léxica con la afirmación ni un resumen general obligatorio. El cursor ya había avanzado, por lo que Actualizar volvía a condensar el resultado insuficiente.

La ruta Apple usa ahora un esquema compacto con resumen general obligatorio, puntos concretos y referencias a fuentes locales. Las citas y sus tiempos se resuelven desde SQLite; el texto del modelo no determina las citas. Una comprobación conservadora descarta afirmaciones y referencias sin vocabulario relevante compartido. No sustituye la revisión semántica humana. Se preservan los puntos anteriores y se integra la memoria de resúmenes parciales. La versión de procesamiento invalida resultados antiguos al actualizar y permite reconstrucción explícita desde el original. Un resultado sin síntesis no puede marcarse como final. Los informes admiten varios fragmentos de evidencia por afirmación.

`./script/test.sh`: **35 pruebas aprobadas**, incluidas nueve regresiones nuevas: cita introductoria irrelevante, resumen general obligatorio, referencias locales y exportación en cuatro formatos, cursor sin avance ante un título aislado, reconstrucción de la versión anterior, conservación de puntos previos y estado parcial ante final insuficiente, lectura de datos antiguos, varios puntos de una misma fuente sin duplicados por puntuación y exclusión de saludos/problemas de micrófono ajenos a la síntesis. [Registro](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/summary-quality-tests.log).

`LAICheck --validate-summary`: **PASS** con Foundation Models real y 12 fragmentos sintéticos, tres temas cubiertos, síntesis general obligatoria y referencias originales. Tiempo total 24,22 s y footprint propio del diagnóstico 10,13 MB; no incluyen CPU ni memoria de los servicios del modelo de Apple y no certifican consumo global ni una reunión prolongada. [Resultado](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/summary-quality-native.json), [registro](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/summary-quality-native.log), [informe sintético](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/summary-quality-synthetic.md).

El registro del usuario se reconstruyó en una base temporal y solo se publicó el snapshot completo al tener éxito. Se conservaron los 27 fragmentos originales y se obtuvieron tema, resumen general y siete puntos. El Markdown corregido contiene una transcripción idéntica a la del archivo original y todas las referencias se comprobaron contra los fragmentos guardados. El archivo original no se sobrescribió. El texto privado no se incorporó al repositorio ni a estas evidencias. Se verificaron en la app instalada la síntesis guardada y el popover con varias referencias. La selección local de motor quedó en Apple, disponible; MLX no estaba preparado.

La compilación final **0.3.2 (7)** terminó con BUILD SUCCEEDED y actualizó ambas copias de PAIMON. Se comprobó que sus ejecutables coinciden y que la firma estricta de Aplicaciones es válida. El único aviso de Xcode fue la omisión de metadatos App Intents, que este producto no utiliza. [Registro](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/summary-quality-build.log). La captura y el reconocimiento de audio no se modificaron ni se repitieron en esta corrección; las pruebas nativas de este cambio usan texto local.

### Identidad PAIMON · versión 0.3.1 (5)

El PNG original `Sinora_icono.png` se copió exactamente a `Resources/Brand` y se generó `Resources/Paimon.icns` con las resoluciones estándar mediante `sips` e `iconutil`. Se verificó por SHA-256 que la copia original coincide con el archivo entregado y que el icono incluido en el bundle coincide con el recurso del proyecto. El producto y el ejecutable ahora se llaman PAIMON; el identificador y las rutas de datos conservan su identidad anterior. [Verificación](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/paimon-branding-verification.json).

`./script/build_and_run.sh --install`: **BUILD SUCCEEDED**, instalada `/Applications/PAIMON.app` y copiada `PAIMON.app` junto al proyecto. Ambas contienen el mismo ejecutable. Firma estricta de la copia instalada: correcta. File Provider sigue incorporando FinderInfo a la copia del proyecto, afectando su verificación estricta; no bloquea la instalación de la copia verificada en Aplicaciones. Las copias con el nombre anterior se retiraron a un respaldo temporal indicado en el registro. [Registro de compilación e instalación](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/paimon-branding-build.log).

`./script/test.sh`: **26 pruebas aprobadas** tras la compilación final. [Registro](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/paimon-branding-tests.log). No se añadieron modelos ni se repitió la captura de audio por este cambio de identidad. Se comprobó visualmente el icono en la barra lateral y el panel nativo **About PAIMON**, la versión 0.3.1 (5), el nombre de la ventana y de los menús, y los textos **Local Audio Intelligence** y **Transformando sonido en conocimiento.**

### Validaciones anteriores

- `./script/build_and_run.sh --verify`: Xcode genera la `.app` y la abre. Resultado: **BUILD SUCCEEDED** y proceso verificado.
- `./script/build_and_run.sh --install`: genera una copia Release en la carpeta del proyecto y otra en `/Applications/Local Audio Intelligence.app`. Firma ad hoc comprobada con `codesign --verify --deep --strict`; ejecutable arm64 y dependencias enlazadas del sistema. Es una instalación local, sin notarización para distribución.
- `./script/test.sh`: **26 pruebas aprobadas** con Swift Testing. Véase [registro](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/swift-tests.log).
- FluidWorker con el código de FluidAudio 0.17.3 y el manifiesto reducido: **compilación correcta**. Se comprobó que una carpeta sin modelos devuelve un error local estructurado, sin intentar descargarlos. No se ejecutó Parakeet con pesos reales.
- `mlx_summary.py`: sintaxis validada. MLX y sus pesos no se instalaron ni se ejecutaron.

Las pruebas comprueban desbordamiento y recuperación del anillo, downmix, VAD con histéresis, conversión PCM y continuidad entre bloques, reapertura SQLite, parciales no persistidos, búsqueda literal, borrado en cascada y de audio, paginación/exportación de 240 fragmentos en los cuatro formatos, contenido y acentos del PDF mediante PDFKit, esquemas Foundation Models, rechazo de citas e identificadores inexistentes, responsables/fechas fuera de la cita, cursores de resúmenes acumulativos, deduplicación de tareas reformuladas y formato de informe copiable.

## Herramientas de sesión · versión 0.3.0

Se añadieron seis pruebas de marcadores y notas persistentes, paginación, borrado en cascada, búsqueda FTS5 con acentos/prefijos/correcciones y operadores tratados literalmente, migración reanudable desde una base anterior de 250 fragmentos, compatibilidad de preferencias antiguas, cambio de plantilla sin pasadas adicionales en la actualización normal y exportación de 101 notas completas en los cuatro formatos. Las pruebas de formato del informe anterior siguen aprobadas.

`LAICheck --summary lecture` ejecutó Foundation Models real con texto sintético sobre corriente, amperios y ley de Ohm. Produjo conceptos e ideas con citas validadas: **PASS**. No se instalaron modelos adicionales. [Registro](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/template-class-native.log).

`LAICheck --benchmark-tools /tmp/lai-tools-benchmark.json` midió SQLite aislado con 1.200 fragmentos sintéticos, 200 búsquedas y 200 escrituras concurrentes. Percentil 95: **3,145 ms por búsqueda**, **3,086 ms por escritura durante búsquedas**; máximos observados 29,051 y 28,781 ms respectivamente. El footprint del proceso de diagnóstico pasó de **3,44 a 4,52 MB**. [Datos](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/session-tools-benchmark.json), [registro](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/session-tools-benchmark.log). No se cargaron audio ni modelos: esta medición no certifica CPU total, batería o rendimiento de reuniones largas.

Se repitió la cadena de audio real con la versión 0.3.0: **PASS**, 1.049 búferes, 537.088 frames, 768 búferes con señal, transcripción definitiva, cuatro hallazgos, coincidencia en la búsqueda global y un marcador persistido. La preparación duró 2,11 s y la captura 12,88 s; las marcas de la transcripción quedaron dentro de la duración de la sesión. Se corrigió el reloj para excluir una espera prolongada de permisos/dispositivos y el tiempo de finalización del reconocimiento. Footprint propio al acabar: **59,84 MB**; no incluye servicios de modelos de Apple. Audio capturado sin guardar. [Resultado](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/tools-capture-validation.json), [sesión sintética](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/tools-capture-validation.session.json).

En Release instalada se verificaron ⌘⇧F, la búsqueda de «cotización», la apertura del fragmento de prueba, ⌘⇧M para crear otro marcador, la edición de una nota y su persistencia al volver a cargar la sesión, las tres opciones del selector Plantilla y la casilla Marcadores y notas de la exportación. Estas acciones se realizaron sobre la sesión sintética; no se modificó el texto de una sesión del usuario.

La compilación final Release 0.3.0 (4) terminó con **BUILD SUCCEEDED** y se abrió desde Aplicaciones, restaurando la selección del usuario. Las dos copias contienen el mismo ejecutable. La firma estricta de Aplicaciones pasa; el instalador verificó también la copia del proyecto, pero File Provider volvió a añadir FinderInfo después y la comprobación estricta posterior de esa copia falla incluso tras retirarlo. Es la limitación de la carpeta sincronizada descrita más abajo; para uso habitual se recomienda la copia instalada en Aplicaciones. El único aviso de compilación fue la omisión de metadatos App Intents, que este producto no usa.

## Informe copiable

La versión 0.2.0 usa una estructura compartida para la vista, el portapapeles y los documentos: título y metadatos, resumen general, puntos clave, acuerdos, tabla de compromisos, preguntas y conclusiones. Omite secciones vacías y conserva los campos desconocidos como «No especificado». Los conceptos destacados se toman literalmente del texto; el formateador no genera afirmaciones.

Se verificó el recorrido RTF de ida y vuelta: títulos y conceptos mantienen la fuente en negrita y los compromisos conservan celdas `NSTextTableBlock`. El HTML del portapapeles también usa una tabla real. Las pruebas del PDF comprueban fuentes en negrita, tablas que continúan entre páginas sin perder texto, siete iconos con destinos internos válidos y la exclusión del anexo cuando se desactiva. Se generaron y revisaron visualmente las páginas de un informe de prueba con contenido sintético local. La navegación a evidencia de una sesión de 640 fragmentos carga como máximo 300, incluyendo el fragmento antiguo solicitado.

En la aplicación Release 0.2.0 instalada se verificaron el diseño, la apertura del popover de evidencia, el botón **Ir al fragmento**, el cambio a **Copiado** y la opción **Anexo de evidencias** en la exportación. Ambas copias contienen el mismo ejecutable; se comprobó su firma durante la instalación. El instalador elimina únicamente FinderInfo y ResourceFork del bundle del proyecto y reintenta la verificación ante la incorporación asíncrona de metadatos por File Provider. Se observó que File Provider puede volver a añadir FinderInfo a la copia del proyecto después de instalarla: esto vuelve a afectar su verificación estricta y requiere limpiar ese atributo. La copia de Aplicaciones no presentó ese problema.

## Recuperación de respuestas incompletas

La lectura de una respuesta estructurada descarta los hallazgos sin campos obligatorios y conserva los demás para validar sus citas. Nunca completa un campo faltante con contenido inventado. Se comprueba `GeneratedContent.isComplete`; una respuesta incompleta o sin evidencia dispara un reintento acotado a tres hallazgos en una sesión nueva. Si vuelve a fallar, se muestra una explicación en español y la opción de reintentar mediante **Actualizar resumen**.

Las pruebas reproducen claves ausentes, tipos incorrectos, valores nulos, JSON truncado y recuperación del cursor después de un fallo. El resumen guardado y la transcripción permanecen disponibles durante el fallo. También se ejecutó `LAICheck --summary` con Foundation Models real y texto sintético local: **PASS**, con citas verificadas. [Registro](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/summary-recovery-native.log).

## Cierre por presión de memoria

Durante la instalación se identificó en un informe local un fallo de aislamiento (`_dispatch_assert_queue_fail`) dentro del callback de `AppModel.bootstrap`. Dispatch ejecutaba el callback en una cola global, mientras la clausura heredaba `MainActor`. Se marcó el callback explícitamente `@Sendable`; la actualización observable de la interfaz permanece dentro de `Task { @MainActor ... }`. Se recompiló Release, se abrió la copia instalada y se repitieron las 14 pruebas correctamente. No se indujo presión de memoria global para probar este cambio.

## Audio y modelos reales

La muestra incluida en `Tests/Fixtures` es voz sintética producida localmente por macOS. Es un archivo de prueba, no una transcripción predeterminada de la aplicación.

1. **Archivo → SpeechAnalyzer real:** la voz española produjo el texto completo del archivo, sin cierres prematuros. [Transcripción](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/file-transcription.log).
2. **Audio reproducido → Core Audio process tap → SpeechAnalyzer → SQLite → Foundation Models:** **PASS**. Se reprodujo la muestra desde la app y se capturó únicamente el audio de ese bundle mediante el mismo servicio utilizado para seleccionar aplicaciones. Se obtuvieron 1.049 búferes, 537.088 frames y 768 búferes con señal, una transcripción definitiva y tres hallazgos con citas verificadas. El modelo extrajo «Ana» y «viernes» de la cita correspondiente. No se guardó audio capturado. [Resultado medido](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/capture-validation.json), [sesión exportada](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/capture-validation.session.json).
3. **Foundation Models:** disponibilidad y español comprobados con APIs oficiales; generación estructurada real, validación de citas y ausencia de conexión a servicios remotos en el código de ejecución.

Una regresión detectada y corregida durante la prueba consistía en añadir el tail del resampler a cada bloque, creando solapamientos temporales. La versión final conserva el convertidor por fuente, usa un contador de frames monotónico, vacía el último bloque y mantiene el reloj común al reanudar.

Para repetir la cadena completa, sin grabar otras aplicaciones:

```bash
./script/validate_local_audio.sh
```

La validación es una opción explícita de compilaciones DEBUG, reproduce una muestra audible y requiere el permiso de audio del sistema. Los botones de la aplicación normal siempre capturan/transcriben audio real; no presentan resultados simulados.

## Recursos medidos

- Al finalizar la prueba completa: aproximadamente **55 MB de footprint propio** y 54 MB de RSS de la aplicación.
- Diagnóstico de archivo: pico de RSS **18.9 MB**, 12.49 s de tiempo total con alimentación a ritmo real y 0.12 s user + 0.09 s sys del proceso cliente. [Medición](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/file-transcription-resources.log).
- Instruments Time Profiler: captura real de **10 segundos**, posterior a la prueba. [Registro](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/instruments.log), [tabla de contenido saneada](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/idle-profile-toc.xml), [estadísticas](https://github.com/AD0441/PAIMON/blob/v0.4.0/docs/evidence/idle-profile-stats.json). La traza original permanece en `/tmp/lai-idle.trace`; se omitió del proyecto porque Instruments incluye metadatos del entorno del usuario.

Estas cifras **no incluyen la memoria ni el CPU de los procesos de modelos de Apple** y no certifican el consumo global, batería o latencia de una reunión prolongada. No se calcula un porcentaje de CPU a partir del número de filas del perfil.

## Comprobación manual que falta

Repetir en macOS 26; reuniones de varias horas; español e inglés con cambios de idioma; selección de distintos reproductores y aplicaciones de reunión; permisos denegados/revocados; conectar/desconectar dispositivos; eco acústico; presión de memoria sostenida; backend Parakeet con pesos instalados; backend MLX con su entorno y modelo opcionales. La captura global y la mezcla acústica sistema/micrófono requieren repetir esos escenarios con material autorizado.

## Diarización local · 10 de noviembre de 2026

PAIMON 0.7.1 (17) se compiló en Release arm64, se instaló en Aplicaciones y se comprobó el inicio del proceso. Se validó la firma estricta de los dos respaldos extraídos y la coincidencia del ejecutable del ZIP actual con el de Aplicaciones.

| Respaldo local | Versión | SHA-256 |
| --- | --- | --- |
| `PAIMON-actual.zip` | 0.7.1 (17) | `198bf49f499cf956c861eba958b54e05c8c1daa4aab6636033d2f8944330203f` |
| `PAIMON-anterior.zip` | 0.7.0 (16) | `8f4ec3949a460aeb253aca8dbef334ea94109c640be208166bffe95c3da7f7ad` |

- MacBook Pro M1 con 8 GB. Xcode compiló PAIMON Release arm64 y se verificó su firma local. Compiló también FluidWorker con FluidAudio v0.17.3 en modo Release.
- `PAIMON_TEST_NATIVE_IMPORT=1 ./script/test.sh` pasó 96 pruebas, incluidas importación con Apple Speech y audio sintético, activación y desactivación de la integración mediante un ejecutable de prueba, alineación temporal, separación de fuentes, nombres persistentes y borrado en cascada. Se comprobó la respuesta de FluidWorker real cuando faltan los modelos.
- Para reproducir la prueba pendiente con inferencia real, [prepara los modelos](DEPENDENCIES.md#diarización-local-opcional), activa **Separar voces** e importa un audio de prueba con al menos dos voces alternadas y turnos de varios segundos. Comprueba que una voz que reaparece conserva su etiqueta. Pulsa la etiqueta, guarda el nombre y vuelve a abrir la sesión. Después reproduce el mismo audio en otra aplicación y repite con captura del sistema, incluyendo una pausa y reanudación.
- Pendientes la precisión con dos o más voces, el retraso en captura real y la memoria adicional de Core ML. Las pruebas automáticas de etiquetas verifican la integración y usan respuestas deterministas.

## Descarga de modelos desde Ajustes · PAIMON 0.7.2 (18)

Xcode compiló Release arm64 y se verificó el inicio desde Aplicaciones. El ejecutable FluidWorker y su licencia están dentro del bundle firmado y del ZIP actual. Se verificó la firma de ambos ZIP extraídos.

`PAIMON_TEST_NATIVE_IMPORT=1 ./script/test.sh` pasó 97 pruebas. El instalador aceptó un archivo con el digest correcto, reutilizó una instalación íntegra y descartó una descarga alterada sin dejar restos. Las consultas de cabecera a ambos pesos y al aviso de atribución devolvieron HTTP 200. La descarga de los pesos queda a cargo del botón explícito en Ajustes.

| Respaldo local | Versión | SHA-256 |
| --- | --- | --- |
| `PAIMON-actual.zip` | 0.7.2 (18) | `040d10fcd2ddd9263d0d0f196f3eec4d0c23a66bf35a1d30e834f522b188523c` |
| `PAIMON-anterior.zip` | 0.7.1 (17) | `47ad0ffc3ded763b14a019dd5343f2177031dfb1c312b4abc612612b66913423` |

## Modelos opcionales desde Ajustes · PAIMON 0.7.3 (19)

Xcode compiló Release arm64 y PAIMON inició desde Aplicaciones. FluidWorker y el puente de MLX están en el bundle firmado y en el ZIP actual. Se verificó la firma de los dos respaldos.

Pasaron 98 pruebas con `PAIMON_TEST_NATIVE_IMPORT=1 ./script/test.sh`. Los tres paquetes aceptaron archivos de prueba íntegros y descartaron los alterados. Si falla la preparación de MLX, la instalación no publica pesos ni deja archivos temporales. Se verificó mediante URLSession un archivo de configuración real de Qwen y su digest. El Python portátil verificado instaló MLX en una carpeta temporal y ejecutó una operación en la GPU del M1 después de mover esa carpeta. Queda la prueba de inferencia con los pesos completos, que se descargan al pulsar el botón en Ajustes.

| Respaldo local | Versión | SHA-256 |
| --- | --- | --- |
| `PAIMON-actual.zip` | 0.7.3 (19) | `6358a80f4817b0c9a8fb6b34b09ebc3a6af651597e501ab7ffcbd7c6582260d3` |
| `PAIMON-anterior.zip` | 0.7.2 (18) | `499ac860c1aaeb2dac83cabfb918645935aeee54dc59e2d0574fb8030f00daf2` |

## Instalación manual de MLX · PAIMON 0.7.4 (20)

La configuración manual se abre en un panel separado. Xcode compiló Release arm64 y PAIMON inició desde Aplicaciones. Se comprobaron las traducciones incluidas en el bundle y pasaron las 98 pruebas. Se verificaron la firma de ambos respaldos y la coincidencia del ejecutable instalado con el ZIP actual.

| Respaldo local | Versión | SHA-256 |
| --- | --- | --- |
| `PAIMON-actual.zip` | 0.7.4 (20) | `4d3c6ff9c30054729b94027c66496929c4862d7b2e474afae0c4f09ce5069dfc` |
| `PAIMON-anterior.zip` | 0.7.3 (19) | `1fbd758982cf3100f730ce01833eeae455854eb841e7c7cbcead675983e64e3d` |

## Corrección de Parakeet · PAIMON 0.7.5 (21)

En el M1 de 8 GB, las muestras de pila de la instancia abierta y del ejecutable aislado encontraron a Parakeet Redux esperando la preparación de Core ML para el Neural Engine. Con CPU y GPU, Core ML cargó el encoder en 1,39 s. El ejecutable corregido transcribió la muestra sintética de 9 s en 10,37 s en la primera ejecución. La prueba de importación mediante PAIMON reconoció el texto y terminó en 4,51 s con los recursos ya preparados.

La suite pasó 100 pruebas, incluidas las importaciones reales con Apple Speech y Parakeet y el corte de voz continua al límite de 240.000 muestras. Para repetir la prueba de Parakeet, configura `PAIMON_TEST_PARAKEET_WORKER` con la ruta de FluidWorker corregido y `PAIMON_TEST_PARAKEET_MODELS` con la carpeta de Parakeet instalada, y ejecuta `./script/test.sh`. Se verificó la compilación Release arm64. La prueba utiliza únicamente el audio sintético del proyecto.

Se reconstruyó e instaló la compilación 21 cuando terminó la importación activa. El ejecutable reconstruido transcribió la misma muestra en 4,18 s y coincide byte a byte con el auxiliar de la app instalada. Se verificaron las firmas de ambos ZIP extraídos.

| Respaldo local | Versión | SHA-256 |
| --- | --- | --- |
| `PAIMON-actual.zip` | 0.7.5 (21) | `73edfb9621a376e26c836af6a7b8998cdc422ee693fcb731592965371a647fd9` |
| `PAIMON-anterior.zip` | 0.7.4 (20) | `965cee27f789e1685a85e0ab95167dd4d8947fb76371f36cf1b2b26475f656d5` |

## Sentimientos en la transcripción · PAIMON 0.8.0 (22)

Compilación Release arm64 verificada en el M1 de 8 GB con macOS 27.3. Pasaron 107 pruebas, entre ellas las 13 de la aplicación y las importaciones reales con Apple Speech y Parakeet sobre audio sintético. El análisis de polaridad se comprobó con muestras en inglés y español. En este equipo, NaturalLanguage ofreció `sentimentScore` en ambos idiomas y Foundation Models indicó soporte para inglés, español y español de Chile. La prueba real de `.contentTagging` reconoció etiquetas en una expresión de preocupación y no clasificó el desacuerdo de la muestra como enojo. Los casos de modelo indisponible e idioma incompatible conservaron la puntuación disponible, con etiquetas vacías.

También se probó texto vacío, división de texto largo, escala por secuencia al faltar tiempos, detección de cambios sin unir valores ausentes, y reapertura e invalidación de la caché de SQLite. El análisis lee páginas de 120 filas. Divide ediciones excepcionalmente largas en citas de hasta 650 caracteres. El gráfico conserva los valores devueltos por Apple y las marcas de los segmentos originales. El etiquetado utiliza hasta 48 citas, prioriza cambios y extremos y distribuye las restantes entre el inicio y el final. La interfaz indica la cobertura. Los 48 fragmentos son un límite de inferencia de PAIMON, independiente de la disponibilidad de idiomas de Apple.

Para repetir el etiquetado real en un Mac compatible, ejecuta `PAIMON_TEST_SENTIMENT_FOUNDATION=1 ./script/test.sh`. La disponibilidad de ambos frameworks se comprueba en ejecución. Las pruebas no usan conversaciones personales ni servicios remotos.

Se instaló y abrió PAIMON 0.8.0 desde Aplicaciones. La compilación instalada coincide con el ZIP actual. Se validaron las firmas de los ZIP extraídos.

| Respaldo local | Versión | SHA-256 |
| --- | --- | --- |
| `PAIMON-actual.zip` | 0.8.0 (22) | `37d6bdd5add318ddc49d1ddf9a7d8e45875db348c803c935344726d29db1a8bb` |
| `PAIMON-anterior.zip` | 0.7.5 (21) | `d05b1d3756112c1c748de0aabe75bf0c1de21318a4253280d669efe62a757fb4` |

## Lectura de los puntajes de polaridad · PAIMON 0.8.1 (23)

Se renderizó el gráfico con −1, 0 y +1 como datos sintéticos y se comprobó que cada punto coincidía con su marca del eje vertical. Una frase informativa en español recibió −0,8 de NaturalLanguage en este Mac. La variante sin puntuación recibió −1. La vista conserva los valores originales y muestra cuántos fragmentos recibieron exactamente el mismo extremo cuando constituyen la mayoría de al menos cinco fragmentos con puntaje.

Las etiquetas de emoción incluyen sus citas y el salto destacado muestra ambos puntajes. Pasaron 108 pruebas, incluidas las de concentración en un extremo, cambios entre fragmentos y análisis nativo. Se compiló Release, se instaló PAIMON en Aplicaciones y se verificaron las firmas de ambos respaldos.

| Respaldo local | Versión | SHA-256 |
| --- | --- | --- |
| `PAIMON-actual.zip` | 0.8.1 (23) | `3c594155e5322f06d2555f36c6c666b958aa04f4caf2c89bfd7da0275fe554ef` |
| `PAIMON-anterior.zip` | 0.8.0 (22) | `0a7566cb35d9584308c0b6be045ef824ffe99576d3cf78530f69394b55d91456` |

## Asistente local de la transcripción · PAIMON 0.9.0 (24)

Compilación Release arm64 verificada en el M1 con 8 GB y macOS 27.3. Pasaron 111 pruebas con las integraciones locales habilitadas. La prueba del asistente usó una transcripción sintética. Apple Intelligence respondió qué se había acordado comprar con una cita del segmento original y se abstuvo cuando se le preguntó por un dato ausente. Otras pruebas verificaron el límite de búsqueda, el aislamiento entre sesiones y el rechazo de citas inventadas o atribuidas al fragmento incorrecto. Para repetir la prueba real del asistente, ejecuta `PAIMON_TEST_ASSISTANT_FOUNDATION=1 ./script/test.sh` en un Mac con Apple Intelligence disponible.

En la ventana aislada de Release se importó una segunda muestra de 48 s generada con la voz local de macOS. El Asistente respondió dos preguntas y una cita abrió el fragmento de los 42 s. Sentimientos calculó seis puntos y mostró las etiquetas y la explicación del cambio de polaridad. Las imágenes publicadas muestran esta sesión sintética.

PAIMON 0.9.0 se instaló en Aplicaciones. Se comprobó la firma de la aplicación instalada y la de cada respaldo extraído.

| Respaldo local | Versión | SHA-256 |
| --- | --- | --- |
| `PAIMON-actual.zip` | 0.9.0 (24) | `9ef35ae7016eef3a1e166a6a8bcbe0bc7f09db57aad1a1b38e5ba001a5a6ace4` |
| `PAIMON-anterior.zip` | 0.8.1 (23) | `ba4a8fdd73e73baad62a96970851643f534f4a9516d6ebe197a7286af26247d6` |

## Análisis vocal local · PAIMON 0.10.0 (25)

Activa **Ajustes → Modelos → Análisis vocal → Mostrar Voz en Sentimientos**. Abre una sesión terminada con su audio importado vinculado o con audio de captura guardado y selecciona **Sentimientos → Voz → Analizar voz**. Elige la pista cuando estén disponibles sistema y micrófono. Pulsa un intervalo del gráfico para ver intensidad en dBFS, altura estimada en Hz, variación tonal y tiempo de nivel bajo. El ritmo se estima en palabras por minuto a partir del fragmento de transcripción que coincide. Si hay texto o audio disponible para ese intervalo, la vista permite saltar al fragmento o reproducirlo.

La medición lee ventanas de hasta 100 ms con AVFoundation y calcula RMS y autocorrelación con Accelerate. El gráfico usa hasta 900 intervalos por pista. El umbral de −46 dBFS distingue señal de nivel bajo, sensible al volumen de grabación y al ruido. Las pistas archivadas conservan su reloj de sesión y los huecos sin captura. El cálculo empieza por solicitud, se cancela al ocultar Voz o empezar una captura, y se cancela durante presión de memoria. Los resultados de Voz se mantienen en la vista mientras la sesión está abierta en Sentimientos.

En el M1 de 8 GB pasaron 115 pruebas, incluidas las integraciones nativas de voz y el asistente. Las pruebas nuevas verificaron RMS, dos frecuencias conocidas, silencio, pistas separadas, pausas del archivo y búsqueda de transcripción por fuente. El archivo sintético de 15:05 produjo 453 puntos y su prueba pasó en aproximadamente 5 s, incluida la preparación del archivo y durante la ejecución de la suite. En la instancia aislada de Release se activó Voz, se analizó un audio español importado y se comprobó el salto a la transcripción.

Se probó aparte el candidato **emotion2vec+ Base Core ML de 8 bits**, revisión `704a2cac36227869e3296996f2c4d3a06fc68683`. Se descargaron temporalmente cinco archivos, con 93.716.464 bytes verificados. En un fragmento de voz sintética de 3 s, ambas configuraciones devolvieron nueve probabilidades válidas y la etiqueta principal neutra. Con CPU, la carga tomó 398 ms, la primera predicción 103 ms y la mediana de cinco predicciones siguientes 81 ms. La huella máxima del proceso de prueba fue 105 MB. Con CPU y GPU, los tiempos fueron 1.979, 3.176 y 55 ms, con una huella máxima de 238 MB. Las cifras son de una sola ejecución por configuración y la huella corresponde al proceso, sin contabilizar por separado servicios del sistema. La calidad con voces reales de español chileno y ruido queda por validar antes de añadir la descarga a Ajustes. [Ficha de la conversión](https://huggingface.co/happyface-studio/emotion2vec-plus-base-coreml).

Se instaló PAIMON 0.10.0 en Aplicaciones. Se verificaron las firmas de la app y de los respaldos 0.10.0 (25) y 0.9.0 (24).

## Risas y aplausos · PAIMON 0.11.0 (26)

En una sesión terminada con audio, abre **Sentimientos → Voz**, elige la pista y pulsa **Buscar risas y aplausos**. Cada resultado indica el intervalo de la sesión y permite escucharlo o ir a un fragmento de transcripción coincidente. El clasificador integrado de Sound Analysis trabaja por solicitud. PAIMON conserva las detecciones con puntuación de al menos 0,65 en ventanas de 1,5 s con 50 % de solape, reúne las ventanas contiguas del mismo tipo y muestra hasta 200 eventos. Al analizar audio archivado conserva el reloj de cada fuente y descarta ventanas que cruzan una pausa de grabación. La puntuación y los tiempos dependen del clasificador.

Pasaron 117 pruebas. La integración nativa detectó risas y aplausos en dos grabaciones de referencia, y no produjo eventos en la muestra sintética que solo contiene voz. Las pruebas de sincronización comprobaron el intervalo original de audio, la separación por pista, la fusión de ventanas y el descarte al cruzar una pausa. [Clasificador de Apple](https://developer.apple.com/documentation/soundanalysis/classifying-sounds-in-an-audio-file?changes=_8_9_8%2C_8_9_8).

Para repetir la integración, descarga las grabaciones públicas [Bursting out laughing, de ezwa](https://commons.wikimedia.org/wiki/File:Bursting_out_laughing.ogg) y [Applause after a concert, de Amada44](https://commons.wikimedia.org/wiki/File:Sound_Effects_-_Applause_after_a_concert.ogg). Convierte cada una a WAV PCM, mono a 16 kHz y con un máximo de 18 s mediante FFmpeg. Nombra los archivos `laughter.wav` y `applause.wav` y ejecuta la prueba con su directorio.

```bash
PAIMON_TEST_SOUND_FIXTURES=/ruta/a/las/muestras ./script/test.sh --filter appleSoundAnalysisRecognizesLaughterAndApplauseAndSkipsSpeech
```

En la instancia aislada de Release, una mezcla de 42 s con voz sintética y las dos grabaciones de referencia produjo dos intervalos de risa y uno de aplausos. Se comprobó el salto desde el primer evento al fragmento coincidente. Se compiló e instaló Release arm64 y se verificaron las firmas de la app y de los respaldos 0.11.0 (26) y 0.10.0 (25).

## Emociones de voz y vista Mixto · PAIMON 0.12.0 (27)

En **Ajustes → Modelos → Emociones de voz**, descarga **emotion2vec+ Base de 8 bits**. PAIMON verifica los cinco archivos (93.716.464 bytes), activa la opción y habilita **Sentimientos → Mixto**. Puedes apagar el modelo con el interruptor o borrar la descarga. El modelo se carga por solicitud y la inferencia usa Core ML en CPU, según las mediciones del M1 registradas en la compilación 25. El paquete corresponde a la conversión de happyface-studio, a partir de emotion2vec+ Base de Ziyang Ma y colaboradores, bajo la licencia del modelo FunASR. [Conversión y atribución](https://huggingface.co/happyface-studio/emotion2vec-plus-base-coreml) · [Licencia del modelo](https://github.com/modelscope/FunASR/blob/main/MODEL_LICENSE).

En una sesión con audio importado vinculado o archivado, selecciona una pista y pulsa **Analizar texto y voz**. PAIMON muestra la polaridad del texto y las categorías estimadas por el modelo vocal en gráficos con el mismo eje temporal. La selección se fija con un clic y permanece mientras se mueve el mouse a los controles. Se revisan hasta 120 ventanas de hasta 3 s, separadas en sesiones largas. Se omiten etiquetas para tramos silenciosos, categorías indeterminadas y resultados con puntuación inferior a 0,65 o con una diferencia menor a 0,15 entre las dos primeras clases. Las etiquetas son experimentales y su precisión con voces chilenas reales y ruido sigue pendiente.

**Ajustes → Modelos → Análisis vocal → Sonidos por detectar** permite seleccionar varias categorías del catálogo que ofrece Sound Analysis en macOS. La selección predeterminada comprende risas y aplausos y sus variantes. **Buscar sonidos seleccionados** en **Sentimientos → Voz** se limita a las categorías activadas. Las categorías sin nombre localizado se muestran con el nombre del catálogo de Apple. [Catálogo de clasificaciones](https://developer.apple.com/documentation/soundanalysis/snclassifysoundrequest/knownclassifications?language=objc).

Pasaron 120 pruebas. En la integración real, emotion2vec+ procesó la muestra de voz española en Core ML y devolvió una estimación neutral en al menos un tramo. Sound Analysis encontró habla al seleccionarla y devolvió cero eventos al buscar aplausos en esa misma muestra. Para repetir la prueba de Core ML, apunta `PAIMON_TEST_VOICE_MODEL` al directorio que contiene `Emotion2Vec8bit.mlmodelc` y ejecuta `./script/test.sh --filter emotion2vecProcessesTheSpanishAudioFixtureThroughCoreML`.

En la instancia aislada se verificó la descarga desde Ajustes y se observaron los dos gráficos sobre la muestra sintética. Al seleccionar un tiempo se mostraron la polaridad del texto, la estimación vocal y los controles para escuchar el intervalo o abrir el fragmento. Se instaló Release arm64 en Aplicaciones y se verificaron las firmas de la app y de los respaldos 0.12.0 (27) y 0.11.0 (26).

## Alineación de la vista Mixto · PAIMON 0.12.1 (28)

Los gráficos de texto y voz reservan la misma columna para sus etiquetas y comparten el área horizontal y el reloj de la sesión. Las emociones tienen una fila por categoría y el punto de cada ventana se dibuja en el centro del intervalo analizado. Al estrechar el panel disminuye la cantidad de horas impresas sin cambiar la escala.

Se renderizó el componente SwiftUI con datos sintéticos de 20 min 40 s y ocho filas, en paneles de 340, 460 y 820 puntos. Las etiquetas quedaron fuera de los datos y el cursor de 00:17:20 coincidió píxel por píxel en ambas gráficas en los tres anchos. Pasó la suite disponible de `./script/test.sh`. Xcode compiló Release arm64 y se verificó la firma de 0.12.1 (28) instalada en Aplicaciones. No se usó el audio de la instancia de revisión del usuario.

## Tres modelos, embeddings y revisión inteligente · PAIMON 0.13.0 (29)

Pasaron 132 pruebas con los modelos vocales nuevos y Apple Intelligence habilitados para las muestras sintéticas. El motor Core ML procesó audio real de la muestra de prueba con Large y SUPERB ER, devolvió vectores finitos de 1024 y 256 componentes y conservó sus tiempos. Apple Foundation Models revisó texto sintético sin modificarlo automáticamente. Las pruebas comprobaron aceptación de varias correcciones, original inmutable, cambios manuales posteriores, rechazo, protección de cifras y negaciones, exportación del original y eliminación de las sugerencias con la sesión.

Una prueba adicional descargó ambos paquetes públicos a almacenamiento temporal, verificó tamaños y SHA-256 y completó la instalación en 24,84 s. No instaló los modelos nuevos en las preferencias del usuario. La versión existente de Base se conserva. La inspección de MLModelDescription confirmó las salidas de las dos conversiones. [Modelos y mediciones](VOCAL-MODELS.md) · [Revisión y trazabilidad](TRANSCRIPT-REVIEW.md).

En una instancia aislada con la grabación sintética se observaron las tres opciones del selector, los botones de descarga separados y la selección de Large, con la activación bloqueada mientras no está instalado. También se revisó la presentación de Ajustes. No se afirma haber completado el recorrido visual del diálogo de revisión: el control de ventanas agotó su tiempo después de cerrar Ajustes. La lógica de revisión y aceptación sí se comprobó mediante las pruebas descritas.

Se compiló Release arm64 con Xcode 27.2 y se instaló 0.13.0 (29) en Aplicaciones, con firma estricta verificada. El proyecto conserva el enlace a la app y dos ZIP: el actual y 0.12.1 (28). No se tocaron las transcripciones de la instancia anterior de revisión.

Para repetir las pruebas específicas en un entorno preparado:

~~~bash
PAIMON_TEST_EXTENDED_VOICE_MODELS=/ruta/a/los/dos/modelos \
PAIMON_TEST_APPLE_REVIEW=1 ./script/test.sh

PAIMON_TEST_VOCAL_DOWNLOADS=1 ./script/test.sh \
  --filter managedVocalDownloadsVerifyAndInstallThePublishedPackages
~~~

## Discurso incremental y voz durante la captura · PAIMON 0.14.0 (30)

Validación del 14–15 de noviembre de 2026 en **Apple M1, 8 GB, macOS 27.3 y Xcode 27.2**. Release arm64 compiló e instaló con firma ad hoc estricta válida. No se afirma validación en macOS 26 ni una reunión de varias horas.

La batería contiene **146 pruebas registradas**. En la ejecución con las dos integraciones nuevas activadas se ejecutaron **137 sin fallos** y se omitieron **9 integraciones opcionales** de otros módulos. La ejecución final predeterminada ejecutó 135 sin fallos y omitió 11 integraciones opcionales. Las dos nuevas integraciones se comprobaron además por separado sobre el código final. Las omisiones no cuentan como pruebas aprobadas. [Registro resumido verificable](evidence/discourse-live-validation.json).

- Apple Foundation Models procesó dos bloques sintéticos: primero la propuesta y su razón; después la aprobación. Se verificaron la relación de aceptación, citas exactas, estado provisional/final y repetición sin duplicados.
- Sound Analysis procesó ventanas PCM reales de Tests/Fixtures/spanish-synthetic.aiff y detectó habla. El modelo Base instalado se ejecutó con Core ML CPU-only. No se descargaron recursos nuevos ni se usó audio privado.
- Las pruebas numéricas comprobaron tiempos por fuente, unión de solapes y turnos sin sumar pausas al habla. Se comprobaron citas inexistentes, estados ambiguos o condicionales, contexto modificado, cursor incremental, exportación de discurso en TXT/Markdown/PDF/JSON y eliminación con la sesión.
- La ruta vocal comprobó ventanas acotadas, separación de fuentes, discontinuidades, inferencia omitida con compuerta ocupada, suspensión, cierre y persistencia de métricas sin audio.

En una **instancia aislada de Release** se importó la muestra española, se obtuvo transcripción definitiva y resumen real y se observó la generación automática final de Discurso. Se comprobaron la pestaña, mapa de temas, filtro de argumentos, despliegue de cita y salto a transcripción, interruptores e intervalos de Ajustes, controles junto a Iniciar y selección Discurso y participación en Exportar. Se corrigió una referencia interna mostrada como subtema y la identidad visual de filas parciales para que no sobrevivan como parciales después de importar. La última importación mostró los controles de escuchar y corregir sobre el texto definitivo, sin reiniciar la app.

Una prueba de apertura de la muestra desde Escritorio quedó esperando en AVAudioFile → open. Se continuó con una copia idéntica en el directorio temporal de revisión, sin ampliar permisos de carpetas. El modo --review ahora crea datos y preferencias independientes por ejecución, usa una copia temporal de la muestra y deja intactas instancias de revisión anteriores.

Se capturó un perfil **Time Profiler de Instruments de 10 s** de la instancia aislada. Fue durante una espera de apertura, por lo que **no mide el coste de inferencia ni de captura**. En la revisión se observó el indicador de huella del cliente alrededor de 80 MB al terminar Discurso; esta cifra no incluye por separado los servicios de IA del sistema y no es un máximo de memoria ni una garantía para sesiones prolongadas.

No se volvió a ejecutar en esta ronda la captura real con ambas fuentes, una prueba acústica de diarización, la calidad emocional con personas reales ni las nueve integraciones opcionales indicadas en el registro. La ruta de captura se comprobó anteriormente; sus cambios de entrega al análisis vocal se cubren aquí por pruebas del muestreo y la cola, sin afirmar un ensayo completo de reunión.

~~~bash
./script/test.sh
PAIMON_TEST_DISCOURSE=1 PAIMON_TEST_LIVE_VOCAL=1 ./script/test.sh
./script/build_and_run.sh --review
./script/build_and_run.sh --install
~~~

El proyecto mantiene solo Versiones/PAIMON-actual.zip (0.14.0, 30) y Versiones/PAIMON-anterior.zip (0.13.0, 29), además del enlace a /Applications/PAIMON.app. Los archivos fuente, pruebas, documentación y registros de validación se conservan.

## Polaridad, exportación integral y memoria · PAIMON 0.15.0 (31)

**Resultado:** 157 métodos registrados; 145 ejecutados en la batería predeterminada y cinco integraciones nativas ejecutadas aparte: **150 métodos distintos sin fallos**. Siete integraciones opcionales no se ejecutaron. La prueba de polaridad contiene dos casos de idioma y 16 frases en total; no se cuenta cada frase como un método adicional.

Comprobaciones del 15 de noviembre de 2026 en **Apple M1 con 8 GB, macOS 27.3 y Xcode 27.2**. Release arm64 compila con destino mínimo macOS 26. La revisión visual nueva no se realizó en esta iteración; el usuario no está frente al Mac. No se afirma una prueba actual de botones en pantalla, grabación real, carga prolongada ni macOS 26. [Registro por prueba](evidence/polarity-export-validation.json) · [Método y cambios](POLARITY-EXPORT.md).

Se reprodujo el sesgo observado de NaturalLanguage con quince frases sintéticas. Los puntajes se conservaron sin transformarlos: las fechas y descripciones simples recibieron valores negativos. La nueva clasificación de Apple Foundation Models pasó **16 casos sintéticos, ocho en español y ocho en inglés**, con neutralidad para hechos/decisiones, signo positivo para satisfacción/elogios y negativo para críticas/negaciones explícitas. Las frases neutrales no recibieron etiquetas emocionales. Es una prueba de regresión acotada, no una estimación general de precisión.

Las integraciones nativas se ejecutaron **por separado** para evitar competir por memoria: polaridad es/en, preocupación sin confundir desacuerdo con enojo, Asistente con respuesta y abstención, Discurso incremental y análisis vocal PCM mediante Sound Analysis y Core ML cuando el paquete Base está instalado. Los tiempos y resultados concretos están en el registro. No hubo descargas nuevas ni uso de grabaciones privadas.

La batería predeterminada comprobó las rutas de datos con dobles controlados donde corresponde. Se exportaron **137 consultas guardadas** y sus respuestas, sentimientos y datos vocales en los cuatro formatos. Se comprobaron números, procedencia, referencias, persistencia al reabrir SQLite, ausencia de vectores completos de embeddings, abstenciones, compatibilidad de análisis antiguos, nulidad distinta de neutralidad, eliminación con la sesión e invalidación por correcciones o renombrado de voces. Las exportaciones puras de análisis no añaden avisos de resumen no seleccionado.

En una transcripción sintética de 200 fragmentos cortos, el planificador seleccionó 48 muestras y emitió 16 solicitudes por lotes, sin generar una solicitud independiente por cada campo. Tras tres fallos consecutivos se detuvo el intento, conservando datos faltantes como tales. No se envió texto a modelos reales en esas dos pruebas del planificador.

Se compararon 100 puntuaciones NaturalLanguage obtenidas con un objeto independiente por fragmento y con uno reutilizado por tarea: **los valores fueron idénticos**. El registro conserva los tiempos de una única pasada serial, con el método independiente primero. El orden y el calentamiento influyen; no demuestra por sí solo una mejora sostenida ni una reducción equivalente de memoria, energía o inferencia de Foundation Models.

La prueba de memoria inyectó secuencias normal → advertencia → crítica y verificó escalada, cancelación de recuperación y espera antes de retomar. **No se provocó presión real en el Mac del usuario ni se elevó un umbral del sistema.** La espera configurable conserva 15 s por defecto, admite 5/30 s y limita el backoff a 120 s. La captura mantiene prioridad.

Para repetir las pruebas nativas, con Apple Intelligence y recursos preparados:

~~~bash
./script/test.sh
PAIMON_TEST_POLARITY=1 ./script/test.sh --filter nativeLocalPolaritySeparatesFactsFromExplicitEvaluations
PAIMON_TEST_SENTIMENT_FOUNDATION=1 ./script/test.sh --filter nativeTaggingDistinguishesConcernAndDisagreement
PAIMON_TEST_ASSISTANT_FOUNDATION=1 ./script/test.sh --filter assistantAnswersAndAbstainsWithTheLocalAppleModel
PAIMON_TEST_DISCOURSE=1 ./script/test.sh --filter discourseNativeModelProcessesProposalsAndKeepsItsCheckpoint
PAIMON_TEST_LIVE_VOCAL=1 ./script/test.sh --filter liveVocalNativeSoundStreamAndSelectedCoreMLModelProcessActualBuffers
./script/build_and_run.sh --release-build-only
~~~

Las integraciones opcionales no activadas no cuentan como aprobadas. El esquema de tablas nuevo es aditivo. El historial del Asistente anterior a esta versión solo estaba en memoria y no se puede migrar automáticamente desde una app ya cerrada.

Instalación completada: **/Applications/PAIMON.app, 0.15.0 (31)**, firma ad hoc verificada y proceso iniciado. Se mantienen únicamente `Versiones/PAIMON-actual.zip` (0.15.0, 31) y `Versiones/PAIMON-anterior.zip` (0.14.0, 30); `PAIMON.app` junto al proyecto es un enlace a Aplicaciones. El usuario autorizó reiniciar después del aviso sobre consultas antiguas del Asistente. No se inspeccionó la ventana con sus datos.

## Recuperación del resumen · PAIMON 0.15.1 (32)

Validación del 16 de noviembre de 2026, Apple M1 de 8 GB, macOS 27.3, Xcode 27.2. **162 métodos registrados; 149 ejecutados en la batería predeterminada y uno nativo activado aparte: 150 métodos distintos sin fallos.** Doce integraciones opcionales no se ejecutaron en esta ronda. [Registro](evidence/summary-recovery-validation.json).

Se comprobó que los rechazos por extensión identifican el motivo y la cantidad de caracteres sin exponer el texto. La síntesis conserva los límites de 35–650 caracteres y sus evidencias originales. La prueba nativa con 16 fragmentos sintéticos pasó en 13,361 s, con síntesis y puntos verificables. La comprobación jerárquica con 12 párrafos y tres temas finalizó en 13,291 s y conservó citas originales. Estos tiempos describen casos concretos, no una mejora general de rendimiento.

El fallo de un bloque posterior conserva el resumen parcial visible, el cursor confirmado, los fragmentos pendientes y la solicitud final duradera. Los errores de decodificación y contexto del esquema dinámico se reconocen también cuando el sistema reciente devuelve el tipo antiguo. Las comprobaciones de acuerdos y citas no se relajaron.

Con autorización explícita se reprodujo el rechazo por extensión en el primer lote de una sesión local. El mismo lote produjo después una síntesis válida. La herramienta no escribió un resumen en esa sesión; el texto, el audio, los nombres y su identificador no se publican. Esta comprobación no implica que se haya validado la sesión privada completa.

No se forzó presión de memoria ni se elevó un umbral del sistema. La huella medida por la herramienta de prueba excluye los servicios de modelos de Apple. La revisión visual, las pruebas de horas y macOS 26 siguen pendientes.

~~~bash
./script/test.sh
PAIMON_TEST_SUMMARY=1 ./script/test.sh --filter nativeSummaryOfManySourcesProducesABoundedOverviewAndVerifiablePoints
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift run --disable-sandbox --scratch-path "${TMPDIR}/LocalAudioIntelligence-tests" -j 2 LAICheck --validate-summary /tmp/paimon-summary-validation.json
./script/build_and_run.sh --release-build-only
~~~

Instalada y abierta en `/Applications/PAIMON.app`, versión **0.15.1 (32)**, con firma verificada. Se mantienen únicamente los ZIP actual **0.15.1 (32)** y anterior **0.15.0 (31)**. El enlace de la carpeta del proyecto apunta a Aplicaciones.

## Discurso por lotes pequeños · PAIMON 0.15.2 (33)

16 de noviembre de 2026, Apple M1 de 8 GB, macOS 27.3, Xcode 27.2. **168 métodos registrados; 154 ejecutados por defecto y dos integraciones nativas activadas aparte: 156 métodos distintos sin fallos.** Doce integraciones opcionales no se ejecutaron en esta ronda. [Registro](evidence/discourse-recovery-validation.json).

El corpus sintético denso de ocho fragmentos reprodujo el fallo original en 29,534 s: el contenido generado no incluía la propiedad obligatoria `target`. Después de la corrección, el mismo caso completó el checkpoint con citas verificables en 26,645 s. La prueba nativa de propuesta, aceptación explícita y reanudación sin duplicados pasó en 10,829 s. Estos tiempos corresponden a casos concretos y no prueban una mejora general de CPU o memoria.

Las pruebas controladas usan el error real de conversión de `GeneratedContent` con el campo ausente, verifican la reducción de cuatro fuentes a dos, la conservación de las restantes y el cursor que no avanza tras doble fallo. Se comprobó la reanudación, la ausencia de duplicados, el contexto acotado, los fragmentos largos divididos y que la cancelación/errores ajenos al formato no desencadenan reintentos de lectura.

No se abrió ni procesó la transcripción privada para estas pruebas. No se ejecutó una revisión visual, captura prolongada, presión real de RAM ni macOS 26. La política de memoria y la compuerta de inferencia se conservan. La compactación adicional con otra generación no se incluye sin medir su utilidad.

~~~bash
./script/test.sh
PAIMON_TEST_DISCOURSE=1 ./script/test.sh --filter discourseNativeDenseSourcesKeepGroundedResultsAndCompleteCheckpoint
PAIMON_TEST_DISCOURSE=1 ./script/test.sh --filter discourseNativeModelProcessesProposalsAndKeepsItsCheckpoint
./script/build_and_run.sh --release-build-only
~~~

Instalada y abierta en `/Applications/PAIMON.app`, **0.15.2 (33)**, firma verificada. Se conservan los ZIP actual **0.15.2 (33)** y anterior **0.15.1 (32)**; el acceso del proyecto apunta a Aplicaciones. El análisis privado conserva su checkpoint: la corrección se verificó con datos sintéticos y el usuario puede continuar con **Analizar discurso**.

## Compactaciones reutilizables y avance de Discurso · PAIMON 0.16.0 (34)

Validación del 1 de diciembre de 2026 en Apple M1 de 8 GB, macOS 27.3, Xcode 27.2 y Swift 6.4, con destino mínimo macOS 26.0. La batería predeterminada registró 178 pruebas: **163 ejecutadas sin fallos y 15 opcionales omitidas**. La nueva integración nativa se ejecutó aparte: **164 pruebas distintas ejecutadas** en total, con 14 opcionales sin ejecutar en esta versión.

La comparación con Foundation Models real usó 12 fuentes sintéticas. Primer pase: 3 solicitudes en 20,581 s. Reapertura de SQLite y recreación del motor: las mismas tres compactaciones, idénticos resultados, **0 solicitudes** en 0,0021 s. Es una comprobación de reutilización con entradas idénticas, no un benchmark general de RAM, energía ni rendimiento de primer uso. La huella propia de 13,94 MiB excluye los servicios Apple. No se abrieron transcripciones privadas.

Las pruebas adicionales cubren fallo después de una reducción válida, reapertura, cancelación, fallo de escritura, evidencia alterada, aislamiento entre sesiones, límite de 16 entradas y 96 KiB por entrada, correcciones, reconstrucción y borrado. Discurso comprueba el porcentaje y conteo desde checkpoints, su invalidación y eliminación. [Registro estructurado](evidence/compaction-progress-validation.json) · [Estudio y comparación](CRAFT-IMPROVEMENTS.md).

Para repetir:

```bash
./script/test.sh
PAIMON_TEST_SUMMARY_CACHE=1 PAIMON_COMPACTION_REPORT=/tmp/paimon-cache-report.json ./script/test.sh --filter nativeHierarchicalCompactionReusesValidatedReductionsAcrossEngineInstances
```

La segunda orden requiere Apple Intelligence disponible y ejecuta inferencia local. La política de presión de memoria no cambia. La compilación Release de revisión pasó. Se abrió una instancia nueva con audio sintético y almacenamiento aislado; el controlador visual falló al conectarse en dos intentos, por lo que la revisión visual sigue pendiente. No se inspeccionó la ventana privada. La última repetición focalizada pasó: 9 ejecutadas, 1 opcional omitida. La importación real de la muestra sintética en la instancia aislada terminó: un fragmento, cinco elementos en el snapshot final, tres hallazgos en el registro y todas las citas contrastadas con el original. Se guardó una compactación y no quedaron resúmenes finales pendientes. Se cerró esa instancia.

Instalada y abierta `/Applications/PAIMON.app`, **0.16.0 (34)**, con firma ad hoc estricta válida. El ZIP coincide con el ejecutable instalado y el enlace del proyecto apunta a Aplicaciones. Se conservan actual **0.16.0 (34)** y anterior **0.15.2 (33)**. La revisión visual sigue pendiente; no se afirma validación en macOS 26.


## Calidad y recuperación · PAIMON 0.16.1 (35)

El 13 de diciembre de 2026, en Apple M1 de 8 GB y macOS 27.3 con Xcode 27.2: 203 pruebas registradas, 188 ejecutadas sin fallos y 15 opcionales omitidas. Una integración Apple adicional pasó: 189 pruebas distintas ejecutadas y 14 opcionales no ejecutadas en este pase.

Foundation Models real conservó generación y citas con el nuevo esquema: 12 fuentes sintéticas, tres solicitudes iniciales y cero al repetir, resultados idénticos. No se infiere ahorro global de RAM o energía de este caso.

Las regresiones reproducen pérdida de intervalos al cambiar frecuencia, cancelación incorrecta del worker, recorrido completo del contexto, recuperación limitada a 50 trabajos y pérdida de audio ante SQLite bloqueado. Se comprueban rollback, inicialización, enlaces, identificadores dañados, lectores/writers y la carrera exacta entre snapshot y checkpoint. La mutación intencional del lector fue detectada, se restauró el archivo y pasó la batería. Una segunda revisión aprobó el alcance.

No se leyeron transcripciones privadas. Release 0.16.1 (35) compilada e instalada, firma estricta y ZIP verificados. La instancia sintética completó transcripción y síntesis con cinco elementos y citas originales. Los conteos del historial existente se conservaron sin leer su texto. Respaldos actual 0.16.1 y anterior 0.16.0; publicación GitHub verificada como última release, con hashes coincidentes. [Informe completo](CODE-QUALITY.md).


## Ayuda bilingüe · 0.17.0 (36) · 19-12-2026

207 pruebas registradas, 192 ejecutadas sin fallos y 15 opcionales omitidas. Cuatro nuevas validan equivalencia, búsqueda, destinos y etiquetas de ayuda. Recorrido aislado real con Apple Speech y Foundation Models, controles nativos es/en y exportación Markdown desde la interfaz. macOS 27.4, M1/8 GB, Xcode/SDK 27.3. Sin transcripciones privadas, descargas de modelos ni API externa. [Detalles, comandos y pendientes](HELP.md) · [Registro](evidence/paimon-help-0.17.0.json).
