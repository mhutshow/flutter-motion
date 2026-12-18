// A to-do list: ticks that draw, lines that strike through, rows that
// slide aside for actions, and an add button that blooms.
import 'package:flutter/material.dart';

import '../motion_kit/motion_kit.dart';
import 'parts.dart';

class _Task {
  _Task(this.id, this.title, this.note, {this.done = false}) : settled = done;
  final int id;
  final String title, note;
  bool done;

  /// A ticked task stays in "To do" for a moment, then settles into "Done".
  bool settled;
  bool flagged = false;
  bool leaving = false;
}

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});
  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  final _tasks = [
    _Task(1, 'Send the venue deposit', 'Before noon'),
    _Task(2, 'Pick up the cake', 'Corner Bakery, 4 pm'),
    _Task(3, 'Confirm the playlist', 'With Ines'),
    _Task(4, 'Print the place cards', 'Nine names'),
    _Task(5, 'Charge the speaker', 'It was flat last time'),
    _Task(6, 'Book a table for nine', 'Saturday', done: true),
    _Task(7, 'Order balloons', 'Done yesterday', done: true),
  ];
  int _next = 8;
  int _tab = 0;

  List<_Task> get _shown => switch (_tab) {
    0 => _tasks.where((t) => !t.settled).toList(),
    1 => _tasks.where((t) => t.done).toList(),
    _ => _tasks,
  };

  void _add(String title, String note) {
    setState(() => _tasks.insert(0, _Task(_next++, title, note)));
  }

  void _remove(_Task t) {
    setState(() => t.leaving = true);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final live = _tasks.where((t) => !t.leaving).toList();
    final done = live.where((t) => t.done).length;
    final shown = _shown;
    return Scaffold(
      floatingActionButton: BloomFab(
        actions: [
          BloomAction(
            label: 'Task',
            glyph: Glyph.pencil,
            onTap: () => _add('Write the toast', 'Two minutes, no more'),
          ),
          BloomAction(
            label: 'Reminder',
            glyph: Glyph.bell,
            onTap: () => _add('Call the florist', 'Tomorrow, 9 am'),
          ),
          BloomAction(
            label: 'Photo',
            glyph: Glyph.camera,
            onTap: () => _add('Photo of the seating plan', 'From the venue'),
          ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 140),
          children: [
            ...arriveInTurn([
              const Align(alignment: Alignment.centerLeft, child: BackRound()),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Thursday',
                          style: context.caption.copyWith(fontSize: 15),
                        ),
                        Text("Nina's birthday", style: context.display),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      ProgressRing(
                        value: live.isEmpty ? 0 : done / live.length,
                        size: 46,
                      ),
                      const SizedBox(height: 6),
                      PopOnChange(
                        value: done,
                        child: Text(
                          '$done of ${live.length}',
                          style: context.figures.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: c.mutedForeground,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 18),
              SlidingSegments(
                labels: const ['To do', 'Done', 'All'],
                index: _tab,
                onChanged: (i) {
                  FadeSlideIn.arriveAgain(context);
                  setState(() {
                    _tab = i;
                    for (final t in _tasks) {
                      t.settled = t.done;
                    }
                  });
                },
              ),
              const SizedBox(height: 16),
            ]),
            if (shown.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 60),
                child: EmptyState(
                  key: ValueKey('empty$_tab'),
                  glyph: _tab == 1 ? Glyph.steps : Glyph.seal,
                  title: _tab == 1 ? 'Nothing done yet' : 'All done',
                  message: _tab == 1
                      ? 'Tick something off and it lands here.'
                      : 'Everything for the party is ready.',
                ),
              )
            else
              ...arriveInTurn([
                for (final t in shown)
                  _Row(
                    key: ValueKey('$_tab-${t.id}'),
                    task: t,
                    onToggle: () => setState(() {
                      t.done = !t.done;
                      if (!t.done) t.settled = false;
                    }),
                    onFlag: () => setState(() => t.flagged = !t.flagged),
                    onDelete: () => _remove(t),
                    onGone: () => setState(() => _tasks.remove(t)),
                    // In "To do" a ticked row stays a moment, then leaves.
                    leaveWhenDone: _tab == 0,
                    onSettled: () => setState(() => t.settled = true),
                  ),
              ]),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.task,
    required this.onToggle,
    required this.onFlag,
    required this.onDelete,
    required this.onGone,
    required this.leaveWhenDone,
    required this.onSettled,
  });
  final _Task task;
  final VoidCallback onToggle, onFlag, onDelete, onGone, onSettled;
  final bool leaveWhenDone;

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final t = task;
    final settling = leaveWhenDone && t.done && !t.leaving;
    return TweenAnimationBuilder<double>(
      // Collapses when deleted, then tells the list it has gone. A ticked
      // row waits first (the wait is part of the run, so there is no timer)
      // so the tick and the strike are seen before it leaves.
      tween: Tween(end: t.leaving || settling ? 0 : 1),
      duration: reduceMotionOf(context)
          ? Duration.zero
          : settling
          ? const Duration(milliseconds: 1200)
          : MotionTokens.normal,
      curve: settling
          ? const Interval(0.72, 1, curve: Curves.easeInOutCubic)
          : Curves.easeInOutCubic,
      onEnd: t.leaving
          ? onGone
          : settling
          ? onSettled
          : null,
      builder: (context, v, child) => ClipRect(
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: v,
          child: Opacity(opacity: v, child: child),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: SwipeActions(
          actions: [
            SwipeAction(
              label: t.flagged ? 'Remove flag' : 'Flag',
              icon: const Icon(Icons.flag_rounded),
              color: const Color(0xFFF59E0B),
              onTap: onFlag,
            ),
            SwipeAction(
              label: 'Delete',
              icon: const LiveGlyph(Glyph.trash, size: 22, color: Colors.white),
              color: c.destructive,
              onTap: onDelete,
            ),
          ],
          child: Pressable(
            onTap: onToggle,
            haptic: true,
            child: Panel(
              radius: 20,
              padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
              child: Row(
                children: [
                  CheckMark(done: t.done, size: 26),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        StrikeText(
                          t.title,
                          struck: t.done,
                          style: context.body.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                          struckColor: c.mutedForeground,
                        ),
                        const SizedBox(height: 2),
                        Text(t.note, style: context.caption),
                      ],
                    ),
                  ),
                  AnimatedScale(
                    scale: t.flagged ? 1 : 0,
                    duration: MotionTokens.normal,
                    curve: MotionTokens.spring,
                    child: const Icon(
                      Icons.flag_rounded,
                      color: Color(0xFFF59E0B),
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
