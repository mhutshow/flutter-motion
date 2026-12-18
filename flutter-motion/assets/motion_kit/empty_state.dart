import 'package:flutter/material.dart';

import 'live_glyph.dart';
import 'motion.dart';
import 'motion_colors.dart';

/// What a screen shows when it has nothing yet: an icon that plays once as
/// it arrives, a title, one line saying how things get here, and optionally
/// the button that fixes it. Centred in whatever space it is given.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    this.glyph,
    this.icon,
    this.message,
    this.action,
  });

  final String title;
  final Glyph? glyph;
  final IconData? icon;
  final String? message;

  /// Usually a button: "Start a job", "See open orders".
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: arriveInTurn([
            if (glyph != null || icon != null)
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: c.muted,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: glyph != null
                      ? LiveGlyph(
                          glyph!,
                          size: 30,
                          color: c.foreground,
                          arrive: 2,
                        )
                      : Icon(icon, size: 30, color: c.foreground),
                ),
              ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.3,
                color: c.foreground,
              ),
            ),
            if (message != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  message!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.4,
                    color: c.mutedForeground,
                  ),
                ),
              ),
            if (action != null)
              Padding(padding: const EdgeInsets.only(top: 22), child: action),
          ]),
        ),
      ),
    );
  }
}
