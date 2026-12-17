import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../core/branding/brand.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/pressable_scale.dart';
import '../class_detail_screen.dart';

/// Visor vertical tipo TikTok / Spotify Clips para las historias de clases.
class ClassStoryViewer extends StatefulWidget {
  const ClassStoryViewer({
    super.key,
    required this.programs,
    required this.initialIndex,
  });

  final List<ClubClassProgram> programs;
  final int initialIndex;

  static Future<void> show(
    BuildContext context, {
    required List<ClubClassProgram> programs,
    required int initialIndex,
  }) {
    return Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: true,
        pageBuilder: (_, _, _) => ClassStoryViewer(
          programs: programs,
          initialIndex: initialIndex,
        ),
        transitionsBuilder: (_, anim, _, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  State<ClassStoryViewer> createState() => _ClassStoryViewerState();
}

class _ClassStoryViewerState extends State<ClassStoryViewer> {
  late final PageController _pageController = PageController(
    initialPage: widget.initialIndex,
  );
  late int _currentIndex = widget.initialIndex;
  bool _muted = true;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            scrollDirection: Axis.vertical,
            itemCount: widget.programs.length,
            onPageChanged: (idx) {
              AppHaptics.selection();
              setState(() => _currentIndex = idx);
            },
            itemBuilder: (context, index) {
              final program = widget.programs[index];
              final videoAsset = 'assets/videos/court-${(index % 3) + 1}.mp4';
              return _ClassStoryPage(
                program: program,
                videoAsset: videoAsset,
                active: index == _currentIndex,
                muted: _muted,
              );
            },
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '${_currentIndex + 1} / ${widget.programs.length}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: brand.accent,
                      ),
                    ),
                  ),
                  const Spacer(),
                  PressableScale(
                    onTap: () => setState(() => _muted = !_muted),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.black.withValues(alpha: 0.55),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.18),
                        ),
                      ),
                      child: Icon(
                        _muted
                            ? Icons.volume_off_rounded
                            : Icons.volume_up_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  PressableScale(
                    onTap: () => Navigator.of(context).maybePop(),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.black.withValues(alpha: 0.55),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.18),
                        ),
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ClassStoryPage extends StatefulWidget {
  const _ClassStoryPage({
    required this.program,
    required this.videoAsset,
    required this.active,
    required this.muted,
  });

  final ClubClassProgram program;
  final String videoAsset;
  final bool active;
  final bool muted;

  @override
  State<_ClassStoryPage> createState() => _ClassStoryPageState();
}

class _ClassStoryPageState extends State<_ClassStoryPage> {
  VideoPlayerController? _controller;
  bool _initialized = false;
  bool _pausedByTap = false;

  @override
  void initState() {
    super.initState();
    _initVideo();
  }

  Future<void> _initVideo() async {
    final ctrl = VideoPlayerController.asset(widget.videoAsset);
    _controller = ctrl;
    try {
      await ctrl.initialize();
      await ctrl.setLooping(true);
      await ctrl.setVolume(widget.muted ? 0 : 1);
      if (widget.active && !_pausedByTap) {
        await ctrl.play();
      }
      if (mounted) setState(() => _initialized = true);
    } catch (_) {
      // Fallback a imagen si no puede reproducirse
    }
  }

  @override
  void didUpdateWidget(covariant _ClassStoryPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final ctrl = _controller;
    if (ctrl == null || !_initialized) return;
    if (oldWidget.muted != widget.muted) {
      ctrl.setVolume(widget.muted ? 0 : 1);
    }
    if (oldWidget.active != widget.active) {
      if (widget.active && !_pausedByTap) {
        ctrl.play();
      } else {
        ctrl.pause();
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _togglePlay() {
    final ctrl = _controller;
    if (ctrl == null || !_initialized) return;
    setState(() {
      if (ctrl.value.isPlaying) {
        ctrl.pause();
        _pausedByTap = true;
      } else {
        ctrl.play();
        _pausedByTap = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final program = widget.program;

    return GestureDetector(
      onTap: _togglePlay,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_initialized && _controller != null)
            FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: _controller!.value.size.width,
                height: _controller!.value.size.height,
                child: VideoPlayer(_controller!),
              ),
            )
          else
            Image.asset(program.imageAsset, fit: BoxFit.cover),
          ColoredBox(color: Colors.black.withValues(alpha: 0.25)),
          if (_pausedByTap)
            Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withValues(alpha: 0.6),
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  size: 36,
                  color: Colors.white,
                ),
              ),
            ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 34,
            child: SafeArea(
              top: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    program.tag,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.9,
                      color: brand.accent,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    program.title,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    program.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                  const SizedBox(height: 14),
                  PressableScale(
                    onTap: () {
                      AppHaptics.light();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ClassDetailScreen(program: program),
                        ),
                      );
                    },
                    child: Container(
                      height: 46,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: brand.accent,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: Text(
                          'Ver detalles y planes',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w900,
                            color: brand.background,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
