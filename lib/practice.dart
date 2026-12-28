import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'study.dart';

// A practice session has a stable order even while correct answers remove
// lessons from the list of mistakes.
Future<void> practice(
  BuildContext context,
  Study study,
  List<Lesson> lessons,
) async {
  if (lessons.isEmpty) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => Practice(study, List.of(lessons)),
  );
}

class Practice extends StatefulWidget {
  final Study study;
  final List<Lesson> items;
  const Practice(this.study, this.items, {super.key});
  @override
  State<Practice> createState() => _PracticeState();
}

class _PracticeState extends State<Practice> {
  int? selected;
  int page = 0;
  int earned = 0;
  @override
  Widget build(BuildContext context) {
    final study = widget.study;
    final l = widget.items[page];
    final success = selected == l.answer;
    final next = page + 1 < widget.items.length;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.items.length == 1
                        ? l.topic
                        : 'שאלה ${page + 1} מתוך ${widget.items.length}',
                    style: TextStyle(
                      color: l.accent,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'סגירה',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            Text(
              l.question,
              style: const TextStyle(
                fontSize: 23,
                height: 1.28,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 18),
            for (int i = 0; i < l.options.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Builder(
                  builder: (_) {
                    final color = selected == null
                        ? line
                        : i == l.answer
                        ? mint
                        : i == selected
                        ? coral
                        : line;
                    return Material(
                      color: color == line
                          ? ink.withValues(alpha: .42)
                          : color.withValues(alpha: .09),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: color, width: 1.4),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        key: ValueKey('answer$i'),
                        onTap: selected != null
                            ? null
                            : () {
                                HapticFeedback.selectionClick();
                                final isNew = !study.correct.contains(l.id);
                                final ok = study.check(l, i);
                                setState(() {
                                  selected = i;
                                  earned = isNew && ok ? 10 : 0;
                                });
                              },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 15,
                            horizontal: 15,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                selected != null && i == l.answer
                                    ? Icons.check_circle_rounded
                                    : selected == i
                                    ? Icons.cancel_rounded
                                    : Icons.circle_outlined,
                                color: color == line ? soft : color,
                                size: 23,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  l.options[i],
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            if (selected != null) ...[
              const SizedBox(height: 6),
              Semantics(
                liveRegion: true,
                child: Text(
                  success
                      ? (earned > 0 ? 'נכון! קיבלת 10 נקודות' : 'תשובה נכונה!')
                      : 'כמעט. הנה ההסבר',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: success ? mint : coral,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(l.why, style: const TextStyle(fontSize: 17, height: 1.4)),
              const SizedBox(height: 17),
              FilledButton(
                key: const ValueKey('quizDone'),
                onPressed: () {
                  if (next) {
                    setState(() {
                      page++;
                      selected = null;
                    });
                  } else {
                    Navigator.pop(context);
                  }
                },
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  backgroundColor: l.accent,
                  foregroundColor: ink,
                ),
                child: Text(
                  next ? 'לשאלה הבאה' : 'סיום התרגול',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                  ),
                ),
              ),
              if (!success)
                TextButton(
                  key: const ValueKey('retry'),
                  onPressed: () => setState(() => selected = null),
                  child: const Text('לנסות שוב'),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
