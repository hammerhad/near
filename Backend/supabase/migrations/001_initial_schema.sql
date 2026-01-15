-- IRL App Database Schema
-- Supabase PostgreSQL with PostGIS

-- Enable necessary extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "postgis";

-- ============================================
-- USERS TABLE
-- ============================================
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    auth_id UUID UNIQUE NOT NULL, -- Supabase Auth ID
    name VARCHAR(100) NOT NULL,
    age INTEGER NOT NULL CHECK (age >= 18 AND age <= 120),
    photo_url TEXT,
    bio VARCHAR(500),
    is_premium BOOLEAN DEFAULT FALSE,
    credits INTEGER DEFAULT 0,
    priority_until TIMESTAMPTZ, -- Premium priority visibility end time
    priority_venue_id UUID, -- Venue-locked priority
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Index for auth lookup
CREATE INDEX idx_users_auth_id ON users(auth_id);

-- ============================================
-- PRESENCE TABLE (Real-time location)
-- ============================================
CREATE TABLE presence (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    location GEOGRAPHY(POINT, 4326) NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(user_id)
);

-- Spatial index for proximity queries
CREATE INDEX idx_presence_location ON presence USING GIST(location);

-- Index for cleanup of stale presence
CREATE INDEX idx_presence_updated_at ON presence(updated_at);

-- ============================================
-- SIGNALS TABLE
-- ============================================
CREATE TABLE signals (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    sender_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    receiver_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    audio_meme_id UUID REFERENCES audio_memes(id),
    status VARCHAR(20) DEFAULT 'pending' CHECK (status IN ('pending', 'accepted', 'ignored', 'expired')),
    send_at TIMESTAMPTZ DEFAULT NOW(), -- For delayed sends
    sent_at TIMESTAMPTZ DEFAULT NOW(),
    expires_at TIMESTAMPTZ NOT NULL,
    responded_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW(),

    -- Prevent duplicate signals
    CONSTRAINT unique_pending_signal UNIQUE (sender_id, receiver_id, status)
        WHERE status = 'pending'
);

-- Indexes for signal queries
CREATE INDEX idx_signals_receiver_status ON signals(receiver_id, status);
CREATE INDEX idx_signals_sender ON signals(sender_id);
CREATE INDEX idx_signals_expires_at ON signals(expires_at) WHERE status = 'pending';

-- ============================================
-- CONVERSATIONS TABLE
-- ============================================
CREATE TABLE conversations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    signal_id UUID UNIQUE REFERENCES signals(id),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    last_message_at TIMESTAMPTZ
);

-- ============================================
-- CONVERSATION PARTICIPANTS
-- ============================================
CREATE TABLE conversation_participants (
    conversation_id UUID NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    joined_at TIMESTAMPTZ DEFAULT NOW(),
    PRIMARY KEY (conversation_id, user_id)
);

CREATE INDEX idx_conv_participants_user ON conversation_participants(user_id);

-- ============================================
-- MESSAGES TABLE
-- ============================================
CREATE TABLE messages (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    conversation_id UUID NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
    sender_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    content_type VARCHAR(20) NOT NULL CHECK (content_type IN ('text', 'audio_meme')),
    content_value TEXT NOT NULL,
    sent_at TIMESTAMPTZ DEFAULT NOW()
);

-- Index for message retrieval
CREATE INDEX idx_messages_conversation ON messages(conversation_id, sent_at DESC);

-- ============================================
-- AUDIO MEMES TABLE
-- ============================================
CREATE TABLE audio_memes (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(100) NOT NULL,
    category VARCHAR(20) NOT NULL CHECK (category IN ('answer', 'deflect', 'playful', 'dramatic')),
    audio_url TEXT NOT NULL,
    duration DECIMAL(4,2) NOT NULL, -- Duration in seconds
    waveform JSONB, -- Pre-computed waveform data
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_audio_memes_category ON audio_memes(category) WHERE is_active = TRUE;

-- ============================================
-- BLOCKED USERS TABLE
-- ============================================
CREATE TABLE blocked_users (
    blocker_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    blocked_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    PRIMARY KEY (blocker_id, blocked_id)
);

CREATE INDEX idx_blocked_users_blocked ON blocked_users(blocked_id);

-- ============================================
-- FUNCTIONS
-- ============================================

-- Update presence location
CREATE OR REPLACE FUNCTION update_presence(
    user_lat DOUBLE PRECISION,
    user_lon DOUBLE PRECISION
)
RETURNS VOID AS $$
DECLARE
    current_user_id UUID;
BEGIN
    -- Get current user from auth
    current_user_id := (SELECT id FROM users WHERE auth_id = auth.uid());

    IF current_user_id IS NULL THEN
        RAISE EXCEPTION 'User not found';
    END IF;

    -- Upsert presence
    INSERT INTO presence (user_id, location, updated_at)
    VALUES (
        current_user_id,
        ST_SetSRID(ST_MakePoint(user_lon, user_lat), 4326)::geography,
        NOW()
    )
    ON CONFLICT (user_id) DO UPDATE SET
        location = ST_SetSRID(ST_MakePoint(user_lon, user_lat), 4326)::geography,
        updated_at = NOW();
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Remove presence
CREATE OR REPLACE FUNCTION remove_presence()
RETURNS VOID AS $$
DECLARE
    current_user_id UUID;
BEGIN
    current_user_id := (SELECT id FROM users WHERE auth_id = auth.uid());
    DELETE FROM presence WHERE user_id = current_user_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Get nearby users within radius
CREATE OR REPLACE FUNCTION get_nearby_users(
    user_lat DOUBLE PRECISION,
    user_lon DOUBLE PRECISION,
    radius_meters DOUBLE PRECISION DEFAULT 25
)
RETURNS TABLE (
    id UUID,
    name VARCHAR(100),
    age INTEGER,
    photo_url TEXT,
    bio VARCHAR(500),
    is_premium BOOLEAN,
    distance_meters DOUBLE PRECISION
) AS $$
DECLARE
    current_user_id UUID;
    user_point GEOGRAPHY;
BEGIN
    current_user_id := (SELECT u.id FROM users u WHERE u.auth_id = auth.uid());
    user_point := ST_SetSRID(ST_MakePoint(user_lon, user_lat), 4326)::geography;

    RETURN QUERY
    SELECT
        u.id,
        u.name,
        u.age,
        u.photo_url,
        u.bio,
        u.is_premium,
        ST_Distance(p.location, user_point) as distance_meters
    FROM users u
    INNER JOIN presence p ON p.user_id = u.id
    WHERE u.id != current_user_id
        -- Within radius
        AND ST_DWithin(p.location, user_point, radius_meters)
        -- Presence is fresh (within last 30 seconds)
        AND p.updated_at > NOW() - INTERVAL '30 seconds'
        -- Not blocked
        AND NOT EXISTS (
            SELECT 1 FROM blocked_users b
            WHERE (b.blocker_id = current_user_id AND b.blocked_id = u.id)
               OR (b.blocker_id = u.id AND b.blocked_id = current_user_id)
        )
        -- No pending signal already sent
        AND NOT EXISTS (
            SELECT 1 FROM signals s
            WHERE s.sender_id = current_user_id
              AND s.receiver_id = u.id
              AND s.status = 'pending'
        )
    ORDER BY
        -- Premium users with active priority first
        CASE WHEN u.priority_until > NOW() THEN 0 ELSE 1 END,
        -- Then by distance
        ST_Distance(p.location, user_point);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Send signal
CREATE OR REPLACE FUNCTION send_signal(
    receiver_id UUID,
    audio_meme_id UUID DEFAULT NULL,
    delay_seconds INTEGER DEFAULT 0
)
RETURNS signals AS $$
DECLARE
    current_user_id UUID;
    new_signal signals;
    send_time TIMESTAMPTZ;
BEGIN
    current_user_id := (SELECT id FROM users WHERE auth_id = auth.uid());

    IF current_user_id IS NULL THEN
        RAISE EXCEPTION 'User not found';
    END IF;

    -- Check if receiver exists and is nearby (would need presence check)
    IF NOT EXISTS (SELECT 1 FROM users WHERE id = receiver_id) THEN
        RAISE EXCEPTION 'Receiver not found';
    END IF;

    -- Check for existing pending signal
    IF EXISTS (
        SELECT 1 FROM signals s
        WHERE s.sender_id = current_user_id
          AND s.receiver_id = send_signal.receiver_id
          AND s.status = 'pending'
    ) THEN
        RAISE EXCEPTION 'Signal already sent to this user';
    END IF;

    -- Calculate send time for delayed signals
    IF delay_seconds > 0 THEN
        -- Check if user has credits for delayed send
        IF NOT EXISTS (SELECT 1 FROM users WHERE id = current_user_id AND credits > 0) THEN
            RAISE EXCEPTION 'Insufficient credits for delayed send';
        END IF;

        -- Deduct credit
        UPDATE users SET credits = credits - 1 WHERE id = current_user_id;
        send_time := NOW() + (delay_seconds || ' seconds')::INTERVAL;
    ELSE
        send_time := NOW();
    END IF;

    -- Create signal
    INSERT INTO signals (sender_id, receiver_id, audio_meme_id, send_at, expires_at)
    VALUES (
        current_user_id,
        send_signal.receiver_id,
        send_signal.audio_meme_id,
        send_time,
        send_time + INTERVAL '1 hour' -- Signals expire after 1 hour
    )
    RETURNING * INTO new_signal;

    RETURN new_signal;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Respond to signal
CREATE OR REPLACE FUNCTION respond_to_signal(
    signal_id UUID,
    accept BOOLEAN
)
RETURNS TABLE (
    signal signals,
    conversation conversations
) AS $$
DECLARE
    current_user_id UUID;
    the_signal signals;
    new_conversation conversations;
BEGIN
    current_user_id := (SELECT id FROM users WHERE auth_id = auth.uid());

    -- Get and lock the signal
    SELECT * INTO the_signal
    FROM signals s
    WHERE s.id = signal_id
      AND s.receiver_id = current_user_id
      AND s.status = 'pending'
    FOR UPDATE;

    IF the_signal IS NULL THEN
        RAISE EXCEPTION 'Signal not found or already responded';
    END IF;

    -- Update signal status
    UPDATE signals
    SET
        status = CASE WHEN accept THEN 'accepted' ELSE 'ignored' END,
        responded_at = NOW()
    WHERE id = signal_id
    RETURNING * INTO the_signal;

    -- If accepted, create conversation
    IF accept THEN
        INSERT INTO conversations (signal_id)
        VALUES (signal_id)
        RETURNING * INTO new_conversation;

        -- Add participants
        INSERT INTO conversation_participants (conversation_id, user_id)
        VALUES
            (new_conversation.id, the_signal.sender_id),
            (new_conversation.id, the_signal.receiver_id);
    END IF;

    RETURN QUERY SELECT the_signal, new_conversation;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Send message
CREATE OR REPLACE FUNCTION send_message(
    p_conversation_id UUID,
    p_content_type VARCHAR(20),
    p_content_value TEXT
)
RETURNS messages AS $$
DECLARE
    current_user_id UUID;
    new_message messages;
BEGIN
    current_user_id := (SELECT id FROM users WHERE auth_id = auth.uid());

    -- Verify user is participant
    IF NOT EXISTS (
        SELECT 1 FROM conversation_participants
        WHERE conversation_id = p_conversation_id
          AND user_id = current_user_id
    ) THEN
        RAISE EXCEPTION 'Not a participant in this conversation';
    END IF;

    -- Insert message
    INSERT INTO messages (conversation_id, sender_id, content_type, content_value)
    VALUES (p_conversation_id, current_user_id, p_content_type, p_content_value)
    RETURNING * INTO new_message;

    -- Update conversation
    UPDATE conversations
    SET last_message_at = NOW()
    WHERE id = p_conversation_id;

    RETURN new_message;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Activate priority visibility
CREATE OR REPLACE FUNCTION activate_priority(
    duration_minutes INTEGER DEFAULT 30,
    venue_id UUID DEFAULT NULL
)
RETURNS VOID AS $$
DECLARE
    current_user_id UUID;
BEGIN
    current_user_id := (SELECT id FROM users WHERE auth_id = auth.uid());

    -- Check credits
    IF NOT EXISTS (SELECT 1 FROM users WHERE id = current_user_id AND credits > 0) THEN
        RAISE EXCEPTION 'Insufficient credits';
    END IF;

    -- Deduct credit and set priority
    UPDATE users
    SET
        credits = credits - 1,
        priority_until = NOW() + (duration_minutes || ' minutes')::INTERVAL,
        priority_venue_id = venue_id
    WHERE id = current_user_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================
-- ROW LEVEL SECURITY
-- ============================================

ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE presence ENABLE ROW LEVEL SECURITY;
ALTER TABLE signals ENABLE ROW LEVEL SECURITY;
ALTER TABLE conversations ENABLE ROW LEVEL SECURITY;
ALTER TABLE conversation_participants ENABLE ROW LEVEL SECURITY;
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE audio_memes ENABLE ROW LEVEL SECURITY;
ALTER TABLE blocked_users ENABLE ROW LEVEL SECURITY;

-- Users policies
CREATE POLICY "Users can view other users" ON users
    FOR SELECT USING (true);

CREATE POLICY "Users can update own profile" ON users
    FOR UPDATE USING (auth_id = auth.uid());

-- Presence policies (managed by functions)
CREATE POLICY "Presence managed by functions" ON presence
    FOR ALL USING (false);

-- Signals policies
CREATE POLICY "Users can view own signals" ON signals
    FOR SELECT USING (
        sender_id = (SELECT id FROM users WHERE auth_id = auth.uid())
        OR receiver_id = (SELECT id FROM users WHERE auth_id = auth.uid())
    );

-- Conversations policies
CREATE POLICY "Users can view own conversations" ON conversations
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM conversation_participants cp
            WHERE cp.conversation_id = id
              AND cp.user_id = (SELECT id FROM users WHERE auth_id = auth.uid())
        )
    );

-- Messages policies
CREATE POLICY "Users can view messages in their conversations" ON messages
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM conversation_participants cp
            WHERE cp.conversation_id = messages.conversation_id
              AND cp.user_id = (SELECT id FROM users WHERE auth_id = auth.uid())
        )
    );

-- Audio memes policies
CREATE POLICY "Anyone can view active audio memes" ON audio_memes
    FOR SELECT USING (is_active = true);

-- Blocked users policies
CREATE POLICY "Users can manage own blocks" ON blocked_users
    FOR ALL USING (
        blocker_id = (SELECT id FROM users WHERE auth_id = auth.uid())
    );

-- ============================================
-- TRIGGERS
-- ============================================

-- Auto-update updated_at
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER users_updated_at
    BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- Clean up stale presence (run via pg_cron)
CREATE OR REPLACE FUNCTION cleanup_stale_presence()
RETURNS VOID AS $$
BEGIN
    DELETE FROM presence WHERE updated_at < NOW() - INTERVAL '1 minute';
END;
$$ LANGUAGE plpgsql;

-- Expire old signals (run via pg_cron)
CREATE OR REPLACE FUNCTION expire_old_signals()
RETURNS VOID AS $$
BEGIN
    UPDATE signals
    SET status = 'expired'
    WHERE status = 'pending'
      AND expires_at < NOW();
END;
$$ LANGUAGE plpgsql;

-- ============================================
-- REALTIME SUBSCRIPTIONS
-- ============================================

-- Enable realtime for relevant tables
ALTER PUBLICATION supabase_realtime ADD TABLE presence;
ALTER PUBLICATION supabase_realtime ADD TABLE signals;
ALTER PUBLICATION supabase_realtime ADD TABLE messages;
ALTER PUBLICATION supabase_realtime ADD TABLE conversations;
