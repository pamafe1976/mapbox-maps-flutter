# Puente móvil de extensiones nativas

Parche aditivo independiente de la aplicación y del algoritmo de animación.
Se basa en `7ddeeeed1286934aca7cb3dfd311bb08277902a1` (fork existente de
ubicación externa y puck). No modifica archivos Pigeon generados ni internals
binarios de los SDK nativos.

- `MapboxMap.nativeMapIdentifier` devuelve un identificador móvil opaco por engine,
  o null cuando el controlador no implementa esta capacidad opcional.
- Los registros `MapboxNativeMapRegistry` de Android e iOS buscan el MapView usando
  el mismo binary messenger del engine y ese identificador.
- `onDispose` devuelve una función de desuscripción. Las extensiones deben detener
  callbacks y liberar sus recursos al destruir el mapa.
- El registro sólo mantiene referencias débiles; no crea ni posee los mapas.
  Acceder al registro y a las API de vista/estilo desde el hilo principal de la plataforma.

Los controladores agregan una llamada de registro y una de eliminación por plataforma.
Los relojes, geometrías, actualización de fuentes, canales Flutter y configuración
específica de la aplicación pertenecen fuera de este repositorio.

Al actualizar upstream, trasladar este puente como un parche aislado y comprobar
creación/destrucción, múltiples mapas y el identificador opcional Dart.
Los controladores web y los dobles de prueba no tienen que implementar la capacidad.
Motivo, revisión, issues consultadas y condiciones de retiro en `LOCAL_FORK.md`.
