import 'package:material_ui/material_ui.dart';

import 'study.dart';
import 'practice.dart';

const heading = TextStyle(
  fontSize: 30,
  height: 1.25,
  fontWeight: FontWeight.w800,
);
const section = TextStyle(fontSize: 21, fontWeight: FontWeight.w700);
const detail = TextStyle(fontSize: 15, color: soft);

class Library extends StatefulWidget {
  final Study study;
  final ValueChanged<Lesson> open;
  final bool bookmarks, autoFocus;
  final VoidCallback explore;
  const Library(
    this.study,
    this.open, {
    super.key,
    required this.bookmarks,
    required this.autoFocus,
    required this.explore,
  });
  @override
  State<Library> createState() => _LibraryState();
}

class _LibraryState extends State<Library> {
  final search = TextEditingController();
  int filter = 0;
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.study;
    final saved = widget.bookmarks;
    final names = saved ? ['שמורים', 'אהבתי', 'לצפייה חוזרת'] : labels;
    final results = s.all.where((l) {
      if (saved) {
        if (![s.saved, s.liked, s.seen][filter].contains(l.id)) return false;
      } else if (filter != 0 && l.course != filter) {
        return false;
      }
      return l.matches(search.text);
    }).toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 15, 18, 0),
      child: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        saved ? 'הספרייה שלי' : 'כל הנושאים',
                        style: heading,
                      ),
                    ),
                    Image.asset('assets/mark.png', width: 44),
                  ],
                ),
                const SizedBox(height: 17),
                if (!saved)
                  TextField(
                    key: const ValueKey('search'),
                    controller: search,
                    autofocus: widget.autoFocus,
                    onChanged: (_) => setState(() {}),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search_rounded, color: soft),
                      suffixIcon: search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'ניקוי החיפוש',
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () => setState(search.clear),
                            ),
                      hintText: 'חיפוש נושא, מושג או שאלה',
                      hintStyle: detail,
                      filled: true,
                      fillColor: panel,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    for (int i = 0; i < names.length; i++)
                      ChoiceChip(
                        key: ValueKey('filter$i'),
                        label: Text(names[i]),
                        showCheckmark: false,
                        selected: i == filter,
                        onSelected: (_) => setState(() => filter = i),
                        shape: const StadiumBorder(),
                        backgroundColor: panel,
                        selectedColor: i == 2 ? lilac : mint,
                        side: BorderSide.none,
                        labelStyle: TextStyle(
                          color: i == filter ? ink : Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (results.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      results.length == 1
                          ? 'סרטון אחד'
                          : '${results.length} סרטונים',
                      style: detail,
                    ),
                  ),
              ],
            ),
          ),
          if (results.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 64),
                child: Column(
                  children: [
                    Icon(
                      saved
                          ? [
                              Icons.bookmark_border_rounded,
                              Icons.favorite_border_rounded,
                              Icons.history_rounded,
                            ][filter]
                          : Icons.search_off_rounded,
                      size: 54,
                      color: soft,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      saved
                          ? [
                              'עדיין אין סרטונים שמורים',
                              'עדיין לא סימנת לייק',
                              'כאן יופיעו סרטונים שראית',
                            ][filter]
                          : 'לא נמצאו סרטונים',
                      style: section,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    if (saved)
                      TextButton(
                        onPressed: widget.explore,
                        child: const Text('לכל הנושאים'),
                      )
                    else
                      TextButton(
                        onPressed: () => setState(() {
                          search.clear();
                          filter = 0;
                        }),
                        child: const Text('הצגת כל הסרטונים'),
                      ),
                  ],
                ),
              ),
            ),
          SliverList.builder(
            itemCount: results.length,
            itemBuilder: (_, i) {
              final l = results[i];
              return LessonRow(
                l,
                s,
                widget.open,
                onSave: () => setState(() => s.save(l.id)),
              );
            },
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }
}

class LessonRow extends StatelessWidget {
  final Lesson l;
  final Study study;
  final ValueChanged<Lesson> open;
  final VoidCallback? onSave;
  const LessonRow(this.l, this.study, this.open, {super.key, this.onSave});
  @override
  Widget build(BuildContext context) {
    final saved = study.saved.contains(l.id);
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: line)),
      ),
      child: InkWell(
        key: ValueKey('lesson${l.id}'),
        onTap: () => open(l),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              Container(
                width: 88,
                height: 78,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: line),
                  color: panel,
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      l.poster,
                      fit: BoxFit.cover,
                      alignment: const Alignment(0, -.4),
                      excludeFromSemantics: true,
                    ),
                    Align(
                      alignment: Alignment.bottomLeft,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.black87,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 2,
                        ),
                        child: const Text(
                          '0:20',
                          textDirection: TextDirection.ltr,
                          style: TextStyle(fontSize: 11),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      labels[l.course],
                      style: TextStyle(
                        color: l.accent,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      l.topic,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                      ),
                    ),
                    Text(l.title, style: detail),
                    if (study.seen.contains(l.id))
                      const Text(
                        '✓ צפית',
                        style: TextStyle(color: mint, fontSize: 12),
                      ),
                  ],
                ),
              ),
              if (onSave != null)
                IconButton(
                  onPressed: onSave,
                  tooltip: saved ? 'הסרה מהשמורים' : 'שמירה',
                  icon: Icon(
                    saved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: saved ? gold : soft,
                  ),
                )
              else
                const Icon(Icons.play_circle_fill_rounded, color: mint),
            ],
          ),
        ),
      ),
    );
  }
}

class Dashboard extends StatelessWidget {
  final Study s;
  final ValueChanged<Lesson> open;
  const Dashboard(this.s, this.open, {super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: s,
    builder: (context, _) {
      final review = s.all.where((l) => s.missed.contains(l.id)).toList();
      final now = DateTime.now();
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
        children: [
          Row(
            children: [
              const Expanded(child: Text('ההתקדמות שלי', style: heading)),
              IconButton(
                tooltip: 'על האפליקציה',
                icon: const Icon(Icons.info_outline_rounded, color: soft),
                onPressed: () => showAboutDialog(
                  context: context,
                  applicationName: 'MathTok',
                  applicationVersion: '1.0.0',
                  applicationIcon: Image.asset('assets/mark.png', width: 42),
                  children: [
                    const Text(
                      'טיקטוק מתמטיקה • כל הסרטונים זמינים גם ללא חיבור לאינטרנט. המידע על הלמידה נשמר במכשיר.',
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'החלקה למעלה עוברת לשיעור הבא. לחיצה עוצרת את הסרטון, לחיצה כפולה מסמנת לייק ולחיצה ארוכה מנגנת במהירות כפולה.',
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'צפייה ב־85% מאורך סרטון מסמנת אותו כנצפה. פתרון נכון ראשון לכל שאלה מקנה 10 נקודות. אחוז ההצלחה מחושב מכל הניסיונות.',
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${s.points}',
                      style: const TextStyle(
                        fontSize: 52,
                        height: 1.1,
                        color: mint,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Text('נקודות מתרגול', style: detail),
                  ],
                ),
              ),
              const Icon(
                Icons.local_fire_department_rounded,
                size: 33,
                color: gold,
              ),
              const SizedBox(width: 5),
              Text(
                '${s.streak}',
                style: const TextStyle(
                  fontSize: 32,
                  color: gold,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 6),
              const Flexible(child: Text('ימי רצף', style: detail)),
            ],
          ),
          const SizedBox(height: 25),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (int i = 6; i >= 0; i--)
                Builder(
                  builder: (_) {
                    final day = DateTime(now.year, now.month, now.day - i);
                    final done = s.days.contains(dateId(day));
                    return Column(
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: done ? mint : panel,
                            border: i == 0 ? Border.all(color: mint) : null,
                          ),
                          child: SizedBox.square(
                            dimension: 34,
                            child: Icon(
                              done ? Icons.done_rounded : Icons.remove_rounded,
                              color: done ? ink : soft,
                              size: 17,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          i == 0 ? 'היום' : 'אבגדהוש'[day.weekday % 7],
                          style: TextStyle(
                            fontSize: 13,
                            color: i == 0 ? mint : soft,
                          ),
                        ),
                      ],
                    );
                  },
                ),
            ],
          ),
          const SizedBox(height: 22),
          DecoratedBox(
            decoration: BoxDecoration(
              color: panel,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 6),
              child: Row(
                children: [
                  for (final (value, label) in [
                    ('${s.seen.length}', 'צפיתי'),
                    ('${s.correct.length}', 'פתרתי'),
                    (
                      s.attempts == 0
                          ? '—'
                          : '${(100 * s.hits / s.attempts).round()}%',
                      'הצלחה',
                    ),
                  ])
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            value,
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                            ),
                            textDirection: TextDirection.ltr,
                          ),
                          Text(label, style: detail),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Text('צפייה לפי קורס', style: section),
          for (int i = 1; i <= 2; i++)
            Builder(
              builder: (_) {
                final items = s.all.where((l) => l.course == i).toList();
                final n = items.where((l) => s.seen.contains(l.id)).length;
                return Padding(
                  padding: const EdgeInsets.only(top: 15),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              labels[i],
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text('$n מתוך ${items.length}', style: detail),
                        ],
                      ),
                      const SizedBox(height: 7),
                      LinearProgressIndicator(
                        value: n / items.length,
                        minHeight: 7,
                        borderRadius: BorderRadius.circular(9),
                        backgroundColor: line,
                        color: i == 1 ? mint : lilac,
                      ),
                    ],
                  ),
                );
              },
            ),
          const SizedBox(height: 24),
          FilledButton.icon(
            key: const ValueKey('multiQuiz'),
            onPressed: () => practice(
              context,
              s,
              review.isNotEmpty
                  ? review
                  : (s.all.toList()..shuffle()).take(5).toList(),
            ),
            icon: const Icon(Icons.bolt_rounded),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(51),
            ),
            label: Text(
              review.isEmpty
                  ? 'בוחן קצר · 5 שאלות'
                  : 'תרגול חוזר על הטעויות שלי',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          if (review.isNotEmpty) ...[
            const SizedBox(height: 24),
            const Text('כדאי לחזור על', style: section),
            for (final l in review) LessonRow(l, s, open),
          ],
        ],
      );
    },
  );
}
