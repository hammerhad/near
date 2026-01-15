package com.irl.app.domain

import com.irl.app.BuildConfig
import com.irl.app.data.model.*
import io.github.jan.supabase.SupabaseClient
import io.github.jan.supabase.createSupabaseClient
import io.github.jan.supabase.gotrue.Auth
import io.github.jan.supabase.gotrue.auth
import io.github.jan.supabase.gotrue.providers.builtin.IDToken
import io.github.jan.supabase.postgrest.Postgrest
import io.github.jan.supabase.postgrest.postgrest
import io.github.jan.supabase.postgrest.rpc
import io.github.jan.supabase.realtime.Realtime
import io.github.jan.supabase.realtime.realtime
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.put
import javax.inject.Inject
import javax.inject.Singleton

@Singleton
class SupabaseService @Inject constructor() {

    private val client: SupabaseClient = createSupabaseClient(
        supabaseUrl = BuildConfig.SUPABASE_URL,
        supabaseKey = BuildConfig.SUPABASE_ANON_KEY
    ) {
        install(Auth)
        install(Postgrest)
        install(Realtime)
    }

    val auth get() = client.auth
    val postgrest get() = client.postgrest
    val realtime get() = client.realtime

    // Authentication

    suspend fun signInWithGoogle(idToken: String, nonce: String): User {
        val result = auth.signInWith(IDToken) {
            this.idToken = idToken
            this.provider = io.github.jan.supabase.gotrue.providers.Google
            this.nonce = nonce
        }

        // Fetch user profile
        return getCurrentUser() ?: throw Exception("Failed to get user after sign in")
    }

    suspend fun signOut() {
        auth.signOut()
    }

    suspend fun getCurrentUser(): User? {
        val session = auth.currentSessionOrNull() ?: return null
        val userId = session.user?.id ?: return null

        return try {
            postgrest.from("users")
                .select()
                .eq("auth_id", userId)
                .decodeSingleOrNull<User>()
        } catch (e: Exception) {
            null
        }
    }

    // Presence

    suspend fun updatePresence(latitude: Double, longitude: Double) {
        postgrest.rpc(
            "update_presence",
            buildJsonObject {
                put("user_lat", latitude)
                put("user_lon", longitude)
            }
        )
    }

    suspend fun removePresence() {
        postgrest.rpc("remove_presence")
    }

    suspend fun getNearbyUsers(
        latitude: Double,
        longitude: Double,
        radiusMeters: Double = 25.0
    ): List<NearbyUserDTO> {
        return postgrest.rpc(
            "get_nearby_users",
            buildJsonObject {
                put("user_lat", latitude)
                put("user_lon", longitude)
                put("radius_meters", radiusMeters)
            }
        ).decodeList()
    }

    // Signals

    suspend fun sendSignal(
        receiverId: String,
        audioMemeId: String? = null,
        delaySeconds: Int = 0
    ): Signal {
        return postgrest.rpc(
            "send_signal",
            buildJsonObject {
                put("receiver_id", receiverId)
                audioMemeId?.let { put("audio_meme_id", it) }
                if (delaySeconds > 0) put("delay_seconds", delaySeconds)
            }
        ).decodeSingle()
    }

    suspend fun respondToSignal(signalId: String, accept: Boolean): Conversation? {
        val result = postgrest.rpc(
            "respond_to_signal",
            buildJsonObject {
                put("signal_id", signalId)
                put("accept", accept)
            }
        )
        // Parse response to get conversation if accepted
        return null // Simplified
    }

    suspend fun getPendingSignals(): List<Signal> {
        return postgrest.from("signals")
            .select()
            .eq("status", "pending")
            .decodeList()
    }

    // Chat

    suspend fun getConversations(): List<Conversation> {
        return postgrest.from("conversations")
            .select()
            .decodeList()
    }

    suspend fun getMessages(conversationId: String, limit: Int = 50): List<Message> {
        return postgrest.from("messages")
            .select()
            .eq("conversation_id", conversationId)
            .order("sent_at", io.github.jan.supabase.postgrest.query.Order.DESCENDING)
            .limit(limit.toLong())
            .decodeList()
    }

    suspend fun sendMessage(conversationId: String, contentType: String, contentValue: String): Message {
        return postgrest.rpc(
            "send_message",
            buildJsonObject {
                put("p_conversation_id", conversationId)
                put("p_content_type", contentType)
                put("p_content_value", contentValue)
            }
        ).decodeSingle()
    }

    // Audio Memes

    suspend fun getAudioMemes(category: String? = null): List<AudioMeme> {
        var query = postgrest.from("audio_memes").select()

        if (category != null) {
            query = query.eq("category", category)
        }

        return query.decodeList()
    }

    // Premium

    suspend fun activatePriority(durationMinutes: Int, venueId: String? = null) {
        postgrest.rpc(
            "activate_priority",
            buildJsonObject {
                put("duration_minutes", durationMinutes)
                venueId?.let { put("venue_id", it) }
            }
        )
    }
}
