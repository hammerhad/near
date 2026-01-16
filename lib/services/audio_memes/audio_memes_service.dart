import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:audio_session/audio_session.dart';

/// Audio memes service provider
final audioMemesServiceProvider = Provider<AudioMemesService>((ref) {
  return AudioMemesService();
});

/// Current playing meme provider
final currentPlayingMemeProvider = StateProvider<String?>((ref) => null);

/// Audio memes list provider
final audioMemesProvider = FutureProvider<List<AudioMeme>>((ref) async {
  final service = ref.watch(audioMemesServiceProvider);
  return service.fetchMemes();
});

/// Audio memes by category provider
final memesByCategoryProvider =
    FutureProvider.family<List<AudioMeme>, String>((ref, category) async {
  final allMemes = await ref.watch(audioMemesProvider.future);
  if (category == 'All') return allMemes;
  return allMemes.where((m) => m.category == category).toList();
});

/// Audio meme model
class AudioMeme {
  final String id;
  final String title;
  final String category;
  final String audioUrl;
  final Duration duration;
  final bool isPremium;

  const AudioMeme({
    required this.id,
    required this.title,
    required this.category,
    required this.audioUrl,
    required this.duration,
    this.isPremium = false,
  });

  factory AudioMeme.fromJson(Map<String, dynamic> json) {
    return AudioMeme(
      id: json['id'] as String,
      title: json['title'] as String,
      category: json['category'] as String,
      audioUrl: json['audioUrl'] as String,
      duration: Duration(milliseconds: json['durationMs'] as int),
      isPremium: json['isPremium'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'category': category,
      'audioUrl': audioUrl,
      'durationMs': duration.inMilliseconds,
      'isPremium': isPremium,
    };
  }
}

/// Audio meme categories
class MemeCategories {
  static const String answer = 'Answer';
  static const String deflect = 'Deflect';
  static const String playful = 'Playful';
  static const String dramatic = 'Dramatic';

  static const List<String> all = [answer, deflect, playful, dramatic];
}

/// Audio memes service
class AudioMemesService {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription? _positionSubscription;
  StreamSubscription? _playerStateSubscription;

  AudioMemesService() {
    _initAudioSession();
  }

  Future<void> _initAudioSession() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration(
      avAudioSessionCategory: AVAudioSessionCategory.playback,
      avAudioSessionCategoryOptions: AVAudioSessionCategoryOptions.duckOthers,
      avAudioSessionMode: AVAudioSessionMode.defaultMode,
      androidAudioAttributes: AndroidAudioAttributes(
        contentType: AndroidAudioContentType.music,
        usage: AndroidAudioUsage.media,
      ),
      androidAudioFocusGainType: AndroidAudioFocusGainType.gainTransientMayDuck,
    ));
  }

  /// Fetch audio memes from API (mock data for now)
  Future<List<AudioMeme>> fetchMemes() async {
    // Simulate network delay
    await Future.delayed(const Duration(milliseconds: 500));

    // Mock data - replace with actual API call
    return _mockMemes;
  }

  /// Play audio meme
  Future<void> playMeme(AudioMeme meme) async {
    try {
      await _player.setUrl(meme.audioUrl);
      await _player.play();
    } catch (e) {
      // Handle error
      rethrow;
    }
  }

  /// Stop playback
  Future<void> stop() async {
    await _player.stop();
  }

  /// Pause playback
  Future<void> pause() async {
    await _player.pause();
  }

  /// Resume playback
  Future<void> resume() async {
    await _player.play();
  }

  /// Get player state stream
  Stream<PlayerState> get playerStateStream => _player.playerStateStream;

  /// Get position stream
  Stream<Duration> get positionStream => _player.positionStream;

  /// Get current position
  Duration? get currentPosition => _player.position;

  /// Check if playing
  bool get isPlaying => _player.playing;

  /// Dispose resources
  void dispose() {
    _positionSubscription?.cancel();
    _playerStateSubscription?.cancel();
    _player.dispose();
  }

  // Mock data for audio memes
  static final List<AudioMeme> _mockMemes = [
    // Answer category
    const AudioMeme(
      id: 'ans_1',
      title: 'Sure thing',
      category: MemeCategories.answer,
      audioUrl: 'https://example.com/audio/sure_thing.mp3',
      duration: Duration(seconds: 2),
    ),
    const AudioMeme(
      id: 'ans_2',
      title: 'Absolutely',
      category: MemeCategories.answer,
      audioUrl: 'https://example.com/audio/absolutely.mp3',
      duration: Duration(seconds: 2),
    ),
    const AudioMeme(
      id: 'ans_3',
      title: 'Why not',
      category: MemeCategories.answer,
      audioUrl: 'https://example.com/audio/why_not.mp3',
      duration: Duration(seconds: 3),
    ),
    const AudioMeme(
      id: 'ans_4',
      title: 'Count me in',
      category: MemeCategories.answer,
      audioUrl: 'https://example.com/audio/count_me_in.mp3',
      duration: Duration(seconds: 2),
    ),

    // Deflect category
    const AudioMeme(
      id: 'def_1',
      title: 'Maybe later',
      category: MemeCategories.deflect,
      audioUrl: 'https://example.com/audio/maybe_later.mp3',
      duration: Duration(seconds: 2),
    ),
    const AudioMeme(
      id: 'def_2',
      title: 'Let me think',
      category: MemeCategories.deflect,
      audioUrl: 'https://example.com/audio/let_me_think.mp3',
      duration: Duration(seconds: 3),
    ),
    const AudioMeme(
      id: 'def_3',
      title: 'Hmm interesting',
      category: MemeCategories.deflect,
      audioUrl: 'https://example.com/audio/hmm_interesting.mp3',
      duration: Duration(seconds: 2),
    ),

    // Playful category
    const AudioMeme(
      id: 'pla_1',
      title: 'Oh really',
      category: MemeCategories.playful,
      audioUrl: 'https://example.com/audio/oh_really.mp3',
      duration: Duration(seconds: 2),
    ),
    const AudioMeme(
      id: 'pla_2',
      title: 'Smooth',
      category: MemeCategories.playful,
      audioUrl: 'https://example.com/audio/smooth.mp3',
      duration: Duration(seconds: 2),
    ),
    const AudioMeme(
      id: 'pla_3',
      title: 'Nice try',
      category: MemeCategories.playful,
      audioUrl: 'https://example.com/audio/nice_try.mp3',
      duration: Duration(seconds: 2),
    ),
    const AudioMeme(
      id: 'pla_4',
      title: 'Caught me',
      category: MemeCategories.playful,
      audioUrl: 'https://example.com/audio/caught_me.mp3',
      duration: Duration(seconds: 3),
    ),

    // Dramatic category
    const AudioMeme(
      id: 'dra_1',
      title: 'Plot twist',
      category: MemeCategories.dramatic,
      audioUrl: 'https://example.com/audio/plot_twist.mp3',
      duration: Duration(seconds: 3),
    ),
    const AudioMeme(
      id: 'dra_2',
      title: 'Wait what',
      category: MemeCategories.dramatic,
      audioUrl: 'https://example.com/audio/wait_what.mp3',
      duration: Duration(seconds: 2),
    ),
    const AudioMeme(
      id: 'dra_3',
      title: 'No way',
      category: MemeCategories.dramatic,
      audioUrl: 'https://example.com/audio/no_way.mp3',
      duration: Duration(seconds: 2),
    ),
    const AudioMeme(
      id: 'dra_4',
      title: 'This is it',
      category: MemeCategories.dramatic,
      audioUrl: 'https://example.com/audio/this_is_it.mp3',
      duration: Duration(seconds: 3),
      isPremium: true,
    ),
  ];
}

/// Audio player controller for UI
class AudioPlayerController extends StateNotifier<AudioPlayerState> {
  final AudioMemesService _service;
  StreamSubscription? _stateSubscription;
  StreamSubscription? _positionSubscription;

  AudioPlayerController(this._service)
      : super(const AudioPlayerState()) {
    _setupListeners();
  }

  void _setupListeners() {
    _stateSubscription = _service.playerStateStream.listen((playerState) {
      state = state.copyWith(
        isPlaying: playerState.playing,
        processingState: playerState.processingState,
      );
    });

    _positionSubscription = _service.positionStream.listen((position) {
      state = state.copyWith(position: position);
    });
  }

  Future<void> play(AudioMeme meme) async {
    state = state.copyWith(
      currentMeme: meme,
      isLoading: true,
    );

    try {
      await _service.playMeme(meme);
      state = state.copyWith(isLoading: false);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  Future<void> stop() async {
    await _service.stop();
    state = state.copyWith(currentMeme: null);
  }

  Future<void> togglePlayPause() async {
    if (_service.isPlaying) {
      await _service.pause();
    } else {
      await _service.resume();
    }
  }

  @override
  void dispose() {
    _stateSubscription?.cancel();
    _positionSubscription?.cancel();
    super.dispose();
  }
}

/// Audio player state
class AudioPlayerState {
  final AudioMeme? currentMeme;
  final bool isPlaying;
  final bool isLoading;
  final Duration position;
  final ProcessingState processingState;
  final String? error;

  const AudioPlayerState({
    this.currentMeme,
    this.isPlaying = false,
    this.isLoading = false,
    this.position = Duration.zero,
    this.processingState = ProcessingState.idle,
    this.error,
  });

  AudioPlayerState copyWith({
    AudioMeme? currentMeme,
    bool? isPlaying,
    bool? isLoading,
    Duration? position,
    ProcessingState? processingState,
    String? error,
  }) {
    return AudioPlayerState(
      currentMeme: currentMeme ?? this.currentMeme,
      isPlaying: isPlaying ?? this.isPlaying,
      isLoading: isLoading ?? this.isLoading,
      position: position ?? this.position,
      processingState: processingState ?? this.processingState,
      error: error,
    );
  }
}
