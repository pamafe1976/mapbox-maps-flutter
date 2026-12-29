package com.mapbox.maps.mapbox_maps

import com.mapbox.maps.MapView
import com.mapbox.maps.MapboxExperimental
import com.mapbox.maps.mapbox_maps.mapping.applyFromFLT
import com.mapbox.maps.mapbox_maps.mapping.toFLT
import com.mapbox.maps.mapbox_maps.pigeons.IndoorSelectorSettings
import com.mapbox.maps.mapbox_maps.pigeons.IndoorSelectorSettingsInterface
import com.mapbox.maps.plugin.Plugin
import com.mapbox.maps.plugin.indoorselector.IndoorSelectorPlugin

@OptIn(MapboxExperimental::class)
class IndoorSelectorController(private val mapView: MapView) : IndoorSelectorSettingsInterface {

  private val selector: IndoorSelectorPlugin?
    get() = mapView.getPlugin(Plugin.MAPBOX_INDOOR_SELECTOR_PLUGIN_ID)

  override fun getSettings(): IndoorSelectorSettings =
    selector?.toFLT(mapView.context) ?: IndoorSelectorSettings(enabled = false)

  override fun updateSettings(settings: IndoorSelectorSettings) {
    selector?.applyFromFLT(settings, mapView.context)
  }
}
