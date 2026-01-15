import Foundation

struct User: Identifiable, Codable, Hashable {
    let id: String
    var name: String
    var age: Int
    var photoURL: URL?
    var bio: String?
    var isPremium: Bool

    // Location is ephemeral - not stored in user model
    // Only exists in real-time presence

    init(
        id: String,
        name: String,
        age: Int,
        photoURL: URL? = nil,
        bio: String? = nil,
        isPremium: Bool = false
    ) {
        self.id = id
        self.name = name
        self.age = age
        self.photoURL = photoURL
        self.bio = bio
        self.isPremium = isPremium
    }
}

// MARK: - Nearby User (Ephemeral)

struct NearbyUser: Identifiable, Hashable {
    let user: User
    let proximity: Proximity
    let appearedAt: Date

    var id: String { user.id }

    enum Proximity: Int, CaseIterable {
        case veryClose = 0    // < 10m
        case close = 1        // 10-20m
        case nearby = 2       // 20-25m

        var label: String {
            switch self {
            case .veryClose: return "Right here"
            case .close: return "Very close"
            case .nearby: return "Nearby"
            }
        }

        var opacity: Double {
            switch self {
            case .veryClose: return 1.0
            case .close: return 0.85
            case .nearby: return 0.7
            }
        }
    }
}

// MARK: - Signal

struct Signal: Identifiable, Codable, Hashable {
    let id: String
    let senderId: String
    let receiverId: String
    let audioMemeId: String?
    let sentAt: Date
    let expiresAt: Date
    var status: Status

    enum Status: String, Codable {
        case pending
        case accepted
        case ignored
        case expired
    }

    var isExpired: Bool {
        Date() > expiresAt
    }
}

// MARK: - Conversation

struct Conversation: Identifiable, Codable, Hashable {
    let id: String
    let participants: [String]
    let createdAt: Date
    var lastMessageAt: Date?

    func otherParticipant(excluding userId: String) -> String? {
        participants.first { $0 != userId }
    }
}

// MARK: - Message

struct Message: Identifiable, Codable, Hashable {
    let id: String
    let conversationId: String
    let senderId: String
    let content: MessageContent
    let sentAt: Date

    enum MessageContent: Codable, Hashable {
        case text(String)
        case audioMeme(String) // meme ID

        enum CodingKeys: String, CodingKey {
            case type, value
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            let type = try container.decode(String.self, forKey: .type)
            let value = try container.decode(String.self, forKey: .value)

            switch type {
            case "text": self = .text(value)
            case "audio_meme": self = .audioMeme(value)
            default: self = .text(value)
            }
        }

        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            switch self {
            case .text(let text):
                try container.encode("text", forKey: .type)
                try container.encode(text, forKey: .value)
            case .audioMeme(let id):
                try container.encode("audio_meme", forKey: .type)
                try container.encode(id, forKey: .value)
            }
        }
    }
}

// MARK: - Audio Meme

struct AudioMeme: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let category: Category
    let audioURL: URL
    let duration: TimeInterval
    let waveform: [Float]? // Pre-computed waveform data

    enum Category: String, Codable, CaseIterable {
        case answer
        case deflect
        case playful
        case dramatic

        var displayName: String {
            rawValue.capitalized
        }

        var emoji: String {
            switch self {
            case .answer: return "💬"
            case .deflect: return "🙈"
            case .playful: return "😏"
            case .dramatic: return "🎭"
            }
        }
    }
}
