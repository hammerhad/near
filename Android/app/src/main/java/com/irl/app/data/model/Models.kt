package com.irl.app.data.model

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import java.util.UUID

@Serializable
data class User(
    val id: String = UUID.randomUUID().toString(),
    val name: String,
    val age: Int,
    @SerialName("photo_url") val photoUrl: String? = null,
    val bio: String? = null,
    @SerialName("is_premium") val isPremium: Boolean = false
)

@Serializable
data class NearbyUser(
    val user: User,
    val proximity: Proximity,
    val appearedAt: Long = System.currentTimeMillis()
) {
    val id: String get() = user.id
}

@Serializable
enum class Proximity {
    @SerialName("very_close") VERY_CLOSE,
    @SerialName("close") CLOSE,
    @SerialName("nearby") NEARBY;

    val label: String
        get() = when (this) {
            VERY_CLOSE -> "Right here"
            CLOSE -> "Very close"
            NEARBY -> "Nearby"
        }

    val opacity: Float
        get() = when (this) {
            VERY_CLOSE -> 1f
            CLOSE -> 0.85f
            NEARBY -> 0.7f
        }

    companion object {
        fun fromDistance(meters: Double): Proximity = when {
            meters < 10 -> VERY_CLOSE
            meters < 20 -> CLOSE
            else -> NEARBY
        }
    }
}

@Serializable
data class Signal(
    val id: String = UUID.randomUUID().toString(),
    @SerialName("sender_id") val senderId: String,
    @SerialName("receiver_id") val receiverId: String,
    @SerialName("audio_meme_id") val audioMemeId: String? = null,
    @SerialName("sent_at") val sentAt: Long = System.currentTimeMillis(),
    @SerialName("expires_at") val expiresAt: Long,
    val status: SignalStatus = SignalStatus.PENDING
) {
    val isExpired: Boolean get() = System.currentTimeMillis() > expiresAt
}

@Serializable
enum class SignalStatus {
    @SerialName("pending") PENDING,
    @SerialName("accepted") ACCEPTED,
    @SerialName("ignored") IGNORED,
    @SerialName("expired") EXPIRED
}

@Serializable
data class Conversation(
    val id: String = UUID.randomUUID().toString(),
    val participants: List<String>,
    @SerialName("created_at") val createdAt: Long = System.currentTimeMillis(),
    @SerialName("last_message_at") val lastMessageAt: Long? = null
) {
    fun otherParticipant(excludingUserId: String): String? =
        participants.firstOrNull { it != excludingUserId }
}

@Serializable
data class Message(
    val id: String = UUID.randomUUID().toString(),
    @SerialName("conversation_id") val conversationId: String,
    @SerialName("sender_id") val senderId: String,
    val content: MessageContent,
    @SerialName("sent_at") val sentAt: Long = System.currentTimeMillis()
)

@Serializable
sealed class MessageContent {
    @Serializable
    @SerialName("text")
    data class Text(val value: String) : MessageContent()

    @Serializable
    @SerialName("audio_meme")
    data class AudioMeme(val memeId: String) : MessageContent()
}

@Serializable
data class AudioMeme(
    val id: String,
    val name: String,
    val category: AudioMemeCategory,
    @SerialName("audio_url") val audioUrl: String,
    val duration: Float,
    val waveform: List<Float>? = null
)

@Serializable
enum class AudioMemeCategory {
    @SerialName("answer") ANSWER,
    @SerialName("deflect") DEFLECT,
    @SerialName("playful") PLAYFUL,
    @SerialName("dramatic") DRAMATIC;

    val displayName: String
        get() = name.lowercase().replaceFirstChar { it.uppercase() }

    val emoji: String
        get() = when (this) {
            ANSWER -> "💬"
            DEFLECT -> "🙈"
            PLAYFUL -> "😏"
            DRAMATIC -> "🎭"
        }
}

// DTOs for Supabase responses
@Serializable
data class NearbyUserDTO(
    val id: String,
    val name: String,
    val age: Int,
    @SerialName("photo_url") val photoUrl: String?,
    val bio: String?,
    @SerialName("is_premium") val isPremium: Boolean,
    @SerialName("distance_meters") val distanceMeters: Double
) {
    fun toNearbyUser(): NearbyUser {
        val user = User(
            id = id,
            name = name,
            age = age,
            photoUrl = photoUrl,
            bio = bio,
            isPremium = isPremium
        )
        return NearbyUser(
            user = user,
            proximity = Proximity.fromDistance(distanceMeters)
        )
    }
}
