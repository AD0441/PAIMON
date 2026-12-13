# Revisión de calidad · PAIMON 0.16.1 (35)

Revisión cerrada el 13 de diciembre de 2026 sobre la base inicialmente limpia b8506f0ef8e9b1cf9c623d3328e94c43dcdf317c. Se aplicó code-review-and-quality y una segunda revisión independiente. No quedan cambios requeridos en el alcance revisado. Release compilada e instalada; firma estricta y paquete verificados.

## Correcciones y organización

| Problema confirmado | Mejora y evidencia |
| --- | --- |
| Tiempos del formato de entrada tras convertir audio | Se registran frames/frecuencia realmente escritos y se reutiliza el descriptor de tiempos. La regresión falló antes a 8 y 48 kHz y pasa después. |
| Pipe bloqueante, lectura de un byte y cierre sin plazo | E/S no bloqueante por bloques de hasta 16 KiB, framing persistente, límite de 2 MB, cancelación, timeout monotónico y cierre compartido acotado. Pruebas de lectura/escritura, UTF-8, varias líneas, tamaño, reinicio y child que ignora TERM. |
| Contexto final recorría todo el registro | Consultas indexadas de los primeros/últimos tres hallazgos por categoría; se ordenan seis candidatos como máximo. Cobertura de empates, solapes, aislamiento y fila intermedia inválida no seleccionada. |
| Nueve protocolos SQL duplicados | Primitivas síncronas canónicas en SQLite, sin suspensión dentro de transacciones. Un fallo tras DELETE e INSERT restaura registro y cursor. |
| Recuperación solo de los primeros 50 trabajos | Cursor estable (created, session), watermark y páginas acotadas. El caso de 55 trabajos falló antes y pasa; se validan identidad y coordenadas corruptas y se respetan presión/cooldown. |
| Audio borrado antes de un DELETE fallido | Intent duradero, renombrado reversible por UUID y recuperación según estado confirmado. Pruebas de lock, rechazo del commit, interrupciones, links y coherencia de selección/historial. |
| Limpieza de arranque podía esperar por cada intent | Barrido por secuencia, timeout cero temporal restaurado al terminar y un mantenimiento global. Snapshot exacto de secuencias antes del checkpoint; prueba de carrera con otra conexión. |
| Posible doble cierre al fallar init | La conexión se entrega al actor al terminar la inicialización. Prueba de esquema inválido y reparación; esquema SQL separado del ciclo de vida. |

SessionStore queda bajo 1.000 líneas. El journal, el esquema y las primitivas SQL tienen responsabilidades propias; no se agregan dependencias ni modelos.

## Privacidad y errores

El journal guarda UUID, secuencia y fase. Deriva rutas solo de UUID canónicas y utiliza lstat para detectar enlaces sin seguir destinos externos. Una colisión conserva ambas copias y el marcador, permitiendo abrir otros historiales. Los marcadores dañados, incluido NUL, no construyen rutas ni detienen la paginación.

Al abrir, una sesión viva recupera el audio retirado; una eliminada completa la purga. Los fallos poscommit se representan como limpieza pendiente y la interfaz retira la sesión y avisa en español/inglés. El snapshot TEMP guarda solo las secuencias elegibles: una purga posterior al checkpoint conserva su marcador. Una transacción cuyo rollback falle impide entregar esa conexión como operativa.

FTS5 secure-delete ya estaba activado desde 978b818. La prueba de purga ahora busca términos normalizados en minúsculas; no se agrega rebuild al arranque. No se abrieron transcripciones privadas ni se enviaron audio/texto a servicios externos.

## Verificación

Apple M1, 8 GB, macOS 27.3, Xcode 27.2; destino mínimo macOS 26.0.

- Base: 178 pruebas registradas, 163 ejecutadas sin fallos y 15 opcionales omitidas.
- Final: 203 registradas, 188 ejecutadas sin fallos y 15 opcionales omitidas.
- Integración Apple adicional aprobada: 189 pruebas distintas ejecutadas; 14 opcionales no ejecutadas en este pase.
- Foundation Models real: 12 fuentes sintéticas, tres solicitudes iniciales y cero al repetir compactaciones, con resultados idénticos. Tiempos: 27,682 s y 0,00267 s; huella del cliente 13,89 MiB, excluyendo servicios Apple. Es un caso de reutilización, no un benchmark general de latencia, RAM o energía.
- Mutación puntual: invertir la condición de tamaño hizo fallar localWorkerPreservesBufferedLinesAndSplitUTF8. Se restauró el archivo byte por byte (SHA-256 46b4bd7160c4978976380d14ae55e009bf773b33bb70972aaf1d2de4d4689d58) y pasó la batería. No es un índice de mutación global.
- El primer ensayo extenso encontró contención entre pipes con 2 s y SQLite bloqueado 3 s. Los fixtures de procesos se serializan y sus escenarios de éxito disponen de 10 s; los ensayos de timeout 50 ms y cancelación 400 ms mantienen sus límites. Los plazos productivos no cambian.
- Segunda revisión sin cambios requeridos pendientes y git diff --check limpio.

Para repetir: ./script/test.sh. La prueba nativa opcional requiere PAIMON_TEST_SUMMARY_CACHE=1 y el filtro nativeHierarchicalCompactionReusesValidatedReductionsAcrossEngineInstances; PAIMON_COMPACTION_REPORT permite guardar el resultado en una ruta temporal.

## Límites

Faltan macOS 26, sesiones reales prolongadas y mediciones de CPU/memoria global/energía. Los ensayos de pipes usan procesos sintéticos; no miden pesos Parakeet/MLX. Los estados de interrupción se siembran en fixtures, sin provocar cortes eléctricos. No hubo revisión manual de interfaz ni se certifica borrado físico de SSD, snapshots o exportaciones externas. La aprobación cubre los flujos citados y no certifica toda la aplicación como libre de defectos.


## Entrega verificada

Release 0.16.1 (35), firma ad hoc estricta correcta. Instalada y abierta en Aplicaciones; el enlace del proyecto apunta a esa copia. El ejecutable del ZIP coincide con el instalado y se preservaron los conteos de sesiones/fragmentos existentes tras migrar al esquema 7, sin leer su texto. Respaldos: actual 0.16.1 (35), anterior 0.16.0 (34).

La instancia nueva de prueba importó la muestra local sintética con reconocimiento real: un fragmento definitivo y cinco elementos en el snapshot final, incluido resumen general. Todas las citas coinciden con el original y no quedan resúmenes finales pendientes en esa instancia. Se cerró el proceso de revisión. No es una comprobación visual ni una captura en vivo.

SHA-256 del ZIP actual: 9302dd8514361310e07649a5aa4e47dff21f955eac9c14ef8adc261dbd5934a2. Publicada [PAIMON 0.16.1](https://github.com/AD0441/PAIMON/releases/tag/v0.16.1), marcada como última release. Los hashes calculados por GitHub coinciden con el ZIP instalado y su archivo de verificación; el README publicado en main coincide byte por byte con el local. No se afirma una descarga pública independiente. Se retiraron los temporales propios de la revisión y de subida, conservando fuentes, pruebas y registros.
