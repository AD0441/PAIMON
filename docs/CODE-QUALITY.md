# Revisión de calidad · 13 de diciembre de 2026

Base revisada: `b8506f0ef8e9b1cf9c623d3328e94c43dcdf317c`, checkout inicialmente limpio. Skill `code-review-and-quality`; revisión por cinco ejes y una segunda perspectiva independiente. No se leen transcripciones privadas ni se descargan modelos.

Batería inicial: 178 pruebas registradas, 163 ejecutadas sin fallos y 15 opcionales omitidas.

## Hallazgos existentes y alcance

- Required · AudioArchive registra frames/frecuencia de entrada después de convertir al formato del CAF. Al cambiar el formato entre capturas se pierde ese intervalo en reproducción/análisis. Registrar el formato realmente escrito y reutilizar el handle de tiempos, evitando abrir/buscar/cerrar cada fragmento.
- Required · LocalWorker bloquea lectura/escritura y lee un byte por llamada; la cancelación espera al watchdog y el cierre puede esperar sin límite. Usar E/S no bloqueante por bloques, límite de línea, reloj monotónico y cierre acotado.
- Required · finalContext decodifica todo el registro aunque conserva hasta seis hallazgos por categoría. Consultar extremos con índices y límites SQL.
- Consider · Nueve copias del protocolo transaccional en SessionStore. Sustituir por un helper síncrono único que conserve atomicidad y rollback sin awaits dentro.
- Pendiente de resolución · Recuperación de resúmenes recorre solo los primeros 50 trabajos, y un fallo antiguo puede dejar sin turno a posteriores.
- Pendiente de resolución · Borrado de audio y SQLite no es atómico; una falla de SQLite puede ocurrir después de borrar audio. Una solución completa requiere recuperación de una retirada reversible, no solo invertir dos instrucciones.

Se separan correcciones y refactorización. No se considera terminada una auditoría total ni una certificación de seguridad. Las comprobaciones y decisiones se actualizarán en este mismo archivo.

## Avance verificado

Correcciones de audio, E/S local, consulta acotada y unificación de nueve transacciones revisadas por una segunda perspectiva independiente. La regresión de audio falló antes en 8/48 kHz; la de cancelación falló antes en lectura y escritura; la de contexto falló al decodificar una fila intermedia no seleccionada. Tras corregir, batería predeterminada: 187 registradas, 172 ejecutadas sin fallos, 15 omitidas. Integración Apple adicional: una aprobada, tres solicitudes iniciales y cero al repetir resultados idénticos (12 fuentes sintéticas; 11,154 s / 0,00174 s; huella del cliente 13,89 MiB, no servicios Apple ni medición global).

Mutación: se invirtió temporalmente la condición del límite de la respuesta. `localWorkerPreservesBufferedLinesAndSplitUTF8` falló; se restauró exactamente el archivo (SHA-256 `46b4bd7160c4978976380d14ae55e009bf773b33bb70972aaf1d2de4d4689d58`) y la batería pasó. Es una comprobación puntual, no un índice de mutación de todo el proyecto.

El usuario pidió cerrar la revisión antes de actualizar app/GitHub. Se amplía el pase para resolver también paginación de recuperación y borrado recuperable. No se publica todavía la compilación.


Cola de recuperación: reproducido el límite de 50 intentos con 55 trabajos sintéticos; corregido mediante cursor estable `(created,session)` y watermark. Cada trabajo recibe un intento por pase, incluso si falla; las nuevas llegadas quedan para otro pase y se respetan presión/cooldown. Pruebas focalizadas de orden, empates, eliminaciones y memoria aprobadas. Segunda revisión verificó uso del índice y sugirió reforzar la aserción de trabajo final pendiente, aplicada.

Borrado: reproducido fallo con SQLite bloqueado: se perdía audio pero permanecía sesión. Se está implementando journal duradero por UUID y retirada reversible `.deleting-UUID` en el mismo volumen. Recuperación al abrir: sesión viva restaura audio; sesión eliminada retira cuarentena y limpia SQLite. Errores de limpieza poscommit se devuelven como resultado tipado para actualizar UI y advertir sin fingir que el registro permanece. Las entradas con errores no bloquean otros historiales. SQL síncrono compartido en helper interno para evitar duplicar transacciones. Este apartado aún está en desarrollo; no se ha instalado ni publicado.
