package com.mapbox.maps.mapbox_maps

import com.mapbox.maps.MapView
import io.flutter.plugin.common.BinaryMessenger
import java.lang.ref.WeakReference

/** Generic extension seam. Access only on the UI thread; the controller owns the view. */
object MapboxNativeMapRegistry {
  private class Entry(view: MapView) {
    val view = WeakReference(view)
    val listeners = mutableSetOf<() -> Unit>()
  }
  private val entries = mutableMapOf<Pair<BinaryMessenger, Long>, Entry>()

  internal fun register(messenger: BinaryMessenger, id: Long, view: MapView) {
    unregister(messenger, id)
    entries[messenger to id] = Entry(view)
  }

  fun view(messenger: BinaryMessenger, id: Long): MapView? = entries[messenger to id]?.view?.get()

  fun onDispose(messenger: BinaryMessenger, id: Long, callback: () -> Unit): () -> Unit {
    val entry = entries[messenger to id] ?: return {}
    entry.listeners.add(callback)
    return { entry.listeners.remove(callback) }
  }

  internal fun unregister(messenger: BinaryMessenger, id: Long) {
    entries.remove(messenger to id)?.listeners?.toList()?.forEach { it() }
  }
}
