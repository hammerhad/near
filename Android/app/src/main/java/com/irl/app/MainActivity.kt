package com.irl.app

import android.Manifest
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.*
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.hilt.navigation.compose.hiltViewModel
import androidx.navigation.NavHostController
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.rememberNavController
import com.irl.app.domain.LocationService
import com.irl.app.ui.screens.*
import com.irl.app.ui.theme.IRLColors
import com.irl.app.ui.theme.IRLTheme
import dagger.hilt.android.AndroidEntryPoint
import javax.inject.Inject

@AndroidEntryPoint
class MainActivity : ComponentActivity() {

    @Inject
    lateinit var locationService: LocationService

    private val locationPermissionRequest = registerForActivityResult(
        ActivityResultContracts.RequestMultiplePermissions()
    ) { permissions ->
        val granted = permissions[Manifest.permission.ACCESS_FINE_LOCATION] == true ||
                permissions[Manifest.permission.ACCESS_COARSE_LOCATION] == true
        locationService.updatePermissionState(granted)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()

        setContent {
            IRLTheme {
                IRLApp(
                    onRequestLocationPermission = ::requestLocationPermission
                )
            }
        }
    }

    private fun requestLocationPermission() {
        locationPermissionRequest.launch(
            arrayOf(
                Manifest.permission.ACCESS_FINE_LOCATION,
                Manifest.permission.ACCESS_COARSE_LOCATION
            )
        )
    }
}

@Composable
fun IRLApp(
    onRequestLocationPermission: () -> Unit,
    navController: NavHostController = rememberNavController()
) {
    var isAuthenticated by remember { mutableStateOf(false) }

    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(IRLColors.Background)
    ) {
        if (!isAuthenticated) {
            OnboardingScreen(
                onSignedIn = { isAuthenticated = true }
            )
        } else {
            MainScreen(
                navController = navController,
                onRequestLocationPermission = onRequestLocationPermission
            )
        }
    }
}

@Composable
fun MainScreen(
    navController: NavHostController,
    onRequestLocationPermission: () -> Unit
) {
    var selectedTab by remember { mutableStateOf(0) }

    Scaffold(
        modifier = Modifier.fillMaxSize(),
        containerColor = IRLColors.Background,
        bottomBar = {
            IRLBottomBar(
                selectedTab = selectedTab,
                onTabSelected = { selectedTab = it }
            )
        }
    ) { paddingValues ->
        Box(
            modifier = Modifier
                .fillMaxSize()
                .padding(paddingValues)
        ) {
            when (selectedTab) {
                0 -> NearbyScreen(
                    onUserTap = { user ->
                        // Navigate to signal options
                    }
                )
                1 -> MessagesScreen()
                2 -> ProfileScreen()
            }
        }
    }
}

@Composable
private fun IRLBottomBar(
    selectedTab: Int,
    onTabSelected: (Int) -> Unit
) {
    NavigationBar(
        containerColor = IRLColors.Surface,
        contentColor = IRLColors.TextPrimary
    ) {
        NavigationBarItem(
            selected = selectedTab == 0,
            onClick = { onTabSelected(0) },
            icon = {
                Icon(
                    painter = androidx.compose.ui.res.painterResource(R.drawable.ic_location),
                    contentDescription = "Nearby"
                )
            },
            label = { Text("Nearby") },
            colors = NavigationBarItemDefaults.colors(
                selectedIconColor = IRLColors.TextPrimary,
                unselectedIconColor = IRLColors.TextTertiary,
                selectedTextColor = IRLColors.TextPrimary,
                unselectedTextColor = IRLColors.TextTertiary,
                indicatorColor = IRLColors.SurfaceElevated
            )
        )
        NavigationBarItem(
            selected = selectedTab == 1,
            onClick = { onTabSelected(1) },
            icon = {
                Icon(
                    painter = androidx.compose.ui.res.painterResource(R.drawable.ic_message),
                    contentDescription = "Messages"
                )
            },
            label = { Text("Messages") },
            colors = NavigationBarItemDefaults.colors(
                selectedIconColor = IRLColors.TextPrimary,
                unselectedIconColor = IRLColors.TextTertiary,
                selectedTextColor = IRLColors.TextPrimary,
                unselectedTextColor = IRLColors.TextTertiary,
                indicatorColor = IRLColors.SurfaceElevated
            )
        )
        NavigationBarItem(
            selected = selectedTab == 2,
            onClick = { onTabSelected(2) },
            icon = {
                Icon(
                    painter = androidx.compose.ui.res.painterResource(R.drawable.ic_person),
                    contentDescription = "Profile"
                )
            },
            label = { Text("Profile") },
            colors = NavigationBarItemDefaults.colors(
                selectedIconColor = IRLColors.TextPrimary,
                unselectedIconColor = IRLColors.TextTertiary,
                selectedTextColor = IRLColors.TextPrimary,
                unselectedTextColor = IRLColors.TextTertiary,
                indicatorColor = IRLColors.SurfaceElevated
            )
        )
    }
}

// Placeholder screens
@Composable
fun OnboardingScreen(onSignedIn: () -> Unit) {
    // Implement onboarding
}

@Composable
fun MessagesScreen() {
    // Implement messages
}

@Composable
fun ProfileScreen() {
    // Implement profile
}
