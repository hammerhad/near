-- Seed Audio Memes
-- Pre-designed voice memes for the app

INSERT INTO audio_memes (name, category, audio_url, duration, waveform) VALUES
-- Answer category
('Hey there', 'answer', 'https://storage.supabase.co/v1/object/public/audio-memes/hey-there.mp3', 1.5, '[0.3, 0.6, 0.8, 0.5, 0.7, 0.4, 0.6, 0.3, 0.5, 0.4]'),
('What''s up', 'answer', 'https://storage.supabase.co/v1/object/public/audio-memes/whats-up.mp3', 1.2, '[0.4, 0.7, 0.9, 0.6, 0.4, 0.3, 0.5, 0.4, 0.3, 0.2]'),
('Hi!', 'answer', 'https://storage.supabase.co/v1/object/public/audio-memes/hi.mp3', 0.8, '[0.5, 0.9, 0.6, 0.3, 0.2, 0.4, 0.3, 0.2]'),
('Hello hello', 'answer', 'https://storage.supabase.co/v1/object/public/audio-memes/hello-hello.mp3', 1.8, '[0.4, 0.6, 0.8, 0.7, 0.5, 0.6, 0.8, 0.7, 0.4, 0.3]'),
('Finally', 'answer', 'https://storage.supabase.co/v1/object/public/audio-memes/finally.mp3', 1.5, '[0.3, 0.5, 0.7, 0.9, 0.8, 0.6, 0.4, 0.3, 0.2, 0.3]'),

-- Deflect category
('Maybe later', 'deflect', 'https://storage.supabase.co/v1/object/public/audio-memes/maybe-later.mp3', 2.0, '[0.3, 0.4, 0.5, 0.4, 0.5, 0.6, 0.5, 0.4, 0.3, 0.4]'),
('Not now', 'deflect', 'https://storage.supabase.co/v1/object/public/audio-memes/not-now.mp3', 1.3, '[0.4, 0.5, 0.3, 0.4, 0.3, 0.4, 0.3, 0.2]'),
('Hmm...', 'deflect', 'https://storage.supabase.co/v1/object/public/audio-memes/hmm.mp3', 1.5, '[0.3, 0.4, 0.5, 0.5, 0.5, 0.4, 0.4, 0.3, 0.3, 0.2]'),
('We''ll see', 'deflect', 'https://storage.supabase.co/v1/object/public/audio-memes/well-see.mp3', 1.4, '[0.3, 0.5, 0.4, 0.5, 0.4, 0.3, 0.4, 0.3]'),
('I''m busy', 'deflect', 'https://storage.supabase.co/v1/object/public/audio-memes/im-busy.mp3', 1.2, '[0.4, 0.6, 0.5, 0.4, 0.3, 0.4, 0.3, 0.2]'),

-- Playful category
('Oh really?', 'playful', 'https://storage.supabase.co/v1/object/public/audio-memes/oh-really.mp3', 1.5, '[0.4, 0.6, 0.8, 0.9, 0.7, 0.5, 0.4, 0.3, 0.4, 0.3]'),
('Smooth', 'playful', 'https://storage.supabase.co/v1/object/public/audio-memes/smooth.mp3', 1.3, '[0.3, 0.5, 0.7, 0.8, 0.6, 0.4, 0.5, 0.3]'),
('Nice try', 'playful', 'https://storage.supabase.co/v1/object/public/audio-memes/nice-try.mp3', 1.4, '[0.4, 0.6, 0.5, 0.7, 0.6, 0.4, 0.3, 0.4]'),
('Interesting...', 'playful', 'https://storage.supabase.co/v1/object/public/audio-memes/interesting.mp3', 2.0, '[0.3, 0.4, 0.5, 0.6, 0.7, 0.6, 0.5, 0.4, 0.4, 0.3]'),
('Is that so?', 'playful', 'https://storage.supabase.co/v1/object/public/audio-memes/is-that-so.mp3', 1.6, '[0.4, 0.5, 0.6, 0.7, 0.8, 0.6, 0.4, 0.3]'),
('Okayyy', 'playful', 'https://storage.supabase.co/v1/object/public/audio-memes/okayyy.mp3', 1.8, '[0.3, 0.5, 0.6, 0.7, 0.7, 0.6, 0.5, 0.4, 0.3, 0.3]'),

-- Dramatic category
('Drama!', 'dramatic', 'https://storage.supabase.co/v1/object/public/audio-memes/drama.mp3', 2.5, '[0.5, 0.7, 0.9, 1.0, 0.9, 0.7, 0.8, 0.9, 0.6, 0.4]'),
('Wow', 'dramatic', 'https://storage.supabase.co/v1/object/public/audio-memes/wow.mp3', 1.5, '[0.4, 0.7, 0.9, 1.0, 0.8, 0.5, 0.3, 0.2]'),
('No way!', 'dramatic', 'https://storage.supabase.co/v1/object/public/audio-memes/no-way.mp3', 1.3, '[0.5, 0.8, 1.0, 0.9, 0.6, 0.4, 0.3]'),
('OMG', 'dramatic', 'https://storage.supabase.co/v1/object/public/audio-memes/omg.mp3', 1.2, '[0.6, 0.9, 1.0, 0.8, 0.5, 0.3]'),
('I can''t believe it', 'dramatic', 'https://storage.supabase.co/v1/object/public/audio-memes/cant-believe-it.mp3', 2.2, '[0.4, 0.6, 0.7, 0.8, 0.9, 0.8, 0.7, 0.6, 0.5, 0.4]'),
('Seriously?!', 'dramatic', 'https://storage.supabase.co/v1/object/public/audio-memes/seriously.mp3', 1.4, '[0.5, 0.7, 0.9, 1.0, 0.7, 0.4, 0.3]);
