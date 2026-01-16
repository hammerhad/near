import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/avatar.dart';
import '../../../../core/widgets/input_field.dart';
import '../../../../core/widgets/meme_pill.dart';
import '../../../../core/animations/fade_slide_animation.dart';
import '../../../../services/firebase/auth_service.dart';
import '../../../../services/audio_memes/audio_memes_service.dart';
import '../../domain/chat_service.dart';
import '../../../../routing/app_router.dart';

/// Chat screen
class ChatScreen extends ConsumerStatefulWidget {
  final String matchId;

  const ChatScreen({super.key, required this.matchId});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  bool _isSending = false;

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    setState(() => _isSending = true);
    HapticFeedback.lightImpact();

    try {
      await ref.read(chatServiceProvider).sendTextMessage(widget.matchId, text);
      _messageController.clear();
      _scrollToBottom();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to send message')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  Future<void> _sendMeme(String memeId) async {
    if (_isSending) return;

    setState(() => _isSending = true);
    HapticFeedback.lightImpact();

    try {
      await ref.read(chatServiceProvider).sendMemeMessage(widget.matchId, memeId);
      _scrollToBottom();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to send meme')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: AppDurations.fast,
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showMemePicker() async {
    final memeId = await context.push<String>(Routes.memePicker);
    if (memeId != null) {
      _sendMeme(memeId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentUser = ref.watch(currentUserProvider);
    final messagesAsync = ref.watch(messagesProvider(widget.matchId));
    final matchesAsync = ref.watch(matchesProvider);

    // Get match info
    final match = matchesAsync.value?.firstWhere(
      (m) => m.id == widget.matchId,
      orElse: () => Match(
        id: widget.matchId,
        participants: [],
        createdAt: DateTime.now(),
      ),
    );
    final otherProfile = match?.otherUserProfile;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBg : AppColors.offWhite,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            _ChatHeader(
              profile: otherProfile,
              onBack: () => context.pop(),
            ),

            // Messages
            Expanded(
              child: messagesAsync.when(
                data: (messages) {
                  if (messages.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 48,
                            color: AppColors.grey400,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'Start the conversation',
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.grey500,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final message = messages[index];
                      final isMe = message.isMe(currentUser?.uid ?? '');
                      final showAvatar = !isMe &&
                          (index == 0 ||
                              messages[index - 1].senderId != message.senderId);

                      return FadeSlideAnimation(
                        index: index,
                        slideOffset: Offset(isMe ? 20 : -20, 0),
                        child: _MessageBubble(
                          message: message,
                          isMe: isMe,
                          showAvatar: showAvatar,
                          otherProfile: otherProfile,
                        ),
                      );
                    },
                  );
                },
                loading: () => const Center(
                  child: CircularProgressIndicator(),
                ),
                error: (_, __) => const Center(
                  child: Text('Failed to load messages'),
                ),
              ),
            ),

            // Input
            ChatInputField(
              controller: _messageController,
              onSend: _sendMessage,
              onMemeAttach: _showMemePicker,
              isLoading: _isSending,
            ),
          ],
        ),
      ),
    );
  }
}

/// Chat header
class _ChatHeader extends StatelessWidget {
  final Map<String, dynamic>? profile;
  final VoidCallback onBack;

  const _ChatHeader({
    this.profile,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.white,
        border: Border(
          bottom: BorderSide(
            color: isDark ? AppColors.darkBorder : AppColors.grey200,
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: onBack,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCard : AppColors.grey100,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                Icons.arrow_back_rounded,
                size: 20,
                color: isDark ? AppColors.white : AppColors.grey700,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Avatar(
            imageUrl: profile?['photoUrl'],
            name: profile?['name'],
            size: 40,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile?['name'] ?? 'Match',
                  style: AppTypography.labelLarge.copyWith(
                    color: isDark ? AppColors.white : AppColors.grey900,
                  ),
                ),
                Text(
                  'Active now',
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.success,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Message bubble
class _MessageBubble extends ConsumerWidget {
  final Message message;
  final bool isMe;
  final bool showAvatar;
  final Map<String, dynamic>? otherProfile;

  const _MessageBubble({
    required this.message,
    required this.isMe,
    required this.showAvatar,
    this.otherProfile,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (message.type == 'meme') {
      return _MemeBubble(
        memeId: message.memeId!,
        isMe: isMe,
        showAvatar: showAvatar,
        otherProfile: otherProfile,
      );
    }

    return Padding(
      padding: EdgeInsets.only(
        left: isMe ? 48 : 0,
        right: isMe ? 0 : 48,
        bottom: 8,
      ),
      child: Row(
        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe && showAvatar) ...[
            Avatar(
              imageUrl: otherProfile?['photoUrl'],
              name: otherProfile?['name'],
              size: 28,
            ),
            const SizedBox(width: 8),
          ] else if (!isMe) ...[
            const SizedBox(width: 36),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              decoration: BoxDecoration(
                color: isMe
                    ? AppColors.accent
                    : (isDark ? AppColors.darkCard : AppColors.grey100),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(AppRadius.lg),
                  topRight: const Radius.circular(AppRadius.lg),
                  bottomLeft: Radius.circular(isMe ? AppRadius.lg : 4),
                  bottomRight: Radius.circular(isMe ? 4 : AppRadius.lg),
                ),
              ),
              child: Text(
                message.text ?? '',
                style: AppTypography.bodyMedium.copyWith(
                  color: isMe
                      ? AppColors.white
                      : (isDark ? AppColors.white : AppColors.grey900),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Meme message bubble
class _MemeBubble extends ConsumerWidget {
  final String memeId;
  final bool isMe;
  final bool showAvatar;
  final Map<String, dynamic>? otherProfile;

  const _MemeBubble({
    required this.memeId,
    required this.isMe,
    required this.showAvatar,
    this.otherProfile,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final memesAsync = ref.watch(audioMemesProvider);
    final currentPlaying = ref.watch(currentPlayingMemeProvider);

    return Padding(
      padding: EdgeInsets.only(
        left: isMe ? 48 : 0,
        right: isMe ? 0 : 48,
        bottom: 8,
      ),
      child: Row(
        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe && showAvatar) ...[
            Avatar(
              imageUrl: otherProfile?['photoUrl'],
              name: otherProfile?['name'],
              size: 28,
            ),
            const SizedBox(width: 8),
          ] else if (!isMe) ...[
            const SizedBox(width: 36),
          ],
          memesAsync.when(
            data: (memes) {
              final meme = memes.firstWhere(
                (m) => m.id == memeId,
                orElse: () => AudioMeme(
                  id: memeId,
                  title: 'Unknown',
                  category: 'Unknown',
                  audioUrl: '',
                  duration: Duration.zero,
                ),
              );

              return MemePill(
                title: meme.title,
                duration: meme.duration,
                isPlaying: currentPlaying == memeId,
                onTap: () {
                  final service = ref.read(audioMemesServiceProvider);
                  if (currentPlaying == memeId) {
                    service.stop();
                    ref.read(currentPlayingMemeProvider.notifier).state = null;
                  } else {
                    service.playMeme(meme);
                    ref.read(currentPlayingMemeProvider.notifier).state = memeId;
                  }
                },
              );
            },
            loading: () => const SkeletonLoader(width: 120, height: 36),
            error: (_, __) => const Text('Failed to load meme'),
          ),
        ],
      ),
    );
  }
}
