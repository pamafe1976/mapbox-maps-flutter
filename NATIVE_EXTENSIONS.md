# Generic mobile extension bridge

This additive patch is independent of any application or animation algorithm.
It is based on `7ddeeeed1286934aca7cb3dfd311bb08277902a1` (the existing external
location / puck fork). No generated Pigeon files or native SDK internals change.

- `MapboxMap.nativeMapIdentifier` returns an opaque, engine-scoped mobile handle,
  or null when the platform controller does not implement the optional capability.
- Android `MapboxNativeMapRegistry` and iOS `MapboxNativeMapRegistry` look up a
  native MapView using the **same engine binary messenger** plus that identifier.
- `onDispose` returns an unsubscribe callback. Extensions must stop callbacks and
  release their own resources when the map is disposed.
- The registry only holds weak references to views; it does not own or create
  maps. Access the registry and map UI/style APIs on the platform UI/main thread.

The controller integrations are one registration and one removal call per
platform. All routing, clocks, geometry, source updates, Flutter channels and
application-specific configuration belong outside this repository.

For updates from upstream, port this bridge as one isolated commit and check
creation/disposal, multiple map instances, and the optional Dart handle. Existing
web and mock controllers do not have to implement the optional capability.
