import Foundation
import CoreLocation
import Combine

// MARK: - Presence Service

@Observable
final class PresenceService {
    static let shared = PresenceService()

    // State
    private(set) var nearbyUsers: [NearbyUser] = []
    private(set) var isScanning = false
    private(set) var lastScanAt: Date?

    // Users who have been sent signals (they disappear)
    private var sentSignalUserIds: Set<String> = []

    // Internal
    private var scanTask: Task<Void, Never>?
    private var locationCancellable: AnyCancellable?

    private init() {}

    // MARK: - Scanning

    func startScanning() {
        guard !isScanning else { return }
        isScanning = true

        // Subscribe to location updates
        LocationService.shared.onLocationUpdate = { [weak self] location in
            self?.handleLocationUpdate(location)
        }

        // Start location updates
        LocationService.shared.startUpdating()

        // Start polling for nearby users
        scanTask = Task { [weak self] in
            while !Task.isCancelled {
                await self?.fetchNearbyUsers()
                try? await Task.sleep(for: .seconds(3))
            }
        }
    }

    func stopScanning() {
        isScanning = false
        scanTask?.cancel()
        scanTask = nil
        LocationService.shared.stopUpdating()
        nearbyUsers = []
    }

    // MARK: - Signal Handling

    func markUserAsSignaled(_ userId: String) {
        sentSignalUserIds.insert(userId)
        // Remove from nearby users immediately
        withAnimation(.smooth(duration: 0.3)) {
            nearbyUsers.removeAll { $0.user.id == userId }
        }
    }

    func clearSignaledUsers() {
        sentSignalUserIds.removeAll()
    }

    // MARK: - Private

    private func handleLocationUpdate(_ location: CLLocation) {
        // Presence is updated by LocationService directly
    }

    private func fetchNearbyUsers() async {
        guard let location = LocationService.shared.currentLocation else { return }

        do {
            let userDTOs = try await SupabaseService.shared.fetchNearbyUsers(
                latitude: location.coordinate.latitude,
                longitude: location.coordinate.longitude,
                radiusMeters: 25
            )

            let users = userDTOs
                .map { $0.toNearbyUser() }
                .filter { !sentSignalUserIds.contains($0.user.id) }

            await MainActor.run {
                updateNearbyUsers(users)
            }

            lastScanAt = Date()
        } catch {
            print("Failed to fetch nearby users: \(error)")
        }
    }

    private func updateNearbyUsers(_ newUsers: [NearbyUser]) {
        let currentIds = Set(nearbyUsers.map { $0.id })
        let newIds = Set(newUsers.map { $0.id })

        // Users who left
        let leftIds = currentIds.subtracting(newIds)

        // Users who arrived
        let arrivedIds = newIds.subtracting(currentIds)

        // Animate removals
        if !leftIds.isEmpty {
            withAnimation(.smooth(duration: 0.4)) {
                nearbyUsers.removeAll { leftIds.contains($0.id) }
            }
        }

        // Update existing users (proximity might have changed)
        for (index, user) in nearbyUsers.enumerated() {
            if let updated = newUsers.first(where: { $0.id == user.id }) {
                if nearbyUsers[index].proximity != updated.proximity {
                    withAnimation(.smooth(duration: 0.3)) {
                        nearbyUsers[index] = NearbyUser(
                            user: user.user,
                            proximity: updated.proximity,
                            appearedAt: user.appearedAt
                        )
                    }
                }
            }
        }

        // Animate arrivals
        if !arrivedIds.isEmpty {
            let arrivals = newUsers.filter { arrivedIds.contains($0.id) }
            withAnimation(.smooth(duration: 0.5)) {
                nearbyUsers.append(contentsOf: arrivals)
            }
        }

        // Sort by proximity then by appearance time
        nearbyUsers.sort { lhs, rhs in
            if lhs.proximity.rawValue != rhs.proximity.rawValue {
                return lhs.proximity.rawValue < rhs.proximity.rawValue
            }
            return lhs.appearedAt < rhs.appearedAt
        }
    }
}

// MARK: - Animation Helper

@MainActor
func withAnimation<Result>(_ animation: Animation, _ body: () -> Result) -> Result {
    var transaction = Transaction(animation: animation)
    return withTransaction(transaction, body)
}

extension Animation {
    static func smooth(duration: Double) -> Animation {
        .spring(duration: duration, bounce: 0.2)
    }
}
