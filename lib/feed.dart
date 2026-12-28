import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'package:share_plus/share_plus.dart';

import 'practice.dart';
import 'study.dart';

// Each controller owns a texture. Keep only the current movie and its
// neighbors alive. A stale initialization cannot start playback after a swipe.
class Feed extends StatefulWidget {
  final Study study;
  final VoidCallback onSearch;
  const Feed(this.study, {super.key, required this.onSearch});
  @override
  State<Feed> createState() => _FeedState();
}

class _FeedState extends State<Feed> with WidgetsBindingObserver {
  Study get s => widget.study;
  late PageController pages;
  late List<Lesson> list;
  late int index;
  Lesson get lesson => list[index];
  final pool = <int, VideoPlayerController>{};
  final failed = <int>{};
  final watchMs = <int, int>{};
  VideoPlayerController? get player => pool[lesson.id];
  bool paused = false,
      background = false,
      sheet = false,
      fast = false,
      dragging = false;
  bool get playNow => !paused && !background && !sheet && !dragging;
  double progress = 0, secs = 20;
  int lastMs = 0, checkpoint = 0;
  bool heart = false;
  Timer? ticker, hideHeart;
  final shareKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    list = s.feed;
    index = list.indexWhere((l) => l.id == s.current);
    pages = PageController(initialPage: index);
    lastMs = s.position;
    progress = lastMs / 20000;
    prepare();
    ticker = Timer.periodic(const Duration(milliseconds: 125), (_) => tick());
  }

  void tick() {
    final p = player;
    if (p == null || !p.value.isInitialized || dragging || !playNow) return;
    final ms = p.value.position.inMilliseconds;
    final length = p.value.duration.inMilliseconds;
    if (length < 1 || ms == lastMs) return;
    final delta = ms - lastMs;
    if (delta > 0 && delta <= 800) {
      final watched = (watchMs[lesson.id] ?? 0) + delta;
      watchMs[lesson.id] = watched;
      if (watched >= length * .85 && !s.seen.contains(lesson.id)) {
        s.watched(lesson.id);
      }
    }
    lastMs = ms;
    s.position = ms;
    if ((ms - checkpoint).abs() > 2000) {
      s.flush(notify: false);
      checkpoint = ms;
    }
    setState(() {
      secs = length / 1000;
      progress = ms / length;
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    background = state != AppLifecycleState.resumed;
    if (background) {
      s.flush(notify: false);
      fast = false;
    }
    sync();
  }

  @override
  void dispose() {
    ticker?.cancel();
    hideHeart?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    pages.dispose();
    s.flush(notify: false);
    for (final p in pool.values) {
      unawaited(p.dispose());
    }
    pool.clear();
    super.dispose();
  }

  void sync() {
    for (final e in pool.entries) {
      final p = e.value;
      if (!p.value.isInitialized) continue;
      if (e.key != lesson.id || !playNow) {
        if (p.value.isPlaying) unawaited(p.pause());
      } else {
        unawaited(p.setVolume(s.quiet ? 0 : 1));
        unawaited(p.setPlaybackSpeed(fast ? 2 : s.speed));
        if (!p.value.isPlaying) unawaited(p.play());
      }
    }
  }

  Future<void> load(Lesson l) async {
    final p = VideoPlayerController.asset(l.movie);
    pool[l.id] = p;
    bool owns() => mounted && pool[l.id] == p;
    try {
      await p.initialize();
      if (!owns()) return;
      await p.setLooping(true);
      if (!owns()) return;
      if (l.id == lesson.id && s.position > 0) {
        await p.seekTo(Duration(milliseconds: s.position));
      }
      if (!owns()) return;
      setState(() {});
      sync();
    } catch (_) {
      if (owns()) {
        setState(() => failed.add(l.id));
      }
    }
  }

  void prepare() {
    final range = [
      index,
      index + 1,
      index - 1,
    ].where((v) => v >= 0 && v < list.length).map((v) => list[v]).toList();
    final ids = range.map((l) => l.id).toSet();
    for (final id in pool.keys.where((id) => !ids.contains(id)).toList()) {
      unawaited(pool.remove(id)!.dispose());
      failed.remove(id);
    }
    for (final l in range) {
      if (!pool.containsKey(l.id)) unawaited(load(l));
    }
    sync();
  }

  void go(int i, {int? filter}) {
    if (filter == null && i == index) return;
    final old = player;
    if (old != null && old.value.isInitialized) {
      unawaited(old.pause());
      unawaited(old.seekTo(Duration.zero));
    }
    setState(() {
      if (filter != null) {
        s.jump(filter);
        list = s.feed;
        final previous = pages;
        pages = PageController();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          previous.dispose();
        });
      }
      index = i;
      paused = false;
      fast = false;
      dragging = false;
      heart = false;
      lastMs = checkpoint = 0;
      progress = 0;
      s.current = lesson.id;
      s.position = 0;
      s.flush(notify: false);
    });
    prepare();
  }

  void like({bool burst = false}) {
    if (burst) {
      hideHeart?.cancel();
      hideHeart = Timer(const Duration(milliseconds: 760), () {
        if (mounted) setState(() => heart = false);
      });
    }
    HapticFeedback.selectionClick();
    setState(() {
      heart = burst;
      s.favorite(lesson.id, force: burst);
    });
  }

  Future<void> modal(Future<void> Function() action) async {
    if (sheet) return;
    sheet = true;
    sync();
    try {
      await action();
    } finally {
      if (mounted) {
        sheet = false;
        setState(() {});
        sync();
      }
    }
  }

  Future<void> share() async {
    final anchor = shareKey.currentContext?.findRenderObject() as RenderBox?;
    final origin = anchor == null
        ? null
        : anchor.localToGlobal(Offset.zero) & anchor.size;
    try {
      final file = await rootBundle.load(lesson.movie);
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              file.buffer.asUint8List(file.offsetInBytes, file.lengthInBytes),
              mimeType: 'video/mp4',
            ),
          ],
          fileNameOverrides: ['MathTok-${lesson.id}.mp4'],
          text: '${lesson.title} · טיקטוק מתמטיקה',
          sharePositionOrigin: origin,
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('לא הצלחנו לפתוח את השיתוף. נסו שוב.')),
        );
      }
    }
  }

  void togglePause() {
    setState(() => paused = !paused);
    sync();
  }

  void boost(bool value) {
    setState(() => fast = value);
    sync();
  }

  Future<void> seek(double x) async {
    final p = player;
    if (p == null || !p.value.isInitialized) {
      dragging = false;
      sync();
      return;
    }
    final ms = (p.value.duration.inMilliseconds * x).round();
    s.position = lastMs = ms;
    try {
      await p.seekTo(Duration(milliseconds: ms));
    } finally {
      if (mounted && player == p) {
        setState(() {
          progress = x;
          dragging = false;
        });
        sync();
      }
    }
  }

  Widget header() {
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          const SizedBox(width: 12),
          Semantics(
            label: 'טיקטוק מתמטיקה',
            image: true,
            child: Image.asset('assets/mark.png', width: 40),
          ),
          const Spacer(),
          for (int i = 0; i < 3; i++)
            Semantics(
              selected: s.course == i,
              button: true,
              child: InkWell(
                key: ValueKey('course$i'),
                onTap: () {
                  if (i != s.course) go(0, filter: i);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 9),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 5),
                      Text(
                        i == 0
                            ? 'בשבילך'
                            : i == 1
                            ? 'חדו״א'
                            : 'דיסקרטית',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: s.course == i
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: s.course == i ? Colors.white : soft,
                        ),
                      ),
                      const SizedBox(height: 6),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        height: 3,
                        width: s.course == i ? 23 : 0,
                        decoration: BoxDecoration(
                          color: i == 2 ? lilac : mint,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const Spacer(),
          IconButton(
            tooltip: 'חיפוש שיעור',
            onPressed: widget.onSearch,
            icon: const Icon(Icons.search_rounded, size: 27),
          ),
          const SizedBox(width: 6),
        ],
      ),
    );
  }

  Widget film(int i) {
    final l = list[i], p = pool[l.id];
    final ready = p != null && p.value.isInitialized;
    final active = i == index;
    return Semantics(
      label: '${l.topic}. ${l.title}. שיעור ${i + 1} מתוך ${list.length}',
      button: true,
      onTap: togglePause,
      child: GestureDetector(
        key: ValueKey('movie${l.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: togglePause,
        onDoubleTap: () => like(burst: true),
        onLongPressStart: (_) => boost(true),
        onLongPressEnd: (_) => boost(false),
        onLongPressCancel: () => boost(false),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Remove only the empty top and bottom margins of the masters.
            Positioned.fill(
              child: ClipRect(
                child: LayoutBuilder(
                  builder: (context, c) {
                    final w = math.min(c.maxWidth, c.maxHeight * 720 / 1060);
                    return OverflowBox(
                      maxHeight: double.infinity,
                      minHeight: 0,
                      maxWidth: w,
                      minWidth: w,
                      child: SizedBox(
                        width: w,
                        height: w * 1280 / 720,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              l.poster,
                              fit: BoxFit.contain,
                              gaplessPlayback: true,
                              excludeFromSemantics: true,
                            ),
                            if (ready && active) VideoPlayer(p),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            if (active && failed.contains(l.id))
              FilledButton(
                onPressed: () {
                  failed.remove(l.id);
                  pool.remove(l.id)?.dispose();
                  prepare();
                  setState(() {});
                },
                child: const Text('טעינה מחדש'),
              ),
            if (active && paused && !heart)
              const DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black54,
                ),
                child: Padding(
                  padding: EdgeInsets.all(13),
                  child: Icon(Icons.play_arrow_rounded, size: 62),
                ),
              ),
            if (active && heart)
              TweenAnimationBuilder<double>(
                tween: Tween(begin: .3, end: 1),
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutBack,
                builder: (_, v, child) =>
                    Transform.scale(scale: v, child: child),
                child: const Icon(
                  Icons.favorite_rounded,
                  size: 108,
                  color: coral,
                  shadows: [Shadow(blurRadius: 32, color: Colors.black)],
                ),
              ),
            if (active && fast)
              const Chip(
                label: Text('×2'),
                avatar: Icon(Icons.fast_forward_rounded),
              ),
          ],
        ),
      ),
    );
  }

  String time(double v) => '0:${v.floor().toString().padLeft(2, '0')}';
  Widget controls() {
    final l = lesson;
    final saved = s.saved.contains(l.id), liked = s.liked.contains(l.id);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 7),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              children: [
                IconButton(
                  key: const ValueKey('mute'),
                  tooltip: s.quiet ? 'הפעלת שמע' : 'השתקה',
                  onPressed: () {
                    setState(() {
                      s.quiet = !s.quiet;
                      s.flush();
                    });
                    sync();
                  },
                  icon: Icon(
                    s.quiet
                        ? Icons.volume_off_rounded
                        : Icons.volume_up_rounded,
                    size: 23,
                    color: soft,
                  ),
                ),
                Text(
                  time(progress * secs),
                  style: const TextStyle(
                    color: soft,
                    fontSize: 13,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: l.accent,
                      inactiveTrackColor: line,
                      thumbColor: l.accent,
                      trackHeight: 3,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 5,
                      ),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 13,
                      ),
                    ),
                    child: Slider(
                      key: const ValueKey('scrub'),
                      value: progress.clamp(0, 1),
                      semanticFormatterCallback: (v) => time(v * secs),
                      onChangeStart: (_) {
                        dragging = true;
                        sync();
                      },
                      onChanged: (x) => setState(() => progress = x),
                      onChangeEnd: seek,
                    ),
                  ),
                ),
                Text(
                  time(secs),
                  style: const TextStyle(color: soft, fontSize: 13),
                ),
                TextButton(
                  key: const ValueKey('speed'),
                  onPressed: () => modal(() async {
                    final value = await showModalBottomSheet<double>(
                      context: context,
                      builder: (c) => SafeArea(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'מהירות ניגון',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 20,
                              ),
                            ),
                            for (final speed in const [
                              .75,
                              1.0,
                              1.25,
                              1.5,
                              2.0,
                            ])
                              ListTile(
                                title: Text(speed == 1 ? 'רגילה' : '×$speed'),
                                trailing: s.speed == speed
                                    ? Icon(Icons.check, color: l.accent)
                                    : null,
                                onTap: () => Navigator.pop(c, speed),
                              ),
                          ],
                        ),
                      ),
                    );
                    if (value != null) {
                      s.speed = value;
                      s.flush();
                    }
                  }),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(46, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    foregroundColor: Colors.white,
                  ),
                  child: Text(
                    '${s.speed == 1 ? '1' : s.speed}×',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: [
              const SizedBox(width: 6),
              Expanded(
                child: FilledButton.icon(
                  key: const ValueKey('practice'),
                  onPressed: () => modal(() => practice(context, s, [l])),
                  style: FilledButton.styleFrom(
                    backgroundColor: l.accent,
                    foregroundColor: ink,
                    minimumSize: const Size(100, 46),
                    padding: const EdgeInsets.symmetric(horizontal: 9),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: Icon(
                    s.correct.contains(l.id) && !s.missed.contains(l.id)
                        ? Icons.check_circle_rounded
                        : Icons.bolt_rounded,
                    size: 23,
                  ),
                  label: const Text(
                    'תרגול קצר',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              IconButton(
                key: const ValueKey('like'),
                tooltip: liked ? 'הסרת לייק' : 'לייק',
                onPressed: like,
                icon: Icon(
                  liked
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: liked ? coral : Colors.white,
                  size: 27,
                ),
              ),
              IconButton(
                key: const ValueKey('save'),
                tooltip: saved ? 'הסרה מהשמורים' : 'שמירה',
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() => s.save(l.id));
                },
                icon: Icon(
                  saved
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  size: 28,
                  color: saved ? gold : Colors.white,
                ),
              ),
              IconButton(
                key: shareKey,
                tooltip: 'שיתוף הסרטון',
                onPressed: () => modal(share),
                icon: const Icon(Icons.ios_share_rounded, size: 25),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: Builder(
        builder: (context) => Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: math.max(
                  356,
                  math.min(MediaQuery.sizeOf(context).width, 640),
                ),
                child: header(),
              ),
            ),
            Expanded(
              child: PageView.builder(
                key: ValueKey(s.course),
                controller: pages,
                scrollDirection: Axis.vertical,
                itemCount: list.length,
                onPageChanged: go,
                itemBuilder: (_, i) => film(i),
              ),
            ),
            controls(),
          ],
        ),
      ),
    );
  }
}
