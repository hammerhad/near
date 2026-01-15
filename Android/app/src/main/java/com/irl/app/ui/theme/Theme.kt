package com.irl.app.ui.theme

import android.app.Activity
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.SideEffect
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.platform.LocalView
import androidx.core.view.WindowCompat

// Colors
object IRLColors {
    // Background
    val Background = Color(0xFF0A0A0A)
    val Surface = Color(0xFF141414)
    val SurfaceElevated = Color(0xFF1C1C1C)

    // Text
    val TextPrimary = Color(0xFFFAFAFA)
    val TextSecondary = Color(0xFFA1A1A1)
    val TextTertiary = Color(0xFF525252)

    // Accent
    val Accent = Color(0xFFFFFFFF)
    val AccentSoft = Color(0x1FFFFFFF)

    // Semantic
    val Success = Color(0xFF22C55E)
    val Warning = Color(0xFFF59E0B)
    val Error = Color(0xFFEF4444)

    // Premium
    val Premium = Color(0xFFA855F7)
    val PremiumGlow = Color(0x4DA855F7)
}

private val DarkColorScheme = darkColorScheme(
    primary = IRLColors.Accent,
    onPrimary = IRLColors.Background,
    secondary = IRLColors.TextSecondary,
    onSecondary = IRLColors.TextPrimary,
    tertiary = IRLColors.Premium,
    onTertiary = Color.White,
    background = IRLColors.Background,
    onBackground = IRLColors.TextPrimary,
    surface = IRLColors.Surface,
    onSurface = IRLColors.TextPrimary,
    surfaceVariant = IRLColors.SurfaceElevated,
    onSurfaceVariant = IRLColors.TextSecondary,
    error = IRLColors.Error,
    onError = Color.White
)

@Composable
fun IRLTheme(
    content: @Composable () -> Unit
) {
    val colorScheme = DarkColorScheme
    val view = LocalView.current

    if (!view.isInEditMode) {
        SideEffect {
            val window = (view.context as Activity).window
            window.statusBarColor = IRLColors.Background.toArgb()
            window.navigationBarColor = IRLColors.Background.toArgb()
            WindowCompat.getInsetsController(window, view).apply {
                isAppearanceLightStatusBars = false
                isAppearanceLightNavigationBars = false
            }
        }
    }

    MaterialTheme(
        colorScheme = colorScheme,
        typography = IRLTypography,
        content = content
    )
}
