# Ayuda integrada · PAIMON 0.17.0

La ayuda se abre en **Ayuda → Ayuda de PAIMON**, con **⌘?** o desde la barra lateral. Los botones **?** en Exportar y Ajustes abren las guías relevantes. En inglés, el comando se llama **PAIMON Help**. El nombre del menú de macOS y los paneles del sistema pueden seguir el idioma del sistema.

El idioma sigue **Ajustes → Apariencia → Idioma de la interfaz**; no el idioma del reconocimiento. La ventana cambia de contenido al seleccionar Español o English, sin traducir las sesiones. Puede abrirse durante el procesamiento: no consulta SQLite, no carga modelos, no abre URLs y no incorpora dependencias.

## Contenido

23 entradas equivalentes por idioma: primeros pasos, captura, importación y mejora de volumen, resumen y evidencia, búsqueda/corrección, diarización, sentimientos y audio, análisis en vivo, Discurso, Asistente, exportación, historial/eliminación, modelos, preferencias, Google AI opcional, permisos, cinco recorridos de recuperación, datos y glosario de 39 términos. La búsqueda incluye títulos, pasos, definiciones y mensajes; admite mayúsculas y búsquedas sin tildes. Las referencias relacionadas son enlaces internos.

[Español](help/es.md) · [English](help/en.md)

## Mantenimiento

- Fuente canónica: `Sources/LAICore/Help/Resources/Help-es.json` y `Help-en.json`, copiadas al bundle del paquete LAICore para Xcode y SwiftPM.
- `HelpBook.swift`: carga y búsqueda de documentos de solo lectura, sin dependencias de la interfaz ni de sesiones.
- `HelpNavigation.swift`: selección compartida de la ventana auxiliar. `HelpView.swift`: presentación SwiftUI, comandos y botón contextual reutilizable.
- El catálogo `Resources/Localizable.xcstrings` traduce controles de ayuda. Los recursos completos se seleccionan con AppLanguage, usando la misma preferencia de la aplicación.
- Edita ambas versiones a la vez. Cada artículo tiene ID estable, categoría, introducción, secciones, referencias y claves de controles documentados. Los controles deben conservar las etiquetas visibles, incluidas las que no se traducen.
- Ejecuta `python3 script/export_help.py` para sincronizar las versiones Markdown de GitHub; `--check` comprueba que no divergen. No edites sus copias Markdown por separado.
- Ejecuta `./script/test.sh --filter Help` para validar equivalencia, destinos, búsqueda y etiquetas contra el catálogo, y `./script/test.sh` para regresiones.

## Verificación de esta entrega

Apple M1 con 8 GB, macOS 27.4, Xcode 27.3 / SDK 27.3; destino mínimo macOS 26.0. Datos exclusivamente sintéticos, con identidad, preferencias y almacenamiento separados de la app instalada. Google AI desactivado.

- Batería completa: 207 pruebas registradas; 192 ejecutadas sin fallos y 15 integraciones opcionales omitidas. Incluye cuatro pruebas nuevas de ayuda. Tras la última aclaración del texto, se repitieron sus cuatro pruebas y la comprobación de sincronización.
- Ayuda abierta desde el menú Ayuda y desde la barra lateral. Cambio real Español → English en Apariencia: contenido, buscador, título y comando cambian. Se corrigió el título que inicialmente conservaba el español.
- Se abrieron las guías contextuales de Ajustes y Exportar. La segunda limpia una búsqueda previa y presenta la entrada correcta. Se corrigió el idioma de la hoja de exportación, que no heredaba la preferencia.
- Búsqueda con teclado: una consulta inexistente mostró “No results. Try another word.”. La búsqueda de palabras, tildes y mensajes y todos los destinos internos se comprobaron con pruebas automatizadas.
- Recorrido de exportación completo desde la interfaz: muestra AIFF sintética del laboratorio → Apple Speech real → resumen nativo con citas → Export / MARKDOWN / Full transcript → Export… → Guardar en una carpeta temporal elegida. Se abrió y comprobó el contenido Markdown: transcripción, síntesis, decisiones, tarea, pregunta, negritas y anexo de evidencias. El modelo omitió el responsable en la tabla; la guía explica que puede omitir información y exige revisar las citas.
- Glosario revisado contra los resultados y unidades del código: tiempos relativos, evidencia, neutralidad frente a ausencia de dato, escalas ordinales, dBFS/Hz, similitud coseno y participación por fuente. Equivalencia de 39 entradas comprobada en ambos idiomas.
- Captura publicada de la ventana inglesa con contenido de ayuda fijo. No contiene transcripciones privadas. [Registro estructurado](evidence/paimon-help-0.17.0.json).

La herramienta visual habitual no arrancó por un problema de sandbox del entorno. La revisión se realizó con la accesibilidad nativa de macOS, acciones sobre el PID exclusivo de la revisión y capturas de su ventana de ayuda. Al final, ese proceso dejó de exponer ventanas; no se completó un recorrido manual de cada enlace ni de cada artículo. Los destinos completos sí están validados automáticamente.

Pendiente: macOS 26, todas las combinaciones de apariencia/tamaño/teclado/VoiceOver y repetir las guías de permisos y descargas opcionales desde un Mac sin recursos preparados. No se volvieron a descargar modelos ni se alteraron permisos para esta entrega. No se midió memoria total, CPU o energía. No se usó información privada ni servicios remotos de IA.


## Paquete instalado

PAIMON 0.17.0 (36) instalada y abierta en `/Applications/PAIMON.app`, con firma ad hoc estricta verificada. El ZIP actual contiene el mismo ejecutable y los dos recursos de ayuda exactos del código fuente. Los conteos existentes de sesiones y fragmentos se conservaron tras la actualización, sin leer su texto. `Versiones/` conserva únicamente actual 0.17.0 (36) y anterior 0.16.1 (35); el enlace `PAIMON.app` del proyecto apunta a Aplicaciones.

SHA-256 del ZIP actual: `c8557d8afd36ccc35099f2ad18b1e49797cd9717d5c675a272148c8bb72ab3bd`.


## Publicación

[PAIMON 0.17.0](https://github.com/AD0441/PAIMON/releases/tag/v0.17.0) publicada como última versión. Los hashes SHA-256 calculados por GitHub coinciden con el ZIP verificado y su archivo de comprobación. README, ambas guías y la captura publicados en main coinciden con los archivos locales. No se afirma una descarga pública independiente. Se cerraron las dos revisiones sintéticas creadas para esta tarea y se retiraron sus directorios, preferencias y la copia temporal de subida; se conservaron código, pruebas, documentación, evidencia y dos respaldos del proyecto.
