package com.irl.app.data.repository

import android.location.Location
import com.irl.app.data.model.NearbyUser
import com.irl.app.data.model.NearbyUserDTO
import com.irl.app.domain.LocationService
import com.irl.app.domain.SupabaseService
import kotlinx.coroutines.*
import kotlinx.coroutines.flow.*
import javax.inject.Inject
import javax.inject.Singleton

@Singleton
class PresenceRepository @Inject constructor(
    private val locationService: LocationService,
    private val supabaseService: SupabaseService
) {
    private val scope = CoroutineScope(Dispatchers.IO + SupervisorJob())

    private val _nearbyUsers = MutableStateFlow<List<NearbyUser>>(emptyList())
    val nearbyUsers: StateFlow<List<NearbyUser>> = _nearbyUsers.asStateFlow()

    private var scanningJob: Job? = null
    private var presenceUpdateJob: Job? = null

    fun startScanning() {
        if (scanningJob?.isActive == true) return

        // Start location updates
        locationService.startUpdates()

        // Update presence every 5 seconds
        presenceUpdateJob = scope.launch {
            while (isActive) {
                updatePresence()
                delay(5000)
            }
        }

        // Fetch nearby users every 3 seconds
        scanningJob = scope.launch {
            while (isActive) {
                fetchNearbyUsers()
                delay(3000)
            }
        }
    }

    fun stopScanning() {
        scanningJob?.cancel()
        scanningJob = null
        presenceUpdateJob?.cancel()
        presenceUpdateJob = null
        locationService.stopUpdates()

        scope.launch {
            try {
                supabaseService.removePresence()
            } catch (e: Exception) {
                // Ignore cleanup errors
            }
        }

        _nearbyUsers.value = emptyList()
    }

    private suspend fun updatePresence() {
        val location = locationService.currentLocation.value ?: return

        if (location.accuracy > 20) return // Skip inaccurate locations

        try {
            supabaseService.updatePresence(
                latitude = location.latitude,
                longitude = location.longitude
            )
        } catch (e: Exception) {
            // Handle error silently
        }
    }

    private suspend fun fetchNearbyUsers() {
        val location = locationService.currentLocation.value ?: return

        try {
            val users = supabaseService.getNearbyUsers(
                latitude = location.latitude,
                longitude = location.longitude,
                radiusMeters = 25.0
            )

            updateNearbyUsers(users.map { it.toNearbyUser() })
        } catch (e: Exception) {
            // Handle error silently
        }
    }

    private fun updateNearbyUsers(newUsers: List<NearbyUser>) {
        val current = _nearbyUsers.value
        val currentIds = current.map { it.id }.toSet()
        val newIds = newUsers.map { it.id }.toSet()

        // Preserve appearance times for existing users
        val updated = newUsers.map { newUser ->
            val existing = current.find { it.id == newUser.id }
            if (existing != null) {
                newUser.copy(appearedAt = existing.appearedAt)
            } else {
                newUser
            }
        }

        // Sort by proximity then appearance time
        val sorted = updated.sortedWith(
            compareBy<NearbyUser> { it.proximity.ordinal }
                .thenBy { it.appearedAt }
        )

        _nearbyUsers.value = sorted
    }
}
