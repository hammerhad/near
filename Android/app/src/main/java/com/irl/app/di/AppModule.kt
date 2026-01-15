package com.irl.app.di

import android.content.Context
import com.irl.app.data.repository.PresenceRepository
import com.irl.app.domain.LocationService
import com.irl.app.domain.SupabaseService
import dagger.Module
import dagger.Provides
import dagger.hilt.InstallIn
import dagger.hilt.android.qualifiers.ApplicationContext
import dagger.hilt.components.SingletonComponent
import javax.inject.Singleton

@Module
@InstallIn(SingletonComponent::class)
object AppModule {

    @Provides
    @Singleton
    fun provideSupabaseService(): SupabaseService {
        return SupabaseService()
    }

    @Provides
    @Singleton
    fun provideLocationService(
        @ApplicationContext context: Context
    ): LocationService {
        return LocationService(context)
    }

    @Provides
    @Singleton
    fun providePresenceRepository(
        locationService: LocationService,
        supabaseService: SupabaseService
    ): PresenceRepository {
        return PresenceRepository(locationService, supabaseService)
    }
}
