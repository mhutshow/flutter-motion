import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';

import 'motion_colors.dart';
import 'live_glyph.dart';
import 'motion.dart';

/// What the hold-to-talk bar needs from a microphone. The kit ships only
/// this interface so it has no plugin dependencies: implement it with the
/// app's recorder (for example the `record` package: start an AAC file in the
/// temp folder, map `onAmplitudeChanged` dBFS to 0..1, stop, cancel).
/// Tests hand the bar a pretend one.
abstract class HoldRecorder {
  Future<bool> hasPermission();

  /// Starts recording and returns the file being written.
  Future<String> start();

  /// Loudness, 0 (silence) to 1, a few times a second while recording.
  Stream<double> get levels;

  /// Stops and returns the finished file, or null when nothing was kept.
  Future<String?> stop();

  /// Stops and throws the recording away.
  Future<void> cancel();

  void dispose();
}

/// Longest note the bar will record before it stops by itself.
const maxVoiceNote = Duration(seconds: 90);

/// Minutes and seconds, like 1:07.
String formatClock(Duration d) {
  final s = d.inSeconds < 0 ? 0 : d.inSeconds;
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

enum _Talk { idle, recording, saving, saved, denied }

/// Shortest hold that counts as a note; anything less is a slip of the thumb.
const minHoldToTalk = Duration(milliseconds: 700);

/// The dark bar at the top of the Capture sheet. Hold it to record a voice
/// note; let go and it is saved. The bar itself shows listening, then the
/// result, so nothing else opens.
class HoldToTalkBar extends StatefulWidget {
  const HoldToTalkBar({
    super.key,
    required this.recorder,
    required this.onRecorded,
    required this.savedTitle,
    this.onTap,
    this.onOpenSaved,
    this.onOpenSettings,
    this.now = DateTime.now,
  });

  final HoldRecorder recorder;

  /// Saves the finished file. Throw to show "couldn't save".
  final Future<void> Function(String path, Duration length) onRecorded;

  /// Shown once saved, e.g. "Added to Kitchen repaint".
  final String savedTitle;

  /// A plain tap, for people who can't or would rather not hold.
  final VoidCallback? onTap;
  final VoidCallback? onOpenSaved;
  final VoidCallback? onOpenSettings;

  /// The clock used to time a hold. Tests pass their own.
  final DateTime Function() now;

  @override
  State<HoldToTalkBar> createState() => _HoldToTalkBarState();
}

class _HoldToTalkBarState extends State<HoldToTalkBar> {
  _Talk _state = _Talk.idle;
  final _levels = <double>[];
  DateTime? _startedAt;
  StreamSubscription<double>? _levelSub;
  Timer? _tick;
  Duration _elapsed = Duration.zero;
  Duration _savedLength = Duration.zero;

  bool _holding = false;
  bool _started = false;
  bool _willCancel = false;
  String? _hint;

  @override
  void dispose() {
    _tick?.cancel();
    _levelSub?.cancel();
    if (_started) widget.recorder.cancel().ignore();
    super.dispose();
  }

  Duration get _held {
    final t = _startedAt;
    return t == null ? Duration.zero : widget.now().difference(t);
  }

  Future<void> _holdStart() async {
    if (_state == _Talk.recording || _state == _Talk.saving) return;
    _holding = true;
    _willCancel = false;
    final rec = widget.recorder;
    try {
      if (!await rec.hasPermission()) {
        _holding = false;
        if (mounted) setState(() => _state = _Talk.denied);
        return;
      }
      await rec.start();
    } catch (_) {
      _holding = false;
      if (mounted) setState(() => _hint = 'Couldn\'t start the microphone');
      return;
    }
    _started = true;
    if (!mounted) return;
    Haptics.medium();
    _levels.clear();
    _startedAt = widget.now();
    _levelSub = rec.levels.listen((v) {
      if (mounted) setState(() => _levels.add(v));
    });
    _tick = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!mounted) return;
      setState(() => _elapsed = _held);
      if (_held >= maxVoiceNote) _holdEnd();
    });
    setState(() {
      _elapsed = Duration.zero;
      _hint = null;
      _state = _Talk.recording;
    });
    // The thumb came off while the microphone was still waking up.
    if (!_holding) _holdEnd();
  }

  void _holdMove(Offset fromStart) {
    final cancel = fromStart.dy < -56;
    if (cancel != _willCancel && _state == _Talk.recording) {
      Haptics.selection();
      setState(() => _willCancel = cancel);
    }
  }

  Future<void> _holdEnd() async {
    _holding = false;
    if (!_started || _state != _Talk.recording) return;
    _started = false;
    _tick?.cancel();
    // Not awaited: there is nothing to wait for, and the mic must stop now.
    _levelSub?.cancel().ignore();
    final length = _held > maxVoiceNote ? maxVoiceNote : _held;
    final rec = widget.recorder;

    if (_willCancel || length < minHoldToTalk) {
      final slip = !_willCancel;
      await rec.cancel().catchError((_) {});
      if (!mounted) return;
      setState(() {
        _state = _Talk.idle;
        _willCancel = false;
        _hint = slip ? 'Keep holding while you talk' : 'Thrown away';
      });
      return;
    }

    setState(() => _state = _Talk.saving);
    try {
      final path = await rec.stop();
      if (path == null) throw StateError('no recording');
      await widget.onRecorded(path, length);
      if (!mounted) return;
      Haptics.success();
      setState(() {
        _savedLength = length;
        _state = _Talk.saved;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _state = _Talk.idle;
        _hint = 'Couldn\'t save. Check free space and try again';
      });
    }
  }

  void _tap() {
    switch (_state) {
      case _Talk.denied:
        widget.onOpenSettings?.call();
      case _Talk.saved:
        widget.onOpenSaved?.call();
      case _Talk.idle:
        widget.onTap?.call();
      case _Talk.recording || _Talk.saving:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final reduce = reduceMotionOf(context);
    final recording = _state == _Talk.recording;
    final swap = reduce ? Duration.zero : const Duration(milliseconds: 260);

    final Color dot = switch (_state) {
      _Talk.recording => _willCancel ? c.mutedForeground : c.destructive,
      _Talk.saved => c.success,
      _ => c.onPrimary.withValues(alpha: 0.14),
    };

    final Widget body = switch (_state) {
      _Talk.recording => _Listening(
        key: const ValueKey('listening'),
        elapsed: _elapsed,
        levels: _levels,
        cancel: _willCancel,
        color: c.onPrimary,
      ),
      _Talk.saving => _Lines(
        key: const ValueKey('saving'),
        title: 'Saving',
        sub: 'Voice note, ${formatClock(_elapsed)}',
        color: c.onPrimary,
      ),
      _Talk.saved => _Lines(
        key: const ValueKey('saved'),
        title: widget.savedTitle,
        sub: 'Voice note, ${formatClock(_savedLength)}. Hold to add another',
        color: c.onPrimary,
      ),
      _Talk.denied => _Lines(
        key: const ValueKey('denied'),
        title: 'Microphone is off',
        sub: 'Tap to turn it on in Settings',
        color: c.onPrimary,
      ),
      _Talk.idle => _Lines(
        key: ValueKey('idle$_hint'),
        title: 'Hold to talk',
        sub: _hint ?? 'Saved as a voice note',
        color: c.onPrimary,
      ),
    };

    return Semantics(
      button: true,
      label: switch (_state) {
        _Talk.recording => 'Recording. Let go to save',
        _Talk.saved => '${widget.savedTitle}. Open the note',
        _Talk.denied => 'Microphone is off. Open Settings',
        _ => 'Hold to talk. Tap for the full recorder',
      },
      onTap: _tap,
      child: RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        gestures: {
          LongPressGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
                () => LongPressGestureRecognizer(
                  duration: const Duration(milliseconds: 180),
                ),
                (r) => r
                  ..onLongPressStart = ((_) => _holdStart())
                  ..onLongPressMoveUpdate = ((d) =>
                      _holdMove(d.localOffsetFromOrigin))
                  ..onLongPressEnd = ((_) => _holdEnd())
                  ..onLongPressCancel = _holdEnd,
              ),
          TapGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
                TapGestureRecognizer.new,
                (r) => r..onTap = _tap,
              ),
        },
        child: AnimatedScale(
          scale: recording && !reduce ? 1.02 : 1,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: Container(
            height: 72,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: c.primary,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: swap,
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: swap,
                      child: _state == _Talk.saved
                          ? MotionIcon(
                              CupertinoIcons.checkmark_alt,
                              key: const ValueKey('tick'),
                              size: 22,
                              color: c.onPrimary,
                            )
                          : LiveGlyph(
                              Glyph.mic,
                              key: const ValueKey('mic'),
                              size: 22,
                              color: c.onPrimary,
                              selected: recording,
                              play: recording,
                              playOnPress: false,
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: swap,
                    switchInCurve: Curves.easeOutCubic,
                    transitionBuilder: (child, a) => FadeTransition(
                      opacity: a,
                      child: SlideTransition(
                        position: Tween(
                          begin: const Offset(0, 0.25),
                          end: Offset.zero,
                        ).animate(a),
                        child: child,
                      ),
                    ),
                    layoutBuilder: (current, previous) => Stack(
                      alignment: Alignment.centerLeft,
                      children: [...previous, ?current],
                    ),
                    child: body,
                  ),
                ),
                if (_state == _Talk.saved && widget.onOpenSaved != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: MotionIcon(
                      CupertinoIcons.chevron_right,
                      size: 16,
                      color: c.onPrimary.withValues(alpha: 0.6),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Lines extends StatelessWidget {
  const _Lines({
    super.key,
    required this.title,
    required this.sub,
    required this.color,
  });

  final String title;
  final String sub;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          sub,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 13, color: color.withValues(alpha: 0.62)),
        ),
      ],
    );
  }
}

class _Listening extends StatelessWidget {
  const _Listening({
    super.key,
    required this.elapsed,
    required this.levels,
    required this.cancel,
    required this.color,
  });

  final Duration elapsed;
  final List<double> levels;
  final bool cancel;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              cancel ? 'Let go to throw away' : 'Listening',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: color.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              formatClock(elapsed),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: color,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const Spacer(),
            if (!cancel)
              Text(
                'Slide up to cancel',
                style: TextStyle(
                  fontSize: 11,
                  color: color.withValues(alpha: 0.45),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 22,
          width: double.infinity,
          child: CustomPaint(
            painter: _BarsPainter(
              levels: List.of(levels),
              color: color.withValues(alpha: cancel ? 0.3 : 1),
            ),
          ),
        ),
      ],
    );
  }
}

/// Newest sound on the right; older bars slide left and fall off the edge.
class _BarsPainter extends CustomPainter {
  _BarsPainter({required this.levels, required this.color});

  final List<double> levels;
  final Color color;

  static const _step = 5.0;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    final rest = Paint()
      ..color = color.withValues(alpha: color.a * 0.25)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    final slots = (size.width / _step).floor();
    final mid = size.height / 2;
    final first = math.max(0, levels.length - slots);
    final shown = levels.length - first;
    for (var i = 0; i < slots; i++) {
      final x = i * _step + 1.2;
      if (i < shown) {
        final h = math.max(2.0, levels[first + i] * size.height);
        canvas.drawLine(Offset(x, mid - h / 2), Offset(x, mid + h / 2), paint);
      } else {
        canvas.drawLine(Offset(x, mid - 1), Offset(x, mid + 1), rest);
      }
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) =>
      old.levels.length != levels.length || old.color != color;
}
