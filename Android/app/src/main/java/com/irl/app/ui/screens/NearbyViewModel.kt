package com.irl.app.ui.screens

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.irl.app.data.model.NearbyUser
import com.irl.app.data.repository.PresenceRepository
import com.irl.app.domain.LocationService
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.*
import kotlinx.coroutines.launch
import javax.inject.Inject

data class NearbyUiState(
    val nearbyUsers: List<NearbyUser> = emptyList(),
    val isScanning: Boolean = false,
    val isInitializing: Boolean = true,
    val locationPermissionGranted: Boolean = false,
    val error: String? = null
)

@HiltViewModel
class NearbyViewModel @Inject constructor(
    private val locationService: LocationService,
    private val presenceRepository: PresenceRepository
) : ViewModel() {

    private val _uiState = MutableStateFlow(NearbyUiState())
    val uiState: StateFlow<NearbyUiState> = _uiState.asStateFlow()

    private val sentSignalUserIds = mutableSetOf<String>()

    init {
        observeLocationPermission()
        observeNearbyUsers()
    }

    private fun observeLocationPermission() {
        viewModelScope.launch {
            locationService.permissionState.collect { isGranted ->
                _uiState.update { it.copy(locationPermissionGranted = isGranted) }
                if (isGranted) {
                    startScanning()
                }
            }
        }
    }

    private fun observeNearbyUsers() {
        viewModelScope.launch {
            presenceRepository.nearbyUsers
                .map { users -> users.filter { it.id !in sentSignalUserIds } }
                .collect { users ->
                    _uiState.update {
                        it.copy(
                            nearbyUsers = users,
                            isInitializing = false
                        )
                    }
                }
        }
    }

    fun requestLocationPermission() {
        locationService.requestPermission()
    }

    fun startScanning() {
        viewModelScope.launch {
            _uiState.update { it.copy(isScanning = true) }
            presenceRepository.startScanning()
        }
    }

    fun stopScanning() {
        viewModelScope.launch {
            _uiState.update { it.copy(isScanning = false) }
            presenceRepository.stopScanning()
        }
    }

    fun markUserAsSignaled(userId: String) {
        sentSignalUserIds.add(userId)
        _uiState.update {
            it.copy(
                nearbyUsers = it.nearbyUsers.filter { user -> user.id != userId }
            )
        }
    }

    override fun onCleared() {
        super.onCleared()
        stopScanning()
    }
}
