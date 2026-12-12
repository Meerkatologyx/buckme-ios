import Foundation
import CoreLocation

/// ATM and bank locations bundled with the app (Data/atms-oklahoma.json), from OpenStreetMap.
/// Data © OpenStreetMap contributors, available under the Open Database License (ODbL):
/// https://www.openstreetmap.org/copyright
/// Each entry is [latitude, longitude, name, address].
enum ATMDirectory {
    struct Entry {
        let coordinate: CLLocationCoordinate2D
        let name: String
        let address: String
    }

    static let all: [Entry] = {
        guard let url = Bundle.main.url(forResource: "atms-oklahoma", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let rows = try? JSONSerialization.jsonObject(with: data) as? [[Any]] else { return [] }
        return rows.compactMap { r in
            guard r.count >= 4,
                  let lat = (r[0] as? NSNumber)?.doubleValue,
                  let lon = (r[1] as? NSNumber)?.doubleValue else { return nil }
            return Entry(coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lon),
                         name: r[2] as? String ?? "ATM",
                         address: r[3] as? String ?? "")
        }
    }()

    /// Entries within `meters` of a point.
    static func near(_ center: CLLocationCoordinate2D, within meters: CLLocationDistance) -> [Entry] {
        // Cheap bounding-box check first, then exact distance.
        let dLat = meters / 111_000
        let dLon = meters / (111_000 * max(cos(center.latitude * .pi / 180), 0.01))
        let origin = CLLocation(latitude: center.latitude, longitude: center.longitude)
        return all.filter { e in
            abs(e.coordinate.latitude - center.latitude) <= dLat &&
            abs(e.coordinate.longitude - center.longitude) <= dLon &&
            CLLocation(latitude: e.coordinate.latitude, longitude: e.coordinate.longitude).distance(from: origin) <= meters
        }
    }
}
