package com.irl.app.ui.screens

import androidx.compose.animation.*
import androidx.compose.animation.core.*
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.scale
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.hilt.navigation.compose.hiltViewModel
import coil.compose.AsyncImage
import com.irl.app.R
import com.irl.app.data.model.NearbyUser
import com.irl.app.data.model.Proximity
import com.irl.app.data.model.User
import com.irl.app.ui.theme.IRLColors
import kotlinx.coroutines.delay

@Composable
fun NearbyScreen(
    onUserTap: (User) -> Unit,
    modifier: Modifier = Modifier,
    viewModel: NearbyViewModel = hiltViewModel()
) {
    val uiState by viewModel.uiState.collectAsState()

    Box(
        modifier = modifier
            .fillMaxSize()
            .background(IRLColors.Background)
    ) {
        when {
            !uiState.locationPermissionGranted -> {
                LocationPermissionContent(
                    onRequestPermission = viewModel::requestLocationPermission
                )
            }
            uiState.isInitializing -> {
                InitializingContent()
            }
            uiState.nearbyUsers.isEmpty() -> {
                EmptyNearbyContent()
            }
            else -> {
                NearbyListContent(
                    users = uiState.nearbyUsers,
                    onUserTap = onUserTap
                )
            }
        }

        // Header overlay
        NearbyHeader(
            count = uiState.nearbyUsers.size,
            isScanning = uiState.isScanning,
            modifier = Modifier.align(Alignment.TopStart)
        )
    }
}

@Composable
private fun NearbyHeader(
    count: Int,
    isScanning: Boolean,
    modifier: Modifier = Modifier
) {
    var pulseAlpha by remember { mutableFloatStateOf(0.5f) }

    LaunchedEffect(isScanning) {
        if (isScanning) {
            while (true) {
                pulseAlpha = 1f
                delay(750)
                pulseAlpha = 0.5f
                delay(750)
            }
        }
    }

    Column(
        modifier = modifier
            .fillMaxWidth()
            .background(
                Brush.verticalGradient(
                    colors = listOf(
                        IRLColors.Background,
                        IRLColors.Background.copy(alpha = 0f)
                    )
                )
            )
            .padding(horizontal = 24.dp, vertical = 16.dp)
    ) {
        Row(
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            Text(
                text = "Nearby",
                style = MaterialTheme.typography.displayLarge,
                color = IRLColors.TextPrimary
            )

            if (isScanning) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(4.dp)
                ) {
                    Box(
                        modifier = Modifier
                            .size(6.dp)
                            .clip(CircleShape)
                            .background(IRLColors.Success)
                            .alpha(pulseAlpha)
                    )
                    Text(
                        text = "Live",
                        style = MaterialTheme.typography.labelSmall,
                        color = IRLColors.TextSecondary
                    )
                }
            }
        }

        Text(
            text = when (count) {
                0 -> "No one around"
                1 -> "1 person nearby"
                else -> "$count people nearby"
            },
            style = MaterialTheme.typography.bodyMedium,
            color = IRLColors.TextSecondary
        )
    }
}

@Composable
private fun NearbyListContent(
    users: List<NearbyUser>,
    onUserTap: (User) -> Unit
) {
    LazyColumn(
        contentPadding = PaddingValues(
            top = 120.dp,
            bottom = 100.dp,
            start = 16.dp,
            end = 16.dp
        ),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        items(
            items = users,
            key = { it.id }
        ) { nearbyUser ->
            NearbyUserCard(
                nearbyUser = nearbyUser,
                onClick = { onUserTap(nearbyUser.user) },
                modifier = Modifier.animateItem()
            )
        }
    }
}

@Composable
private fun NearbyUserCard(
    nearbyUser: NearbyUser,
    onClick: () -> Unit,
    modifier: Modifier = Modifier
) {
    var hasAppeared by remember { mutableStateOf(false) }
    val scale by animateFloatAsState(
        targetValue = if (hasAppeared) 1f else 0.95f,
        animationSpec = spring(dampingRatio = 0.7f),
        label = "scale"
    )
    val alpha by animateFloatAsState(
        targetValue = if (hasAppeared) nearbyUser.proximity.opacity else 0f,
        animationSpec = tween(300),
        label = "alpha"
    )

    LaunchedEffect(Unit) {
        delay((0..200).random().toLong())
        hasAppeared = true
    }

    Surface(
        modifier = modifier
            .fillMaxWidth()
            .scale(scale)
            .alpha(alpha)
            .clickable(
                interactionSource = remember { MutableInteractionSource() },
                indication = null,
                onClick = onClick
            ),
        shape = RoundedCornerShape(16.dp),
        color = IRLColors.Surface,
        border = null
    ) {
        Row(
            modifier = Modifier.padding(16.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(16.dp)
        ) {
            // Avatar
            Avatar(
                url = nearbyUser.user.photoUrl,
                size = 64.dp,
                isPremium = nearbyUser.user.isPremium
            )

            // Info
            Column(
                modifier = Modifier.weight(1f),
                verticalArrangement = Arrangement.spacedBy(4.dp)
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    Text(
                        text = nearbyUser.user.name,
                        style = MaterialTheme.typography.headlineMedium,
                        color = IRLColors.TextPrimary
                    )
                    Text(
                        text = nearbyUser.user.age.toString(),
                        style = MaterialTheme.typography.bodyMedium,
                        color = IRLColors.TextSecondary
                    )
                }

                ProximityIndicator(proximity = nearbyUser.proximity)
            }

            // Chevron
            Icon(
                painter = painterResource(R.drawable.ic_chevron_right),
                contentDescription = null,
                modifier = Modifier.size(14.dp),
                tint = IRLColors.TextTertiary
            )
        }
    }
}

@Composable
private fun Avatar(
    url: String?,
    size: androidx.compose.ui.unit.Dp,
    isPremium: Boolean,
    modifier: Modifier = Modifier
) {
    Box(modifier = modifier) {
        if (url != null) {
            AsyncImage(
                model = url,
                contentDescription = "Profile photo",
                modifier = Modifier
                    .size(size)
                    .clip(CircleShape),
                contentScale = ContentScale.Crop
            )
        } else {
            Box(
                modifier = Modifier
                    .size(size)
                    .clip(CircleShape)
                    .background(IRLColors.SurfaceElevated),
                contentAlignment = Alignment.Center
            ) {
                Icon(
                    painter = painterResource(R.drawable.ic_person),
                    contentDescription = null,
                    modifier = Modifier.size(size * 0.4f),
                    tint = IRLColors.TextTertiary
                )
            }
        }

        if (isPremium) {
            Box(
                modifier = Modifier
                    .matchParentSize()
                    .clip(CircleShape)
                    .background(
                        Brush.linearGradient(
                            colors = listOf(
                                IRLColors.Premium,
                                IRLColors.Premium.copy(alpha = 0.5f)
                            )
                        ),
                        shape = CircleShape
                    )
                    .padding(2.dp)
                    .background(Color.Transparent)
            )
        }
    }
}

@Composable
private fun ProximityIndicator(
    proximity: Proximity,
    modifier: Modifier = Modifier
) {
    Row(
        modifier = modifier,
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(8.dp)
    ) {
        // Dots
        Row(horizontalArrangement = Arrangement.spacedBy(3.dp)) {
            repeat(3) { index ->
                val isActive = index <= (2 - proximity.ordinal)
                Box(
                    modifier = Modifier
                        .size(6.dp)
                        .clip(CircleShape)
                        .background(
                            if (isActive) IRLColors.Accent
                            else IRLColors.TextTertiary.copy(alpha = 0.3f)
                        )
                )
            }
        }

        Text(
            text = proximity.label,
            style = MaterialTheme.typography.labelSmall,
            color = IRLColors.TextSecondary
        )
    }
}

@Composable
private fun EmptyNearbyContent() {
    var hasAppeared by remember { mutableStateOf(false) }
    val scale by animateFloatAsState(
        targetValue = if (hasAppeared) 1f else 0.9f,
        animationSpec = spring(dampingRatio = 0.7f),
        label = "scale"
    )
    val alpha by animateFloatAsState(
        targetValue = if (hasAppeared) 1f else 0f,
        animationSpec = tween(300),
        label = "alpha"
    )

    LaunchedEffect(Unit) {
        delay(100)
        hasAppeared = true
    }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(48.dp)
            .scale(scale)
            .alpha(alpha),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center
    ) {
        // Icon
        Box(contentAlignment = Alignment.Center) {
            // Glow
            Box(
                modifier = Modifier
                    .size(200.dp)
                    .background(
                        IRLColors.Accent.copy(alpha = 0.05f),
                        CircleShape
                    )
            )

            Box(
                modifier = Modifier
                    .size(100.dp)
                    .background(IRLColors.Surface, CircleShape),
                contentAlignment = Alignment.Center
            ) {
                Icon(
                    painter = painterResource(R.drawable.ic_location_off),
                    contentDescription = null,
                    modifier = Modifier.size(40.dp),
                    tint = IRLColors.TextTertiary
                )
            }
        }

        Spacer(modifier = Modifier.height(32.dp))

        Text(
            text = "No one close right now",
            style = MaterialTheme.typography.headlineLarge,
            color = IRLColors.TextPrimary,
            textAlign = TextAlign.Center
        )

        Spacer(modifier = Modifier.height(8.dp))

        Text(
            text = "People will appear when they're\nwithin 25 meters of you",
            style = MaterialTheme.typography.bodyLarge,
            color = IRLColors.TextTertiary,
            textAlign = TextAlign.Center
        )
    }
}

@Composable
private fun LocationPermissionContent(
    onRequestPermission: () -> Unit
) {
    var hasAppeared by remember { mutableStateOf(false) }

    LaunchedEffect(Unit) {
        delay(100)
        hasAppeared = true
    }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(48.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center
    ) {
        AnimatedVisibility(
            visible = hasAppeared,
            enter = fadeIn() + scaleIn(initialScale = 0.8f)
        ) {
            Column(
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                // Icon
                Box(
                    modifier = Modifier
                        .size(100.dp)
                        .background(IRLColors.Surface, CircleShape),
                    contentAlignment = Alignment.Center
                ) {
                    Icon(
                        painter = painterResource(R.drawable.ic_location),
                        contentDescription = null,
                        modifier = Modifier.size(40.dp),
                        tint = IRLColors.Accent
                    )
                }

                Spacer(modifier = Modifier.height(32.dp))

                Text(
                    text = "Enable location",
                    style = MaterialTheme.typography.displaySmall,
                    color = IRLColors.TextPrimary,
                    textAlign = TextAlign.Center
                )

                Spacer(modifier = Modifier.height(8.dp))

                Text(
                    text = "IRL needs your location to show you\nwho's nearby. We never track you\nwhen the app is closed.",
                    style = MaterialTheme.typography.bodyLarge,
                    color = IRLColors.TextSecondary,
                    textAlign = TextAlign.Center
                )

                Spacer(modifier = Modifier.height(48.dp))

                Button(
                    onClick = onRequestPermission,
                    modifier = Modifier.fillMaxWidth(),
                    colors = ButtonDefaults.buttonColors(
                        containerColor = IRLColors.Accent,
                        contentColor = IRLColors.Background
                    ),
                    shape = RoundedCornerShape(12.dp)
                ) {
                    Row(
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Icon(
                            painter = painterResource(R.drawable.ic_location),
                            contentDescription = null,
                            modifier = Modifier.size(16.dp)
                        )
                        Text(
                            text = "Enable Location",
                            style = MaterialTheme.typography.headlineMedium
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun InitializingContent() {
    val infiniteTransition = rememberInfiniteTransition(label = "loader")
    val rotation by infiniteTransition.animateFloat(
        initialValue = 0f,
        targetValue = 360f,
        animationSpec = infiniteRepeatable(
            animation = tween(1000, easing = LinearEasing),
            repeatMode = RepeatMode.Restart
        ),
        label = "rotation"
    )

    Column(
        modifier = Modifier.fillMaxSize(),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center
    ) {
        Box(
            modifier = Modifier.size(60.dp),
            contentAlignment = Alignment.Center
        ) {
            // Outer ring
            CircularProgressIndicator(
                modifier = Modifier.size(60.dp),
                strokeWidth = 2.dp,
                color = IRLColors.TextTertiary.copy(alpha = 0.2f),
                progress = { 1f }
            )

            // Animated arc
            CircularProgressIndicator(
                modifier = Modifier.size(60.dp),
                strokeWidth = 2.dp,
                color = IRLColors.Accent,
                progress = { 0.3f }
            )

            // Center dot
            Box(
                modifier = Modifier
                    .size(8.dp)
                    .background(IRLColors.Accent, CircleShape)
            )
        }

        Spacer(modifier = Modifier.height(16.dp))

        Text(
            text = "Scanning nearby...",
            style = MaterialTheme.typography.bodyMedium,
            color = IRLColors.TextSecondary
        )
    }
}
