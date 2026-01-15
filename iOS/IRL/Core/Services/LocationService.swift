import Foundation
import CoreLocation
import Combine

// MARK: - Location Service

@Observable
final class LocationService: NSObject {
    static let shared = LocationService()

    // State
    private(set) var authorizationStatus: CLAuthorizationStatus = .notDetermined
    private(set) var currentLocation: CLLocation?
    private(set) var isUpdating = false
    private(set) var lastError: Error?

    // Configuration
    private let maxRadius: CLLocationDistance = 25.0
    private let desiredAccuracy: CLLocationAccuracy = kCLLocationAccuracyBest
    private let distanceFilter: CLLocationDistance = 5.0

    // Internal
    private var locationManager: CLLocationManager
    private var updateTimer: Timer?
    private var backgroundTask: UIBackgroundTaskIdentifier = .invalid

    // Callbacks
    var onLocationUpdate: ((CLLocation) -> Void)?
    var onAuthorizationChange: ((CLAuthorizationStatus) -> Void)?

    private override init() {
        locationManager = CLLocationManager()
        super.init()

        locationManager.delegate = self
        locationManager.desiredAccuracy = desiredAccuracy
        locationManager.distanceFilter = distanceFilter
        locationManager.allowsBackgroundLocationUpdates = false
        locationManager.pausesLocationUpdatesAutomatically = true
        locationManager.activityType = .other
    }

    // MARK: - Authorization

    func requestAuthorization() {
        locationManager.requestWhenInUseAuthorization()
    }

    var isAuthorized: Bool {
        switch authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            return true
        default:
            return false
        }
    }

    // MARK: - Location Updates

    func startUpdating() {
        guard isAuthorized else {
            requestAuthorization()
            return
        }

        guard !isUpdating else { return }

        isUpdating = true
        lastError = nil
        locationManager.startUpdatingLocation()

        // Update presence every 5 seconds when active
        updateTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            self?.updatePresenceIfNeeded()
        }
    }

    func stopUpdating() {
        isUpdating = false
        locationManager.stopUpdatingLocation()
        updateTimer?.invalidate()
        updateTimer = nil

        // Remove presence when stopping
        Task {
            try? await SupabaseService.shared.removePresence()
        }
    }

    // MARK: - Presence Update

    private func updatePresenceIfNeeded() {
        guard let location = currentLocation,
              location.horizontalAccuracy <= 20 else {
            return
        }

        Task {
            do {
                try await SupabaseService.shared.updatePresence(
                    latitude: location.coordinate.latitude,
                    longitude: location.coordinate.longitude
                )
            } catch {
                print("Failed to update presence: \(error)")
            }
        }
    }

    // MARK: - Distance Calculation

    func distance(to coordinate: CLLocationCoordinate2D) -> CLLocationDistance? {
        guard let current = currentLocation else { return nil }
        let target = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        return current.distance(from: target)
    }

    func isWithinRadius(_ coordinate: CLLocationCoordinate2D) -> Bool {
        guard let distance = distance(to: coordinate) else { return false }
        return distance <= maxRadius
    }

    // MARK: - Background Handling

    func applicationDidEnterBackground() {
        // NO background tracking - stop everything
        stopUpdating()
    }

    func applicationWillEnterForeground() {
        // Resume if we were tracking before
        if isAuthorized {
            startUpdating()
        }
    }
}

// MARK: - CLLocationManagerDelegate

extension LocationService: CLLocationManagerDelegate {
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        onAuthorizationChange?(authorizationStatus)

        if isAuthorized && !isUpdating {
            startUpdating()
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }

        // Filter out inaccurate locations
        guard location.horizontalAccuracy <= 20 else {
            return
        }

        // Filter out old locations
        guard abs(location.timestamp.timeIntervalSinceNow) < 10 else {
            return
        }

        currentLocation = location
        onLocationUpdate?(location)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        lastError = error

        if let clError = error as? CLError {
            switch clError.code {
            case .denied:
                stopUpdating()
            case .network:
                // Retry after delay
                DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in
                    if self?.isUpdating == true {
                        self?.locationManager.startUpdatingLocation()
                    }
                }
            default:
                break
            }
        }
    }
}

// MARK: - Location Coordinate Extension

extension CLLocationCoordinate2D: Equatable {
    public static func == (lhs: CLLocationCoordinate2D, rhs: CLLocationCoordinate2D) -> Bool {
        lhs.latitude == rhs.latitude && lhs.longitude == rhs.longitude
    }
}
