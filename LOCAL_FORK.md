# Fork local para CatedralApp

Solicitud: crear un fork local en Proyectos y aplicar la PR de proveedor de ubicación externo, para poder alimentar el puck nativo con posición y orientación de la aplicación.

## Procedencia

- Upstream: https://github.com/mapbox/mapbox-maps-flutter (remote `upstream`; sin publicación de fork remoto).
- Base: `v3.35.0`, commit `f92312ba158aa7969cb18b62214253ea3ca0b717`, compatible con la versión de `test_mapbox` y Maps nativo 11.35.0.
- Rama local: `codex/external-location-provider`.
- PR: https://github.com/mapbox/mapbox-maps-flutter/pull/1145.
- Commit de la PR aplicado: `09d07d79781c3b5a744fa5ef0038e0f13ca69a34`, mediante cherry-pick con atribución, commit local `86c77a5`.
- Único conflicto: changelog de la fachada; se conservó el historial de 3.35.0 y se agregó solo la entrada correspondiente a esta PR.

No se modificó el comportamiento de la PR ni se incorporaron los demás cambios de `main`/3.36.0. El lock del workspace registra las dependencias utilizadas para validar el fork.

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
