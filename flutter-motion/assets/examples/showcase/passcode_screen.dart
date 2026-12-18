// A passcode screen: a headline that arrives word by word, dots that pop
// as they fill, a shake for the wrong code, and a fade-through into the
// app when it is right. The code is 2580.
import 'package:flutter/material.dart';

import '../motion_kit/motion_kit.dart';
import 'parts.dart';
import 'wallet_screen.dart';

class PasscodeScreen extends StatefulWidget {
  const PasscodeScreen({super.key, this.code = '2580'});
  final String code;

  @override
  State<PasscodeScreen> createState() => _PasscodeScreenState();
}

class _PasscodeScreenState extends State<PasscodeScreen> {
  String _entered = '';
  int _wrong = 0;
  bool _ok = false;

  void _digit(int n) {
    if (_ok || _entered.length >= widget.code.length) return;
    setState(() => _entered += '$n');
    if (_entered.length < widget.code.length) return;
    if (_entered == widget.code) {
      Haptics.success();
      setState(() => _ok = true);
    } else {
      Haptics.warning();
      setState(() {
        _wrong++;
        _entered = '';
      });
    }
  }

  void _enter() {
    Navigator.of(context).pushReplacement(
      MotionRoute<void>.fadeThrough((_) => const WalletScreen()),
    );
    TopBanner.show(
      context,
      title: 'Signed in',
      message: 'This iPhone · just now',
      leading: const LiveGlyph(Glyph.lock, arrive: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 8, 28, 16),
          child: Column(
            children: [
              const Align(alignment: Alignment.centerLeft, child: BackRound()),
              const Spacer(),
              FadeSlideIn(
                child: Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _ok ? c.success : c.primary,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: SwapIn(
                    child: _ok
                        ? IconTheme(
                            key: const ValueKey('ok'),
                            data: const IconThemeData(color: Colors.white),
                            child: const _DrawnTick(),
                          )
                        : LiveGlyph(
                            Glyph.lock,
                            key: const ValueKey('lock'),
                            size: 28,
                            color: c.onPrimary,
                            arrive: 3,
                            play: _wrong,
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              WordReveal(
                'Welcome back, Maya',
                alignment: WrapAlignment.center,
                delay: const Duration(milliseconds: 200),
                style: context.display,
              ),
              const SizedBox(height: 8),
              SwapIn(
                child: Text(
                  _ok
                      ? 'That is the one'
                      : _wrong == 0
                      ? 'Enter your passcode'
                      : 'That code did not match. Try again.',
                  key: ValueKey('$_ok$_wrong'),
                  style: context.caption.copyWith(
                    fontSize: 15,
                    color: _wrong > 0 && !_ok ? c.destructive : null,
                  ),
                ),
              ),
              const SizedBox(height: 30),
              // When the dots have turned green, move on.
              TweenAnimationBuilder<double>(
                tween: Tween(end: _ok ? 1 : 0),
                duration: const Duration(milliseconds: 900),
                onEnd: _ok ? _enter : null,
                builder: (context, _, child) => child!,
                child: PinDots(
                  length: widget.code.length,
                  filled: _entered.length,
                  error: _wrong,
                  success: _ok,
                  size: 18,
                ),
              ),
              const Spacer(),
              FadeSlideIn(
                index: 4,
                child: NumberPad(
                  onDigit: _digit,
                  onDelete: () {
                    if (_entered.isNotEmpty && !_ok) {
                      setState(
                        () => _entered = _entered.substring(
                          0,
                          _entered.length - 1,
                        ),
                      );
                    }
                  },
                  corner: Text(
                    'Forgot?',
                    style: context.caption.copyWith(fontSize: 14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DrawnTick extends StatefulWidget {
  const _DrawnTick();
  @override
  State<_DrawnTick> createState() => _DrawnTickState();
}

class _DrawnTickState extends State<_DrawnTick> {
  bool _on = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _on = true);
    });
  }

  @override
  Widget build(BuildContext context) =>
      CheckMark(done: _on, size: 34, border: false);
}
