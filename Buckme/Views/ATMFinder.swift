import SwiftUI
import MapKit
import CoreLocation

/// One ATM from Apple Maps search.
struct ATMPlace: Identifiable, Equatable {
    let id: String
    let name: String
    let address: String
    let coordinate: CLLocationCoordinate2D
    let distance: CLLocationDistance?

    static func == (a: ATMPlace, b: ATMPlace) -> Bool { a.id == b.id }

    var destination: Destination {
        Destination(name: name, address: address, lat: coordinate.latitude, lon: coordinate.longitude)
    }
}

extension Destination {
    func matches(_ p: ATMPlace) -> Bool {
        abs(lat - p.coordinate.latitude) < 1e-6 && abs(lon - p.coordinate.longitude) < 1e-6
    }
    var coordinate: CLLocationCoordinate2D { CLLocationCoordinate2D(latitude: lat, longitude: lon) }
}

/// Finds the user's location (when allowed) and searches Apple Maps for nearby ATMs.
final class ATMFinder: NSObject, ObservableObject, CLLocationManagerDelegate {
    enum Phase { case idle, locating, searching, done, empty }

    /// Default area when location is off: Oklahoma City.
    static let fallbackCenter = CLLocationCoordinate2D(latitude: 35.4676, longitude: -97.5164)

    @Published var region = MKCoordinateRegion(center: ATMFinder.fallbackCenter,
                                               latitudinalMeters: 4000, longitudinalMeters: 4000)
    @Published private(set) var places: [ATMPlace] = []
    @Published private(set) var phase: Phase = .idle
    @Published private(set) var denied = false
    @Published private(set) var started = false

    private let manager = CLLocationManager()
    private var userLocation: CLLocation?
    private var searches: [MKLocalSearch] = []
    private var generation = 0
    private var lastStatus: CLAuthorizationStatus?

    func startIfNeeded() {
        guard !started else { return }
        started = true
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        handle(manager.authorizationStatus)
    }

    private func handle(_ status: CLAuthorizationStatus) {
        guard status != lastStatus else { return }
        lastStatus = status
        switch status {
        case .notDetermined:
            phase = .locating
            manager.requestWhenInUseAuthorization()
        case .denied, .restricted:
            denied = true
            searchArea(region.center)
        default:
            denied = false
            phase = .locating
            manager.requestLocation()
        }
    }

    func locationManagerDidChangeAuthorization(_ m: CLLocationManager) {
        guard started else { return }
        handle(m.authorizationStatus)
    }

    func locationManager(_ m: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        let first = userLocation == nil
        userLocation = loc
        if first {
            region = MKCoordinateRegion(center: loc.coordinate, latitudinalMeters: 3000, longitudinalMeters: 3000)
            searchArea(loc.coordinate)
        }
    }

    func locationManager(_ m: CLLocationManager, didFailWithError error: Error) {
        if phase == .locating { searchArea(region.center) }
    }

    func recenterOnUser() {
        guard let loc = userLocation else { return }
        withAnimation { region = MKCoordinateRegion(center: loc.coordinate, latitudinalMeters: 3000, longitudinalMeters: 3000) }
        searchArea(loc.coordinate)
    }

    var hasUserLocation: Bool { userLocation != nil }

    /// Search around a point with two Apple Maps searches at once, then combine them:
    /// places tagged as ATMs or banks, and a plain "ATM" text search (catches ATMs Apple did not tag).
    /// Results are combined with the bundled OpenStreetMap list (ATMDirectory).
    func searchArea(_ center: CLLocationCoordinate2D) {
        phase = .searching
        searches.forEach { $0.cancel() }
        generation += 1
        let gen = generation

        let atmReq = MKLocalPointsOfInterestRequest(center: center, radius: 4000)
        atmReq.pointOfInterestFilter = MKPointOfInterestFilter(including: [.atm, .bank])
        let textReq = MKLocalSearch.Request()
        textReq.naturalLanguageQuery = "ATM"
        textReq.region = MKCoordinateRegion(center: center, latitudinalMeters: 8000, longitudinalMeters: 8000)

        searches = [MKLocalSearch(request: atmReq), MKLocalSearch(request: textReq)]
        var results: [[MKMapItem]] = Array(repeating: [], count: searches.count)
        let group = DispatchGroup()
        for (i, s) in searches.enumerated() {
            group.enter()
            s.start { resp, _ in
                results[i] = resp?.mapItems ?? []
                group.leave()
            }
        }
        group.notify(queue: .main) { [weak self] in
            guard let self = self, gen == self.generation else { return }
            self.finish(results.flatMap { $0 }, around: center)
        }
    }

    /// A place with an ATM: Apple's ATM or bank category, or a result named as an ATM.
    private static func isATM(_ item: MKMapItem) -> Bool {
        if item.pointOfInterestCategory == .atm || item.pointOfInterestCategory == .bank { return true }
        let name = item.name ?? ""
        return name.range(of: #"\bATMs?\b"#, options: [.regularExpression, .caseInsensitive]) != nil
    }

    private func finish(_ items: [MKMapItem], around center: CLLocationCoordinate2D) {
        let origin = userLocation ?? CLLocation(latitude: center.latitude, longitude: center.longitude)
        let maxDistance: CLLocationDistance = 8000
        var list: [ATMPlace] = []
        var spots: [CLLocation] = []

        func add(_ name: String, _ address: String, _ c: CLLocationCoordinate2D) {
            let loc = CLLocation(latitude: c.latitude, longitude: c.longitude)
            let dist = loc.distance(from: origin)
            guard dist < maxDistance else { return }
            // The same place from two sources (within 40 m) counts once; the first one wins.
            guard !spots.contains(where: { $0.distance(from: loc) < 40 }) else { return }
            spots.append(loc)
            list.append(ATMPlace(id: String(format: "%.6f,%.6f", c.latitude, c.longitude),
                                 name: name, address: address, coordinate: c,
                                 distance: userLocation == nil ? nil : dist))
        }

        for item in items where ATMFinder.isATM(item) {
            add(item.name ?? "ATM", ATMFinder.address(item.placemark), item.placemark.coordinate)
        }
        for p in ATMDirectory.near(origin.coordinate, within: maxDistance) {
            add(p.name, p.address, p.coordinate)
        }
        list.sort { CLLocation(latitude: $0.coordinate.latitude, longitude: $0.coordinate.longitude).distance(from: origin)
                  < CLLocation(latitude: $1.coordinate.latitude, longitude: $1.coordinate.longitude).distance(from: origin) }
        places = Array(list.prefix(50))
        phase = places.isEmpty ? .empty : .done
    }

    private static func address(_ p: MKPlacemark) -> String {
        let street = [p.subThoroughfare, p.thoroughfare].compactMap { $0 }.joined(separator: " ")
        return [street, p.locality ?? ""].filter { !$0.isEmpty }.joined(separator: ", ")
    }

    static let distanceFormatter: MKDistanceFormatter = {
        let f = MKDistanceFormatter()
        f.unitStyle = .abbreviated
        return f
    }()
}

struct ATMScreen: View {
    @EnvironmentObject var m: AppModel
    var active = true
    @StateObject private var finder = ATMFinder()

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: "ATM Finder") { m.back() }
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    mapCard
                    if finder.denied { locationOffNote }
                    results
                    Text("Some locations © OpenStreetMap contributors")
                        .font(BM.font(11))
                        .foregroundColor(BM.gray)
                        .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .padding(.bottom, 20)
            }
            BottomSheet {
                if let d = m.destination {
                    HStack(spacing: 8) {
                        Icon(svg: Icons.destination, color: BM.purple, size: 18)
                        Text(d.name).font(BM.font(15, .semibold)).foregroundColor(BM.ink).lineLimit(1)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 2)
                    Button("Get Directions") { directions(to: d) }.buttonStyle(BMButtonStyle(primary: true))
                    Button("Remove Destination") { m.setDestination(nil) }.buttonStyle(BMButtonStyle(primary: false))
                } else {
                    Text("Tap an ATM to set it as your destination")
                        .font(BM.font(13))
                        .foregroundColor(Color(hex: "5F5C66"))
                        .frame(maxWidth: .infinity)
                    Button("Get Directions") {}.buttonStyle(BMButtonStyle(primary: true)).disabled(true)
                }
            }
        }
        .background(BM.sheetGray.ignoresSafeArea())
        .onAppear { if active { finder.startIfNeeded() } }
        .onChange(of: active) { isActive in if isActive { finder.startIfNeeded() } }
    }

    // MARK: Map

    private var mapCard: some View {
        ZStack(alignment: .bottom) {
            if finder.started {
                Map(coordinateRegion: $finder.region, showsUserLocation: !finder.denied, annotationItems: finder.places) { p in
                    MapAnnotation(coordinate: p.coordinate) {
                        ATMPin(selected: m.destination?.matches(p) ?? false) { choose(p) }
                    }
                }
            } else {
                Color(hex: "E3E2E8")
            }
            HStack(spacing: 8) {
                Button { finder.searchArea(finder.region.center) } label: {
                    Text("Search This Area")
                        .font(BM.font(14, .semibold))
                        .foregroundColor(BM.purple)
                        .padding(.horizontal, 14)
                        .frame(height: 34)
                        .background(Capsule().fill(Color.white))
                        .shadow(color: .black.opacity(0.15), radius: 6, x: 0, y: 3)
                }
                if finder.hasUserLocation {
                    Button { finder.recenterOnUser() } label: {
                        Image(systemName: "location.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(BM.purple)
                            .frame(width: 34, height: 34)
                            .background(Circle().fill(Color.white))
                            .shadow(color: .black.opacity(0.15), radius: 6, x: 0, y: 3)
                    }
                    .accessibilityLabel("Show my location")
                }
            }
            .buttonStyle(PressScale())
            .padding(.bottom, 12)
        }
        .frame(height: 280)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(BM.hairSoft, lineWidth: 1))
    }

    private var locationOffNote: some View {
        HStack(alignment: .top, spacing: 10) {
            Icon(svg: Icons.warn, color: BM.purple, size: 18).padding(.top, 1)
            VStack(alignment: .leading, spacing: 6) {
                Text("Location is off, so you're seeing ATMs in Oklahoma City. Turn on Location for Buckme to see ATMs near you.")
                    .font(BM.font(13))
                    .foregroundColor(BM.label)
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                }
                .font(BM.font(13, .semibold))
                .foregroundColor(BM.purple)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color(hex: "EFE8FD")))
    }

    // MARK: List

    @ViewBuilder private var results: some View {
        switch finder.phase {
        case .idle, .locating, .searching:
            HStack(spacing: 10) {
                ProgressView().tint(BM.purple)
                Text(finder.phase == .searching ? "Finding ATMs…" : "Getting your location…")
                    .font(BM.font(15)).foregroundColor(BM.gray)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 28)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white))
        case .empty:
            Text("No ATMs found here. Move the map and tap Search This Area.")
                .font(BM.font(15))
                .foregroundColor(BM.gray)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 28)
                .padding(.horizontal, 16)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white))
        case .done:
            VStack(spacing: 0) {
                ForEach(Array(finder.places.enumerated()), id: \.element.id) { i, p in
                    if i > 0 { Rectangle().fill(BM.hair).frame(height: 1) }
                    ATMRow(place: p, selected: m.destination?.matches(p) ?? false) { choose(p) }
                }
            }
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(BM.hairSoft, lineWidth: 1))
        }
    }

    private func choose(_ p: ATMPlace) {
        m.setDestination(p.destination)
        withAnimation(.easeInOut(duration: 0.35)) {
            finder.region = MKCoordinateRegion(center: p.coordinate, span: finder.region.span)
        }
    }

    private func directions(to d: Destination) {
        let item = MKMapItem(placemark: MKPlacemark(coordinate: d.coordinate))
        item.name = d.name
        item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDefault])
    }
}

struct ATMPin: View {
    let selected: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            ZStack {
                Circle().fill(selected ? BM.purple : Color.white)
                Circle().strokeBorder(BM.purple, lineWidth: 2)
                Icon(svg: Icons.atm, color: selected ? .white : BM.purple, lineWidth: 6, size: selected ? 24 : 19)
            }
            .frame(width: selected ? 40 : 32, height: selected ? 40 : 32)
            .shadow(color: .black.opacity(0.25), radius: 4, x: 0, y: 2)
        }
        .buttonStyle(PressScale(scale: 0.9))
        .animation(.easeOut(duration: 0.2), value: selected)
    }
}

struct ATMRow: View {
    let place: ATMPlace
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Icon(svg: Icons.atm, color: selected ? .white : BM.purple, lineWidth: 6, size: 20)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(selected ? BM.purple : Color(hex: "EFE8FD")))
                VStack(alignment: .leading, spacing: 2) {
                    Text(place.name).font(BM.font(15, .semibold)).foregroundColor(BM.ink).lineLimit(1)
                    if !place.address.isEmpty {
                        Text(place.address).font(BM.font(13)).foregroundColor(BM.gray).lineLimit(1)
                    }
                }
                Spacer(minLength: 8)
                if selected {
                    GoalDot(on: true, size: 24, iconSize: 12, lineWidth: 2.4)
                } else if let d = place.distance {
                    Text(ATMFinder.distanceFormatter.string(fromDistance: d))
                        .font(BM.font(14, .semibold))
                        .foregroundColor(BM.purple)
                }
            }
            .padding(14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
