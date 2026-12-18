// A money home screen: a balance that rolls, a chart that draws itself,
// bars that grow, and a "slide to send" that becomes its result.
import 'package:flutter/material.dart';

import '../motion_kit/motion_kit.dart';
import 'parts.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});
  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  static const _lines = <List<double>>[
    [42.0, 44, 41, 47, 46, 52, 50, 58, 61, 59, 66, 72],
    [30.0, 36, 33, 45, 40, 38, 52, 49, 60, 57, 68, 72],
    [12.0, 18, 26, 22, 34, 41, 38, 50, 47, 62, 66, 72],
  ];
  static const _change = [
    '+2.4% this week',
    '+8.1% this month',
    '+31% this year',
  ];
  static const _spend = <List<double>>[
    [38.0, 64, 22, 85, 47, 120, 58],
    [310.0, 280, 420, 365],
    [1200.0, 980, 1420, 1100, 1650, 1380],
  ];
  static const _spendLabels = [
    ['M', 'T', 'W', 'T', 'F', 'S', 'S'],
    ['W1', 'W2', 'W3', 'W4'],
    ['Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'],
  ];

  int _balance = 0;
  int _range = 0;
  int _bar = 5;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    // Start from zero so the balance rolls up as the screen arrives.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _balance = 1248050);
    });
  }

  Future<void> _send() async {
    final sent = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const _SendSheet(),
    );
    if (sent != null && mounted) setState(() => _balance -= sent);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    return Scaffold(
      extendBody: true,
      bottomNavigationBar: FloatingTabBar(
        index: _tab,
        onSelect: (i) => setState(() => _tab = i),
        destinations: const [
          TabDestination(label: 'Home', glyph: Glyph.home),
          TabDestination(label: 'Cards', glyph: Glyph.card),
          TabDestination(label: 'Activity', glyph: Glyph.report),
          TabDestination(label: 'You', glyph: Glyph.person),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
          children: arriveInTurn([
            Row(
              children: [
                const Avatar('MR'),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Good evening', style: context.caption),
                      Text('Maya Reyes', style: context.heading),
                    ],
                  ),
                ),
                RoundButton(
                  label: 'Alerts',
                  onTap: () => TopBanner.show(
                    context,
                    title: 'Leo paid you back',
                    message: '\$18.00 for dinner on Friday',
                    leading: const LiveGlyph(Glyph.coin, arrive: 2),
                  ),
                  child: const LiveGlyph(Glyph.bell, size: 21),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Sheen(
              borderRadius: BorderRadius.circular(30),
              child: Container(
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 14),
                decoration: BoxDecoration(
                  color: c.primary,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total balance',
                      style: context.caption.copyWith(
                        color: c.onPrimary.withValues(alpha: 0.6),
                      ),
                    ),
                    const SizedBox(height: 6),
                    AnimatedNumber(
                      value: _balance,
                      format: money,
                      duration: const Duration(milliseconds: 900),
                      style: context.figures.copyWith(
                        fontSize: 40,
                        height: 1.1,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -1.4,
                        color: c.onPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SwapIn(
                      child: Container(
                        key: ValueKey(_range),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF34D399)
                              .withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _change[_range],
                          style: context.caption.copyWith(
                            color: const Color(0xFF6EE7B7),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    LiveLine(
                      values: _lines[_range],
                      height: 96,
                      color: c.onPrimary,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            SlidingSegments(
              labels: const ['Week', 'Month', 'Year'],
              index: _range,
              onChanged: (i) => setState(() {
                _range = i;
                _bar = _spend[i].length - 2;
              }),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _Action('Send', Glyph.send, _send),
                _Action('Request', Glyph.envelope, () {}),
                _Action('Top up', Glyph.plus, () {}),
                _Action('Split', Glyph.people, () {}),
              ],
            ),
            const SizedBox(height: 22),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Spending', style: context.heading),
                  const SizedBox(height: 2),
                  Text('Tap a bar to see the day', style: context.caption),
                  const SizedBox(height: 10),
                  LiveBars(
                    values: _spend[_range],
                    labels: _spendLabels[_range],
                    selected: _bar,
                    onSelect: (i) => setState(() => _bar = i),
                    format: (v) => '\$${v.round()}',
                    height: 150,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Text('Recent', style: context.heading),
            const SizedBox(height: 10),
            const _Payment('Corner Bakery', 'Today, 8:12', -640, Glyph.bag),
            const _Payment('Leo Tan', 'Yesterday', 1800, Glyph.person),
            const _Payment('City Transit', 'Yesterday', -275, Glyph.pin),
            const _Payment('Studio rent', 'Monday', -86000, Glyph.home),
          ]),
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action(this.label, this.glyph, this.onTap);
  final String label;
  final Glyph glyph;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    scale: 0.9,
    haptic: true,
    onTap: onTap,
    semanticLabel: label,
    child: Column(
      children: [
        Container(
          width: 62,
          height: 62,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: cardColor(context),
            shape: BoxShape.circle,
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A000000),
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: LiveGlyph(glyph, size: 24),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: context.caption.copyWith(color: context.mc.foreground),
        ),
      ],
    ),
  );
}

class _Payment extends StatelessWidget {
  const _Payment(this.name, this.when, this.cents, this.glyph);
  final String name, when;
  final int cents;
  final Glyph glyph;

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Pressable(
        onTap: () {},
        child: Panel(
          radius: 20,
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.muted.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: LiveGlyph(glyph, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: context.body.copyWith(fontWeight: FontWeight.w600),
                    ),
                    Text(when, style: context.caption),
                  ],
                ),
              ),
              Text(
                cents > 0 ? '+${money(cents)}' : money(cents),
                style: context.figures.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: cents > 0 ? c.success : c.foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SendSheet extends StatefulWidget {
  const _SendSheet();
  @override
  State<_SendSheet> createState() => _SendSheetState();
}

class _SendSheetState extends State<_SendSheet> {
  static const _amounts = [2000, 5000, 10000];
  int _pick = 1;

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    return Container(
      margin: const EdgeInsets.all(10),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        20 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        color: cardColor(context),
        borderRadius: BorderRadius.circular(34),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: arriveInTurn([
          Container(
            width: 38,
            height: 5,
            decoration: BoxDecoration(
              color: c.foreground.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(height: 18),
          const Avatar('LT', size: 60, color: Color(0xFF3D6FB0)),
          const SizedBox(height: 10),
          Text('Send to Leo Tan', style: context.heading),
          const SizedBox(height: 14),
          AnimatedNumber(
            value: _amounts[_pick],
            format: money,
            style: context.figures.copyWith(
              fontSize: 46,
              fontWeight: FontWeight.w700,
              letterSpacing: -1.6,
              color: c.foreground,
            ),
          ),
          const SizedBox(height: 14),
          SlidingSegments(
            labels: const ['\$20', '\$50', '\$100'],
            index: _pick,
            onChanged: (i) => setState(() => _pick = i),
          ),
          const SizedBox(height: 18),
          SlideToConfirm(
            label: 'Slide to send',
            onConfirmed: () async {
              final nav = Navigator.of(context);
              final amount = _amounts[_pick];
              // Stands in for the network call.
              await Future<void>.delayed(const Duration(milliseconds: 700));
              // Leave the result on screen a moment, then hand it back.
              Future<void>.delayed(
                const Duration(milliseconds: 1300),
                () => nav.canPop() ? nav.pop(amount) : null,
              );
              return 'Sent to Leo';
            },
          ),
        ]),
      ),
    );
  }
}
