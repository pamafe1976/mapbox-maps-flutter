# Fork local para CatedralApp

Solicitud: crear un fork local en Proyectos y aplicar la PR de proveedor de ubicación externo, para poder alimentar el puck nativo con posición y orientación de la aplicación.

## Procedencia

- Upstream: https://github.com/mapbox/mapbox-maps-flutter (remote `upstream`).
- Fork publicado: https://github.com/pamafe1976/mapbox-maps-flutter (remote `origin`), rama `codex/native-arrow-bridge`.
- Base de la prueba local: `v3.37.1`, con Maps nativo 11.37.1. El fork publicado sigue basado en `v3.36.1`.
- Rama de prueba local: `codex/mapbox-3.37.0`; la rama publicada `codex/native-arrow-bridge` conserva el estado anterior.
- PR: https://github.com/mapbox/mapbox-maps-flutter/pull/1145.
- Commit de la PR aplicado: `09d07d79781c3b5a744fa5ef0038e0f13ca69a34`, mediante cherry-pick con atribución, commit local `86c77a5`.
- Único conflicto: changelog de la fachada; se conservó el historial de 3.35.0 y se agregó solo la entrada correspondiente a esta PR.

El backport inicial conservó el comportamiento de la PR. La actualización del 30/11/2026 incorpora v3.36.0 y conserva los parches locales; no incorpora main posterior. El lock del workspace registra las dependencias resueltas.

## Consumir desde la demo hermana

`../test_mapbox/pubspec.yaml` tiene overrides por ruta para los cuatro paquetes: fachada, mobile, platform_interface y web. Deben apuntar al mismo checkout para que la API Dart y el canal nativo coincidan. Mantener ambos repositorios como carpetas hermanas en Proyectos.

Después de modificar Swift/Kotlin se requiere detener la app y recompilar; hot reload no recompila el plugin nativo.

La API nueva es `map.location.setExternalLocation(latitude: ..., longitude: ..., heading: ...)`; el heading se expresa en grados. Para orientar el puck configurar `puckBearingEnabled: true` y `puckBearing: PuckBearing.HEADING`. La aplicación sigue siendo responsable de suministrar los datos de sus streams de posición y orientación; no se conecta CatedralApp automáticamente.

Instalar el proveedor con una muestra mientras el componente está deshabilitado, habilitar el puck y continuar enviando muestras (también cuando cambia solo la orientación). Así se evita habilitar inicialmente el proveedor GPS predeterminado. La prueba de integración envía otra muestra después de habilitar: no acredita que Android conserve una muestra enviada antes de que existan consumidores.

`clearExternalLocation()` **restaura el proveedor GPS de Mapbox**; no lo apaga. Para dejar de mostrar el puck sin activar ese proveedor, primero usar `updateSettings(LocationComponentSettings(enabled: false))` y después limpiar el override. Web no admite `setExternalLocation`.

El backport inicial preparó el SDK sin sustituir el puntero. Desde el 2026-11-17, `test_mapbox` usa un puck 3D con la misma flecha extruida, verde/amarillo y parpadeo, alimentado por la simulación. Modelo y validación actual en `../test_mapbox/VALIDATION.md`.

## Validación local (2026-11-16)

Flutter 3.47.9 / Dart 3.13.7:

- Suites Dart completas: fachada 249, mobile 9, platform_interface 29; web tiene un único test placeholder (no acredita funcionamiento web).
- Análisis de `lib` y `test` de los cuatro paquetes: sin errores ni warnings, dos observaciones `unnecessary_import` en tests que ya contienen esos imports en la base. El análisis de todo el workspace incluye 247 observaciones en los ejemplos; no se corrigieron como parte de este backport.
- Demo con dependencias locales: análisis limpio, 40 tests aprobados, APK debug Android y build debug de simulador iOS correctos. Advertencia KGP de compatibilidad futura del plugin Android, sin impedir el build.

Prueba nativa inicial aprobada en iPhone 16e / iOS 26.3: el layer `location-indicator` recibió las coordenadas externas y cambió de 90° a 210° sin desplazamiento, usando un puck 2D. También se comprobó deshabilitar y limpiar el override antes de desmontar el mapa. Resultados y prueba posterior del puck 3D en `../test_mapbox/VALIDATION.md`. Android se validó por compilación, sin ejecución del puck. No se midió rendimiento GPU.

## Reproducir la base y el parche

```sh
git clone --filter=blob:none --branch v3.35.0 --single-branch https://github.com/mapbox/mapbox-maps-flutter.git mapbox-maps-flutter
cd mapbox-maps-flutter
git remote rename origin upstream
git config remote.upstream.fetch '+refs/heads/*:refs/remotes/upstream/*'
git switch -c codex/external-location-provider
git fetch upstream refs/pull/1145/head:refs/remotes/upstream/pr-1145
# Aplicar el SHA exacto validado, aunque el autor actualice la PR:
git cherry-pick -x 09d07d79781c3b5a744fa5ef0038e0f13ca69a34
# Resolver CHANGELOG.md conservando la base + entrada de ubicación externa.
```

Para actualizaciones futuras, crear un punto de retorno y revisar las diferencias de la PR antes de incorporar otro SHA. El fork contiene código aún no integrado oficialmente; la aplicación está fijada a este checkout local.

## Inventario completo de diferencias con upstream (22 de noviembre de 2026)

El remoto oficial se llama `upstream` en este checkout; no hay remoto `origin`.
Actualizar el origen significa aquí actualizar `upstream`. El inventario se originó sobre v3.35.0. Todos estos parches siguen presentes
sobre v3.36.0 tras la actualización del 30/11/2026; el parche offline no está
resuelto por upstream y se conserva.

| Parche | Motivo y alcance | Qué conservar al actualizar |
| --- | --- | --- |
| `86c77a5`, backport de PR #1145 | `setExternalLocation` / `clearExternalLocation`: posición y rumbo del puck desde los streams de CatedralApp, evitando un segundo proveedor GPS. API Dart, interfaces y controladores Android/iOS; web devuelve UnsupportedError. | No reaplicar si upstream incorpora una API equivalente. Comparar semántica de heading, activación y restauración del proveedor; conservar el emparejamiento de los cuatro paquetes federados. |
| `7ddeeee` | `setPuck3DMaterialOverrides`: conserva la selección de materiales del modelo al actualizar la configuración del puck, para cambiar colores/parpadeo sin reemplazar repetidamente el modelo. API Dart y controladores móviles. Los colores y el reloj permanecen en la app. | Mantener mientras no exista una API pública equivalente que conserve esa selección entre actualizaciones. Revisar el modelo y el cambio de configuración, además del primer dibujo. |
| `fd96c94` | `nativeMapIdentifier` y registros débiles por engine/messenger: permiten a extensiones de la app obtener su MapView y detenerse al destruirlo. Son la base del animador nativo de flechas. No agregan algoritmos, relojes ni geometrías al plugin. | Conservar aislamiento entre engines, múltiples mapas y cancelación al destruir la vista. Retirar sólo si upstream ofrece una capacidad equivalente. Ver NATIVE_EXTENSIONS.md. |
| `5a6a069`: `Extensions.swift`, conversor `TilesetDescriptorOptions` | El wrapper Swift `StyleURI` rechaza `""`; el conversor lo descartaba con `nil`, y `compactMap` eliminaba el descriptor. TileStore podía completar una región con cero recursos, y CatedralApp rechazaba la preparación. Se permite sólo el caso de estilo vacío con tilesets explícitos no vacíos, usando el inicializador String de CoreMaps. Las URI no vacías conservan exactamente el camino previo. No cambia Dart, Android, Pigeon ni el estilo visual. | Revisar el conversor antes de reaplicar: si upstream ya conserva el descriptor con estilo vacío, retirar nuestro bloque. No sustituir por un estilo alojado ficticio, no aceptar una región vacía como descargada y no eliminar la validación offline de la app. |
| `94dc447`: `ExternalLocationProvider.kt`, `updateBearing` | El rumbo externo se entrega con `onBearingUpdated(bearing) { duration = 0 }`. Las lecturas frecuentes reiniciaban la animación predeterminada de un segundo del puck; la cámara que sincroniza su rumbo con él mostraba un retraso muy grande. Se conserva la entrega inmediata del rumbo, conservando el seguimiento nativo de cámara. | Afecta sólo el proveedor externo Android ya añadido por el fork. No cambia GPS, iOS, proveedor predeterminado, APIs Dart ni Pigeon. Revisar al actualizar si la ruta externa ya permite configurar o evita esa interpolación; retirar sólo tras comprobar fluidez equivalente. Recompilar Kotlin y verificar en teléfono. |

| `ff616a5`: `mapbox_maps_platform.dart`, `dispose()` | Retira el handler Dart antes de esperar la liberación nativa para no borrar el callback de una vista nueva que reutiliza el sufijo. Excepción autorizada sobre upstream, con regresión en `map_widget_disposal_test.dart`. | Retirar al actualizar si upstream ya protege el handler posterior; conservar el test. Ver «Liberación tardía del canal Dart». |

Los commits `8a4da79`, `8ce40b2` y `6375833` agregan documentación, resultados de
validación y el lock del workspace; no son parches adicionales del renderizador.
Los tests y README modificados por los parches forman parte de su mantenimiento.
No se han modificado archivos generados Pigeon ni binarios de los SDK nativos.

### Contrato de la corrección offline

- `styleURI == ""` con tilesets válidos: conservar descriptor, rango de zoom,
  pixel ratio (o escala de pantalla predeterminada), opciones de style pack y
  opciones extra válidas como JSON.
- `styleURI == ""` sin tilesets: seguir devolviendo `nil`.
- URI válida no vacía: conservar el inicializador anterior.
- URI inválida no vacía: seguir devolviendo `nil`.
- El bloque se aplica también a estimación y comprobación de descriptores porque
  comparten el conversor. No basta corregir únicamente `loadTileRegion`.

La API documenta tilesets con styleURL vacío:
https://docs.mapbox.com/flutter/maps/api/latest/mapbox_maps_flutter/TilesetDescriptorOptions-class.html
El inicializador Swift de conveniencia delega al inicializador String de CoreMaps:
https://github.com/mapbox/mapbox-maps-ios/blob/main/Sources/MapboxMaps/Offline/TilesetDescriptorOptions%2BMapboxMaps.swift

Validación de este cambio: parseo sintáctico Swift correcto. No equivale a
compilar contra MapboxCoreMaps ni a validar una descarga real; quedan pendientes
recompilar iOS y comprobar descarga, reapertura offline y presentación en teléfono.
Después de cambios nativos, detener la ejecución y recompilar: Hot Restart no basta.

### Issues y PR revisadas

Consulta por API pública GitHub el **22/11/2026**; los estados pueden cambiar.
No se publicaron issues, comentarios ni PR desde esta revisión.

| Tema | Resultado |
| --- | --- |
| Ubicación externa | PR **abierta** https://github.com/mapbox/mapbox-maps-flutter/pull/1145 y issue **abierta** https://github.com/mapbox/mapbox-maps-flutter/issues/1085. El backport usa el SHA de la PR indicado arriba, no su HEAD cambiante. |
| Offline sin estilo | No se encontró issue o PR abierta específica al descarte de un descriptor con styleURI vacío. #935 está abierta pero trata fuentes no Mapbox; #678 está abierta y trata raster offline desde Studio. No son una corrección confirmada de nuestro caso. |
| Materiales del puck | No se encontró issue o PR abierta específica para selección persistente de materiales del puck. #1023 está abierta y trata una fuente faltante del modelo de ubicación: relacionada, sin demostrar la misma causa. |
| Registro/extensiones nativas | No se encontró issue o PR abierta equivalente a nativeMapIdentifier y el registro por engine. #731 está abierta y pide interpoladores/listeners de animación de cámara; no reemplaza el acceso nativo requerido por nuestras flechas. |
| Otros parches offline iOS | PR **abierta** https://github.com/mapbox/mapbox-maps-flutter/pull/1119 sobre acceso a diccionarios en el hilo principal. Es un problema diferente; no se incorporó como parte de esta corrección. |

Búsquedas realizadas: `repo:mapbox/mapbox-maps-flutter` con `is:open` y términos
offline/tileset/descriptor, puck/material/location, nativeMap/registry/animation/extension;
y búsquedas sin filtro de estado de `TilesetDescriptorOptions`, `empty styleURI`,
`material puck` y `nativeMapIdentifier`. Ausencia de resultados específicos no
prueba que no existan reportes con otra terminología.

### Procedimiento de actualización

1. Antes de cambiar de base, guardar los cambios pendientes y registrar el SHA
   local actual y el nuevo SHA upstream. No hacer `reset --hard` sobre trabajo sin
   guardar. Los parches del inventario ya están registrados en Git.
2. Obtener upstream y revisar los cambios de API de los cuatro paquetes y los SDK
   nativos. Usar `git diff f92312b HEAD` más `git diff` para incluir parches pendientes.
3. En una actualización controlada, reaplicar sólo los parches que sigan faltando,
   en el orden ubicación externa → materiales → registro nativo → offline iOS.
   No copiar ciegamente Extensions.swift completo sobre una versión nueva.
4. Mantener una entrada por parche con motivo, archivos, SHA y condición de retiro.
   Si upstream lo resuelve, retirar el parche local y adaptar sus consumidores.
5. Registrar y publicar la integración en el fork y actualizar el mismo SHA de
   los cuatro paquetes en el `pubspec.yaml` de CatedralApp y en `MAPBOX.md`.
   Ejecutar `flutter pub get` y conservar el `pubspec.lock` con la revisión
   resuelta. La dependencia Git fija el código sin exigir un checkout local ni
   un verificador adicional. Revisar también los consumidores del checkout
   compartido, incluida test_mapbox, que mantiene sus overrides por ruta.
6. Validar proporcionalmente: compilación móvil y una comprobación de posición/rumbo
   externos, cambio de materiales, creación/destrucción del mapa y descarga/reapertura
   offline. Coordinar pruebas gráficas extensas con el usuario.

## Ajuste pendiente del rumbo externo Android: 23 de noviembre de 2026

Archivo: `mapbox_maps_flutter_mobile/android/src/main/kotlin/com/mapbox/maps/mapbox_maps/ExternalLocationProvider.kt`.
Se usa la sobrecarga pública de `LocationConsumer.onBearingUpdated` para fijar
`duration = 0` en las lecturas de rumbo externo. La prueba posterior con interpolación
lineal de 40 ms empeoró la fluidez en el teléfono y se revirtió. Se conserva duración
cero como el mejor resultado observado hasta ahora; aún quedan saltos por investigar. No se agregan capacidades al SDK:
es una corrección de la integración local de ubicación externa. El objetivo es
quitar la interpolación adicional del puck que alimenta `FollowPuckViewportState`;
la cámara conserva su implementación nativa. La fluidez real queda pendiente de
la prueba del usuario. No acredita por sí sola que todas las causas de retraso
estén resueltas. Las actualizaciones de posición y precisión no se modifican.

SHA-256 actual del archivo: `f3d7bad868b558ae42d8f7a99caa998052601a2d2cd5e031661b4e1275e76768`.
CatedralApp lo verifica junto al parche offline iOS mientras no tengan commit.
Revertir este experimento restaurando la entrega `onBearingUpdated(bearing)` y
actualizando el verificador del consumidor. No descartar otros cambios pendientes.


## Liberación tardía del canal Dart: 24 de noviembre de 2026

Excepción puntual autorizada para modificar código de upstream. En
`mapbox_maps_flutter_mobile/lib/src/mapbox_maps_platform.dart`, `dispose()` retiraba
el handler de `plugins.flutter.io.<suffix>` después de esperar la liberación nativa.
Una vista nueva podía reutilizar ese sufijo y registrar su handler durante la espera;
al regresar, el cierre anterior eliminaba el handler nuevo. Android dibujaba la vista,
pero Dart perdía `onMapCreated` y la recuperación de CatedralApp vencía a los 45 s.

El parche mueve `setMethodCallHandler(null)` antes del `await`, sin cambiar la
asignación de sufijos, APIs públicas, Pigeon ni código Swift/Kotlin. El handler viejo
queda retirado antes de iniciar la espera y el cierre no modifica handlers posteriores.

La prueba `mapbox_maps_flutter_mobile/test/map_widget_disposal_test.dart` demora
artificialmente la respuesta de liberación, crea otra vista con el mismo sufijo y
entrega su notificación nativa después de completar el cierre anterior. Antes del
parche recibía un callback de dos esperados; con el parche recibe ambos. Se ejecuta
sin dispositivo, usando el contexto de paquetes de CatedralApp:

```sh
cd ../catedralapp
flutter test --no-pub ../mapbox-maps-flutter-native-animation/mapbox_maps_flutter_mobile/test/map_widget_disposal_test.dart
```

Al actualizar upstream, revisar el orden de `dispose()` y retirar este parche si
ya no elimina handlers de instancias posteriores. Conservar la regresión para
comprobar la equivalencia. El script `tool/verify_mapbox_fork.dart` de CatedralApp fija la revisión Git del
fork que contiene el código y el test, y exige los paquetes sin cambios locales. La prueba no
acredita por sí sola la recuperación visual en Android/iOS; verificar en teléfono.


Validación posterior (24/11/2026): el usuario confirmó en Android los pasos manuales
1–7 de inicialización y recuperación de CatedralApp, incluidos reintentos con fallo
persistente y recuperación tras retirar la falla con Hot Reload. Queda pendiente la
validación equivalente en iOS; la prueba con canales simulados no la sustituye.


Validación iOS posterior (24/11/2026): el usuario confirmó también los pasos manuales
1–7, incluidos los reintentos consecutivos y la recuperación después de Hot Reload.
La validación manual Android/iOS del parche de liberación del canal queda completada.

## Actualización a v3.36.0 (30/11/2026)

Se integró el tag upstream v3.36.0 (`1fa256a477841c635e5a5d4ff323878f2555b36f`)
en la rama local, sin reescribir los commits de nuestros parches. La rama
`codex/backup-mapbox-3.35.0-before-upgrade-20261130` conserva el estado anterior
(`207dfebbef2ef30113dc31f48de382f92e8eab2b`). Los conflictos de versiones,
README, licencias y changelogs usan la nueva base. El controlador Dart conserva
`NativeMapHandleProvider` con el constructor actualizado de upstream.

Se mantienen ubicación externa, materiales persistentes del puck, registro nativo
por engine, descriptor offline sin estilo, rumbo Android sin interpolación y
liberación anticipada del handler Dart. No se cambiaron los archivos generados
para introducir esos parches. Las nuevas APIs oficiales de cámara libre y HTTP
quedan incorporadas sin sustituir las rutinas de CatedralApp.

Validación acotada: resolución de dependencias del workspace y de CatedralApp;
análisis del módulo widget_mapa sin observaciones; 4 tests aprobados de ubicación
externa y liberación del canal. No se compilaron ni ejecutaron aplicaciones
nativas durante esta actualización. Pendientes en Android/iOS: arranque,
descarga/reapertura offline, puck/parpadeo, flechas nativas, cámara y recuperación.

CatedralApp mantiene `android.builtInKotlin=false`; su adaptación local que aplica
Kotlin sólo al módulo Mapbox sigue siendo necesaria con el build.gradle upstream
3.36.0. No se migró el resto de los plugins ni se retiró MAPBOX-001.

El checkout es compartido con test_mapbox: la demo también resolverá el código
3.36.0 mediante sus overrides locales; no se modificó su proyecto en esta tarea.


## Actualización a v3.36.1 (07/12/2026)

Estado previo del fork: `eeb1604e9d8d118e686b497dfc35f13d3d281ba8`.
Se integra exclusivamente el tag `v3.36.1` de upstream
(`b4b72e57bce49f3d9f6ddae0d700246a9a340d97`), sin incorporar `main`.
Los cuatro paquetes federados pasan a 3.36.1; Android e iOS usan Maps 11.36.1.
La integración conserva el historial y todos los parches locales. El único
conflicto es el changelog de la fachada: se conservan la entrada de ubicación
externa y la sección de la nueva versión.

El diff upstream desde v3.36.0 no cambia las implementaciones de nuestros parches;
no hay correcciones equivalentes nuevas que permitan retirarlos en esta versión.
Se mantienen ubicación externa, materiales del puck, registro por engine,
descriptor offline iOS y protección de liberación del canal Dart.

CatedralApp mantiene la compatibilidad temporal con Kotlin no integrado y alinea
su dependencia Android directa de Maps con 11.36.1. El checkout es compartido con
test_mapbox: sus overrides locales también recibirán esta actualización, sin que
se modifique la demo durante este trabajo.

Pruebas en dispositivo pendientes: arranque, gestos y brújula, puck/parpadeo,
flechas, mapa de grabaciones y reapertura sin conexión en Android e iOS.
Las mejoras de consumo de CPU requieren medición; esta actualización no acredita
por sí sola una reducción de temperatura o de consumo de batería.

Validación acotada de esta integración: resolución de dependencias del workspace
y de CatedralApp; cuatro tests aprobados de ubicación externa y liberación del
mapa. El análisis del módulo widget_mapa no presenta errores ni advertencias;
conserva once avisos de importaciones Material de Flutter deprecadas. No se
compiló ni ejecutó una aplicación nativa para esta actualización.


## Publicación del fork (07/12/2026)

El fork y su rama de desarrollo están publicados en GitHub. CatedralApp deja
los overrides por ruta y consume los cuatro paquetes por Git con el mismo SHA.
El código de Maps 3.36.1 quedó integrado en
`7a2c794f7636f986259ad7b9c8a1a3db91924de1`; esta actualización documental no
cambia el plugin. No se agrega `pubspec_overrides.yaml` a CatedralApp.

## Prueba local de v3.37.0 (10/12/2026)

Se preparó el tag oficial v3.37.0 sobre una rama local y se reaplicaron los
parches de ubicación externa, materiales del puck, registro nativo por engine,
descriptor offline iOS con estilo vacío, rumbo Android sin interpolación y
liberación anticipada del handler Dart. El conversor iOS de upstream sigue
descartando el estilo vacío y la liberación Dart todavía retira el handler
después de esperar al código nativo. Se conservan los tests de regresión del
fork y se toman de upstream los tests generados y las dependencias de la versión.

CatedralApp usa los cuatro paquetes por ruta durante la prueba. La rama publicada
y su SHA se conservan para volver a 3.36.1. La demo que apunta a este checkout
también resolverá 3.37.0.

Validación acotada: resolución de dependencias Dart en ambos proyectos y de
SwiftPM en CatedralApp, análisis del código de Mapbox de la app sin observaciones
y diez tests del fork aprobados. Pendiente compilar y probar en teléfonos.

## Actualización local a v3.37.1

Se aplicó la diferencia oficial entre `v3.37.0` (`c91f6bc`) y `v3.37.1`
(`32f0f4c`) sobre el fork `a3790ab`. Se conservó la entrada de la PR #1145
en el historial. No hubo cambios de upstream en la lógica de los parches.

La compilación de Android e iOS y el circuito funcional de Patrol en el Xiaomi
y el iPhone 13 pasaron. La prueba de progreso offline puede fallar al liberar
`TileStore` después de retirar el canal simulado, tanto en 3.37.0 como en 3.37.1.

### Selector de interiores en Android (`a1938ec`)

En Android, `MapboxMapFactory.kt` usa los plugins predeterminados sin agregar
el selector de interiores. `IndoorSelectorController.kt` admite su ausencia.
Este cambio previo evita que el listener de desplazamiento retenga la vista
del mapa. Retirarlo solo tras verificar que el SDK libera las vistas al recrear
el mapa con el selector habilitado.
