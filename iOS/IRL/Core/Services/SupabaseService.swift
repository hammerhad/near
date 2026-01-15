import Foundation
import Combine

// MARK: - Supabase Configuration

enum SupabaseConfig {
    static let url = URL(string: "YOUR_SUPABASE_URL")!
    static let anonKey = "YOUR_SUPABASE_ANON_KEY"

    // Real-time channels
    static let presenceChannel = "presence"
    static let signalsChannel = "signals"
}

// MARK: - Supabase Client

@Observable
final class SupabaseService {
    static let shared = SupabaseService()

    private(set) var isConnected = false
    private var webSocket: URLSessionWebSocketTask?
    private var session: URLSession
    private var accessToken: String?

    // Real-time subscriptions
    private var presenceSubscription: AnyCancellable?
    private var signalSubscription: AnyCancellable?

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.waitsForConnectivity = true
        self.session = URLSession(configuration: config)
    }

    // MARK: - Authentication

    func signInWithApple(idToken: String, nonce: String) async throws -> User {
        let body: [String: Any] = [
            "id_token": idToken,
            "nonce": nonce,
            "provider": "apple"
        ]

        let response: AuthResponse = try await post(
            path: "/auth/v1/token?grant_type=id_token",
            body: body
        )

        self.accessToken = response.accessToken
        return response.user
    }

    func signOut() async throws {
        try await post(path: "/auth/v1/logout", body: [:], authenticated: true)
        self.accessToken = nil
        disconnect()
    }

    func restoreSession() async throws -> User? {
        guard let token = KeychainHelper.get(key: "access_token") else {
            return nil
        }

        self.accessToken = token

        let response: UserResponse = try await get(
            path: "/auth/v1/user",
            authenticated: true
        )

        return response.user
    }

    // MARK: - Presence (Real-time Location)

    func updatePresence(latitude: Double, longitude: Double) async throws {
        let body: [String: Any] = [
            "latitude": latitude,
            "longitude": longitude,
            "updated_at": ISO8601DateFormatter().string(from: Date())
        ]

        try await post(
            path: "/rest/v1/rpc/update_presence",
            body: body,
            authenticated: true
        )
    }

    func subscribeToNearbyUsers(
        latitude: Double,
        longitude: Double,
        radiusMeters: Double = 25,
        onUpdate: @escaping ([NearbyUserDTO]) -> Void
    ) {
        // Real-time subscription via WebSocket
        let channel = "nearby:\(latitude):\(longitude)"

        connectWebSocket()

        let subscribeMessage: [String: Any] = [
            "event": "phx_join",
            "topic": "realtime:public:presence",
            "payload": [
                "config": [
                    "broadcast": ["self": false],
                    "presence": ["key": ""]
                ]
            ],
            "ref": UUID().uuidString
        ]

        sendWebSocketMessage(subscribeMessage)

        // Poll for nearby users (backup for real-time)
        Task {
            while isConnected {
                do {
                    let users = try await fetchNearbyUsers(
                        latitude: latitude,
                        longitude: longitude,
                        radiusMeters: radiusMeters
                    )
                    await MainActor.run {
                        onUpdate(users)
                    }
                } catch {
                    print("Failed to fetch nearby users: \(error)")
                }
                try await Task.sleep(for: .seconds(3))
            }
        }
    }

    func fetchNearbyUsers(
        latitude: Double,
        longitude: Double,
        radiusMeters: Double
    ) async throws -> [NearbyUserDTO] {
        let body: [String: Any] = [
            "user_lat": latitude,
            "user_lon": longitude,
            "radius_meters": radiusMeters
        ]

        return try await post(
            path: "/rest/v1/rpc/get_nearby_users",
            body: body,
            authenticated: true
        )
    }

    func removePresence() async throws {
        try await post(
            path: "/rest/v1/rpc/remove_presence",
            body: [:],
            authenticated: true
        )
    }

    // MARK: - Signals

    func sendSignal(
        to receiverId: String,
        audioMemeId: String? = nil,
        delay: TimeInterval? = nil
    ) async throws -> Signal {
        var body: [String: Any] = [
            "receiver_id": receiverId
        ]

        if let memeId = audioMemeId {
            body["audio_meme_id"] = memeId
        }

        if let delay = delay {
            body["delay_seconds"] = delay
        }

        return try await post(
            path: "/rest/v1/rpc/send_signal",
            body: body,
            authenticated: true
        )
    }

    func respondToSignal(signalId: String, accept: Bool) async throws -> Conversation? {
        let body: [String: Any] = [
            "signal_id": signalId,
            "accept": accept
        ]

        let response: SignalResponse = try await post(
            path: "/rest/v1/rpc/respond_to_signal",
            body: body,
            authenticated: true
        )

        return response.conversation
    }

    func getPendingSignals() async throws -> [Signal] {
        return try await get(
            path: "/rest/v1/signals?status=eq.pending&receiver_id=eq.me&order=sent_at.desc",
            authenticated: true
        )
    }

    func subscribeToSignals(onSignal: @escaping (Signal) -> Void) {
        // Real-time subscription for incoming signals
        let subscribeMessage: [String: Any] = [
            "event": "phx_join",
            "topic": "realtime:public:signals",
            "payload": [:],
            "ref": UUID().uuidString
        ]

        sendWebSocketMessage(subscribeMessage)
    }

    // MARK: - Chat

    func getConversations() async throws -> [Conversation] {
        return try await get(
            path: "/rest/v1/conversations?order=last_message_at.desc",
            authenticated: true
        )
    }

    func getMessages(conversationId: String, limit: Int = 50) async throws -> [Message] {
        return try await get(
            path: "/rest/v1/messages?conversation_id=eq.\(conversationId)&order=sent_at.desc&limit=\(limit)",
            authenticated: true
        )
    }

    func sendMessage(conversationId: String, content: Message.MessageContent) async throws -> Message {
        var body: [String: Any] = [
            "conversation_id": conversationId
        ]

        switch content {
        case .text(let text):
            body["content_type"] = "text"
            body["content_value"] = text
        case .audioMeme(let memeId):
            body["content_type"] = "audio_meme"
            body["content_value"] = memeId
        }

        return try await post(
            path: "/rest/v1/rpc/send_message",
            body: body,
            authenticated: true
        )
    }

    func subscribeToMessages(
        conversationId: String,
        onMessage: @escaping (Message) -> Void
    ) {
        let subscribeMessage: [String: Any] = [
            "event": "phx_join",
            "topic": "realtime:public:messages:conversation_id=eq.\(conversationId)",
            "payload": [:],
            "ref": UUID().uuidString
        ]

        sendWebSocketMessage(subscribeMessage)
    }

    // MARK: - Audio Memes

    func getAudioMemes(category: AudioMeme.Category? = nil) async throws -> [AudioMeme] {
        var path = "/rest/v1/audio_memes?order=name.asc"
        if let category = category {
            path += "&category=eq.\(category.rawValue)"
        }
        return try await get(path: path, authenticated: true)
    }

    // MARK: - Premium

    func activatePriorityVisibility(durationMinutes: Int, venueId: String?) async throws {
        var body: [String: Any] = [
            "duration_minutes": durationMinutes
        ]

        if let venueId = venueId {
            body["venue_id"] = venueId
        }

        try await post(
            path: "/rest/v1/rpc/activate_priority",
            body: body,
            authenticated: true
        )
    }

    func purchaseCredits(amount: Int, receiptData: String) async throws {
        let body: [String: Any] = [
            "amount": amount,
            "receipt_data": receiptData
        ]

        try await post(
            path: "/rest/v1/rpc/purchase_credits",
            body: body,
            authenticated: true
        )
    }

    // MARK: - WebSocket

    private func connectWebSocket() {
        guard webSocket == nil else { return }

        var request = URLRequest(url: SupabaseConfig.url.appendingPathComponent("/realtime/v1/websocket"))
        request.setValue("Bearer \(accessToken ?? "")", forHTTPHeaderField: "Authorization")
        request.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")

        webSocket = session.webSocketTask(with: request)
        webSocket?.resume()
        isConnected = true

        receiveWebSocketMessage()
    }

    private func disconnect() {
        webSocket?.cancel(with: .goingAway, reason: nil)
        webSocket = nil
        isConnected = false
    }

    private func sendWebSocketMessage(_ message: [String: Any]) {
        guard let data = try? JSONSerialization.data(withJSONObject: message),
              let string = String(data: data, encoding: .utf8) else {
            return
        }

        webSocket?.send(.string(string)) { error in
            if let error = error {
                print("WebSocket send error: \(error)")
            }
        }
    }

    private func receiveWebSocketMessage() {
        webSocket?.receive { [weak self] result in
            switch result {
            case .success(let message):
                switch message {
                case .string(let text):
                    self?.handleWebSocketMessage(text)
                case .data(let data):
                    if let text = String(data: data, encoding: .utf8) {
                        self?.handleWebSocketMessage(text)
                    }
                @unknown default:
                    break
                }
                self?.receiveWebSocketMessage()

            case .failure(let error):
                print("WebSocket receive error: \(error)")
                self?.isConnected = false
            }
        }
    }

    private func handleWebSocketMessage(_ text: String) {
        // Handle real-time updates
        guard let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return
        }

        // Parse and dispatch to appropriate handlers
        NotificationCenter.default.post(
            name: .supabaseRealtimeUpdate,
            object: nil,
            userInfo: json
        )
    }

    // MARK: - HTTP Helpers

    private func get<T: Decodable>(
        path: String,
        authenticated: Bool = false
    ) async throws -> T {
        var request = URLRequest(url: SupabaseConfig.url.appendingPathComponent(path))
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")

        if authenticated, let token = accessToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw SupabaseError.requestFailed
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(T.self, from: data)
    }

    @discardableResult
    private func post<T: Decodable>(
        path: String,
        body: [String: Any],
        authenticated: Bool = false
    ) async throws -> T {
        var request = URLRequest(url: SupabaseConfig.url.appendingPathComponent(path))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")

        if authenticated, let token = accessToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw SupabaseError.requestFailed
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(T.self, from: data)
    }

    @discardableResult
    private func post(
        path: String,
        body: [String: Any],
        authenticated: Bool = false
    ) async throws -> Void {
        var request = URLRequest(url: SupabaseConfig.url.appendingPathComponent(path))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")

        if authenticated, let token = accessToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (_, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw SupabaseError.requestFailed
        }
    }
}

// MARK: - DTOs

struct AuthResponse: Codable {
    let accessToken: String
    let user: User

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case user
    }
}

struct UserResponse: Codable {
    let user: User
}

struct SignalResponse: Codable {
    let conversation: Conversation?
}

struct NearbyUserDTO: Codable {
    let id: String
    let name: String
    let age: Int
    let photoUrl: String?
    let bio: String?
    let isPremium: Bool
    let distanceMeters: Double

    enum CodingKeys: String, CodingKey {
        case id, name, age, bio
        case photoUrl = "photo_url"
        case isPremium = "is_premium"
        case distanceMeters = "distance_meters"
    }

    func toNearbyUser() -> NearbyUser {
        let user = User(
            id: id,
            name: name,
            age: age,
            photoURL: photoUrl.flatMap { URL(string: $0) },
            bio: bio,
            isPremium: isPremium
        )

        let proximity: NearbyUser.Proximity
        if distanceMeters < 10 {
            proximity = .veryClose
        } else if distanceMeters < 20 {
            proximity = .close
        } else {
            proximity = .nearby
        }

        return NearbyUser(user: user, proximity: proximity, appearedAt: Date())
    }
}

// MARK: - Errors

enum SupabaseError: Error {
    case requestFailed
    case unauthorized
    case notFound
    case serverError
}

// MARK: - Notifications

extension Notification.Name {
    static let supabaseRealtimeUpdate = Notification.Name("supabaseRealtimeUpdate")
}

// MARK: - Keychain Helper

enum KeychainHelper {
    static func save(key: String, value: String) {
        let data = value.data(using: .utf8)!
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecValueData as String: data
        ]

        SecItemDelete(query as CFDictionary)
        SecItemAdd(query as CFDictionary, nil)
    }

    static func get(key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess,
              let data = result as? Data,
              let value = String(data: data, encoding: .utf8) else {
            return nil
        }

        return value
    }

    static func delete(key: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key
        ]
        SecItemDelete(query as CFDictionary)
    }
}
