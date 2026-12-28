import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mathtok/study.dart';
import 'package:mathtok/main.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final loader = FontLoader('Rubik')
      ..addFont(rootBundle.load('assets/Rubik.ttf'));
    await loader.load();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('20 independent questions, ten lessons in each course', () async {
    final s = await Study.load();
    expect(s.all.length, 20);
    expect(s.all.map((l) => l.id).toSet().length, 20);
    for (final l in s.all) {
      expect(l.options.length, 3);
      expect(l.options.toSet().length, 3);
      expect(l.answer, inInclusiveRange(0, 2));
      expect(l.why, isNotEmpty);
      expect(l.captions.length, 4);
    }
    s.jump(1);
    expect(s.feed.length, 10);
    s.jump(2);
    expect(s.feed.length, 10);
    expect(s.all.first.matches('חדוא גבול'), isTrue);
    expect(s.all.last.matches('מתמטיקה בדידה'), isTrue);
  });
  test(
    'Local progress survives reopening, retry never rewards twice',
    () async {
      final s = await Study.load();
      final l = s.all.last;
      s.jump(2, l);
      s.position = 7300;
      s.save(l.id);
      s.favorite(l.id);
      s.watched(l.id);
      expect(s.check(l, (l.answer + 1) % 3), isFalse);
      expect(s.missed, contains(l.id));
      expect(s.check(l, l.answer), isTrue);
      s.check(l, l.answer);
      final restored = await Study.load();
      expect(restored.missed, isEmpty);
      expect(restored.points, 10);
      expect(restored.streak, 1);
      expect(restored.attempts, 3);
      expect(restored.hits, 2);
      expect(restored.current, l.id);
      expect(restored.course, 2);
      expect(restored.position, 7300);
      for (final collection in [
        restored.saved,
        restored.liked,
        restored.seen,
      ]) {
        expect(collection, contains(l.id));
      }
    },
  );
  testWidgets('Hebrew search, bookmark, progress and quiz in compact layout', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final s = (await tester.runAsync(Study.load))!;
    await tester.pumpWidget(MathTok(s));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const ValueKey('tab1')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('search')), 'אוילר');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('lesson20')), findsOneWidget);
    await tester.tap(find.byTooltip('שמירה'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('tab2')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('lesson20')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('tab3')));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -230));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('multiQuiz')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('answer0')));
    await tester.pumpAndSettle();
    expect(s.attempts, 1);
  });
}
