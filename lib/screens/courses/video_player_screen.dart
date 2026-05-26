// lib/screens/courses/video_player_screen.dart
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import '../../models/course_model.dart';
import '../../services/auth_service.dart';
import '../../services/security_service.dart';
import '../../services/progress_service.dart';
import '../../utils/app_theme.dart';

class VideoPlayerScreen extends StatefulWidget {
  final LessonModel lesson;
  final String courseTitle;
  final String courseId;

  const VideoPlayerScreen({
    super.key,
    required this.lesson,
    required this.courseTitle,
    required this.courseId,
  });

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  YoutubePlayerController? _controller;
  final SecurityService _security = SecurityService();
  final ProgressService _progress = ProgressService();

  // Floating watermark
  double _wmX = 0.5;
  double _wmY = 0.5;
  Timer? _wmTimer;
  final Random _random = Random();
  String _userEmail = '';

  // Progress tracking
  bool _lessonMarkedComplete = false;

  @override
  void initState() {
    super.initState();
    _userEmail = AuthService().currentUser?.email ?? 'user@secured';
    _initSecurity();
    _initPlayer();
    _startWatermarkAnimation();
  }

  Future<void> _initSecurity() async {
    await _security.onEnterVideoPlayer();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  // ── Advanced Video ID Extractor ──────────────────────────────────────
// ── Advanced Video ID Extractor ──────────────────────────────────────
  String _extractVideoId(String url) {
    if (url.isEmpty) return 'invalid_id'; // ── FIX: Rickroll সরানো হয়েছে ──
    if (url.length == 11) return url;

    try {
      final RegExp regExp = RegExp(
        r'.*(?:youtu.be\/|v\/|u\/\w\/|embed\/|watch\?v=|\&v=)([^#\&\?]*).*',
        caseSensitive: false,
        multiLine: false,
      );

      final match = regExp.firstMatch(url);
      if (match != null && match.groupCount >= 1) {
        final id = match.group(1);
        if (id != null && id.length == 11) {
          return id;
        }
      }
    } catch (e) {
      debugPrint("Error parsing YouTube URL: $e");
    }
    return 'invalid_id'; // ── FIX: Rickroll সরানো হয়েছে ──
  }

  void _initPlayer() {
    // ── FIX (Bug 9): আগের লিসেনার এবং কন্ট্রোলার রিমুভ করা হচ্ছে ──
    if (_controller != null) {
      _controller!.removeListener(_onPlayerStateChange);
      _controller!.dispose();
    }

    String videoId = _extractVideoId(widget.lesson.youtubeUrl);

    _controller = YoutubePlayerController(
      initialVideoId: videoId,
      flags: const YoutubePlayerFlags(
        autoPlay: true,
        mute: false,
        hideControls: false,
        disableDragSeek: false,
        loop: false,
        isLive: false,
        forceHD: false,
        enableCaption: true,
      ),
    )..addListener(_onPlayerStateChange);
  }

  void _onPlayerStateChange() {
    if (_controller == null) return;
    if (_lessonMarkedComplete) return;

    final state = _controller!.value.playerState;

    if (state == PlayerState.ended) {
      _markComplete();
      return;
    }

    final duration = _controller!.value.metaData.duration;
    final position = _controller!.value.position;
    if (duration.inSeconds > 0) {
      final percent = position.inSeconds / duration.inSeconds;
      if (percent >= 0.9) {
        _markComplete();
      }
    }
  }

  Future<void> _markComplete() async {
    if (_lessonMarkedComplete) return;
    _lessonMarkedComplete = true;

    final userId = AuthService().currentUser?.id;
    if (userId == null) return;

    await _progress.markLessonComplete(
      userId: userId,
      courseId: widget.courseId,
      lessonId: widget.lesson.id,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: const [
              Icon(Icons.check_circle_rounded, color: Colors.white, size: 16),
              SizedBox(width: 8),
              Text('Lesson completed!'),
            ],
          ),
          backgroundColor: AppTheme.accent,
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }
  }

  void _startWatermarkAnimation() {
    _wmTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (mounted) {
        setState(() {
          _wmX = _random.nextDouble();
          _wmY = _random.nextDouble();
        });
      }
    });
  }

  @override
  void dispose() {
    _wmTimer?.cancel();
    _controller?.removeListener(_onPlayerStateChange);
    _controller?.dispose();
    _security.onLeaveVideoPlayer();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return YoutubePlayerBuilder(
      player: YoutubePlayer(
        controller: _controller!,
        showVideoProgressIndicator: true,
        progressIndicatorColor: AppTheme.accent,
        progressColors: const ProgressBarColors(
          playedColor: AppTheme.accent,
          handleColor: AppTheme.accent,
          bufferedColor: Color(0xFF005544),
          backgroundColor: AppTheme.bgSurface,
        ),
      ),
      builder: (context, player) {
        return Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Back button row ──────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Expanded(
                        child: Text(
                          widget.courseTitle,
                          style: const TextStyle(color: Colors.white54, fontSize: 13),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (_lessonMarkedComplete)
                        const Icon(Icons.check_circle_rounded, color: AppTheme.accent, size: 18),
                      const SizedBox(width: 4),
                      const Icon(Icons.security_rounded, color: AppTheme.accent, size: 18),
                      const SizedBox(width: 8),
                    ],
                  ),
                ),

                // ── ভিডিও প্লেয়ার এবং ওয়াটারমার্ক একসাথে Stack এ ─────────
                Stack(
                  children: [
                    player,

                    Positioned.fill(
                      child: IgnorePointer(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final double safeWidth = (constraints.maxWidth - 150).clamp(0, double.infinity);
                            final double safeHeight = (constraints.maxHeight - 30).clamp(0, double.infinity);

                            return Stack(
                              children: [
                                AnimatedPositioned(
                                  duration: const Duration(seconds: 8),
                                  curve: Curves.easeInOutSine,
                                  left: _wmX * safeWidth,
                                  top: _wmY * safeHeight,
                                  child: Text(
                                    _userEmail,
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.15),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.5,
                                      shadows: [
                                        Shadow(
                                          color: Colors.black.withOpacity(0.5),
                                          blurRadius: 3,
                                        )
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),

                // ── Lesson info (Expanded দিয়ে স্ক্রলিং সাপোর্ট) ─────────
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.lesson.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontFamily: 'DisplayFont',
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (widget.lesson.description.isNotEmpty)
                          Text(
                            widget.lesson.description,
                            style: const TextStyle(color: Colors.white60, fontSize: 14),
                          ),
                        const SizedBox(height: 16),

                        // Security + completion row
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: AppTheme.accent.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppTheme.accent.withOpacity(0.2)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: const [
                                  Icon(Icons.shield_rounded, color: AppTheme.accent, size: 14),
                                  SizedBox(width: 6),
                                  Text(
                                    'Screen recording blocked',
                                    style: TextStyle(color: AppTheme.accent, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            if (_lessonMarkedComplete) ...[
                              const SizedBox(width: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: AppTheme.accent.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: const [
                                    Icon(Icons.check_circle_rounded, color: AppTheme.accent, size: 14),
                                    SizedBox(width: 6),
                                    Text('Completed', style: TextStyle(color: AppTheme.accent, fontSize: 12)),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}