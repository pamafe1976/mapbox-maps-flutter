import Flutter
import Foundation
import MapboxMaps

/// Generic extension seam. Access only on the main thread; the controller owns the view.
public enum MapboxNativeMapRegistry {
    private final class Entry {
        weak var view: MapView?
        var listeners: [UUID: () -> Void] = [:]
        init(_ view: MapView) { self.view = view }
    }
    private static var entries: [String: Entry] = [:]
    private static func key(_ messenger: FlutterBinaryMessenger, _ id: Int) -> String {
        "\(ObjectIdentifier(messenger as AnyObject)):\(id)"
    }
    static func register(messenger: FlutterBinaryMessenger, id: Int, view: MapView) {
        unregister(messenger: messenger, id: id)
        entries[key(messenger, id)] = Entry(view)
    }
    public static func view(messenger: FlutterBinaryMessenger, id: Int) -> MapView? {
        entries[key(messenger, id)]?.view
    }
    public static func onDispose(messenger: FlutterBinaryMessenger, id: Int, callback: @escaping () -> Void) -> () -> Void {
        guard let entry = entries[key(messenger, id)] else { return {} }
        let token = UUID()
        entry.listeners[token] = callback
        return { [weak entry] in entry?.listeners.removeValue(forKey: token) }
    }
    static func unregister(messenger: FlutterBinaryMessenger, id: Int) {
        let entry = entries.removeValue(forKey: key(messenger, id))
        for callback in Array(entry?.listeners.values ?? Dictionary<UUID, () -> Void>().values) { callback() }
    }
}
