package com.irl.app.domain

import android.Manifest
import android.annotation.SuppressLint
import android.content.Context
import android.content.pm.PackageManager
import android.location.Location
import android.os.Looper
import androidx.core.content.ContextCompat
import com.google.android.gms.location.*
import dagger.hilt.android.qualifiers.ApplicationContext
import kotlinx.coroutines.channels.awaitClose
import kotlinx.coroutines.flow.*
import javax.inject.Inject
import javax.inject.Singleton

@Singleton
class LocationService @Inject constructor(
    @ApplicationContext private val context: Context
) {
    private val fusedLocationClient: FusedLocationProviderClient =
        LocationServices.getFusedLocationProviderClient(context)

    private val _currentLocation = MutableStateFlow<Location?>(null)
    val currentLocation: StateFlow<Location?> = _currentLocation.asStateFlow()

    private val _permissionState = MutableStateFlow(checkPermission())
    val permissionState: StateFlow<Boolean> = _permissionState.asStateFlow()

    private val _isUpdating = MutableStateFlow(false)
    val isUpdating: StateFlow<Boolean> = _isUpdating.asStateFlow()

    private var locationCallback: LocationCallback? = null

    private val locationRequest = LocationRequest.Builder(
        Priority.PRIORITY_HIGH_ACCURACY,
        5000 // 5 second interval
    ).apply {
        setMinUpdateIntervalMillis(3000)
        setMinUpdateDistanceMeters(5f)
        setWaitForAccurateLocation(true)
    }.build()

    fun checkPermission(): Boolean {
        return ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.ACCESS_FINE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
    }

    fun updatePermissionState(granted: Boolean) {
        _permissionState.value = granted
    }

    fun requestPermission() {
        // This will be handled by the Activity
        // Just a marker to trigger permission request
    }

    @SuppressLint("MissingPermission")
    fun startUpdates() {
        if (!checkPermission()) return
        if (_isUpdating.value) return

        locationCallback = object : LocationCallback() {
            override fun onLocationResult(result: LocationResult) {
                result.lastLocation?.let { location ->
                    // Filter out inaccurate locations
                    if (location.accuracy <= 20) {
                        _currentLocation.value = location
                    }
                }
            }

            override fun onLocationAvailability(availability: LocationAvailability) {
                // Handle location availability changes if needed
            }
        }

        fusedLocationClient.requestLocationUpdates(
            locationRequest,
            locationCallback!!,
            Looper.getMainLooper()
        )

        _isUpdating.value = true
    }

    fun stopUpdates() {
        locationCallback?.let {
            fusedLocationClient.removeLocationUpdates(it)
        }
        locationCallback = null
        _isUpdating.value = false
    }

    @SuppressLint("MissingPermission")
    suspend fun getLastKnownLocation(): Location? {
        if (!checkPermission()) return null

        return try {
            val task = fusedLocationClient.lastLocation
            // This is simplified - in production use suspendCancellableCoroutine
            null
        } catch (e: Exception) {
            null
        }
    }
}
