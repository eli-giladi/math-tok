import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'study.dart';
import 'feed.dart';
import 'library.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Rubik',
    ], await rootBundle.loadString('assets/OFL.txt'));
  });
  runApp(MathTok(await Study.load()));
}

class MathTok extends StatelessWidget {
  final Study study;
  const MathTok(this.study, {super.key});
  @override
  Widget build(BuildContext context) {
    final theme = ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      fontFamily: 'Rubik',
      colorScheme: const ColorScheme.dark(
        primary: mint,
        onPrimary: ink,
        surface: ink,
        secondary: lilac,
      ),
      scaffoldBackgroundColor: ink,
      iconTheme: const IconThemeData(color: Colors.white),
      dividerColor: line,
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: panel,
        showDragHandle: true,
      ),
      splashFactory: InkSparkle.splashFactory,
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: line,
        contentTextStyle: TextStyle(fontFamily: 'Rubik', color: Colors.white),
      ),
    );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'טיקטוק מתמטיקה',
      theme: theme,
      locale: const Locale('he'),
      supportedLocales: const [Locale('he')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Shell(study),
    );
  }
}

class Shell extends StatefulWidget {
  final Study study;
  const Shell(this.study, {super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  bool focusSearch = false;
  void change(int index, {bool search = false}) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      tab = index;
      focusSearch = search;
    });
  }

  void open(Lesson lesson) {
    widget.study.jump(
      widget.study.course == lesson.course ? lesson.course : 0,
      lesson,
    );
    change(0);
  }

  @override
  Widget build(BuildContext context) {
    final study = widget.study;
    return PopScope(
      canPop: tab == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && tab != 0) change(0);
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: switch (tab) {
                0 => Feed(study, onSearch: () => change(1, search: true)),
                3 => Dashboard(study, open),
                _ => Library(
                  study,
                  open,
                  bookmarks: tab == 2,
                  autoFocus: focusSearch,
                  key: ValueKey(tab),
                  explore: () => change(1),
                ),
              },
            ),
          ),
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            color: ink,
            border: Border(top: BorderSide(color: line, width: 0.6)),
          ),
          child: SafeArea(
            top: false,
            minimum: const EdgeInsets.only(bottom: 3),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final (index, name, icon, selected) in const [
                  (0, 'בית', Icons.home_outlined, Icons.home_rounded),
                  (
                    1,
                    'נושאים',
                    Icons.grid_view_outlined,
                    Icons.grid_view_rounded,
                  ),
                  (
                    2,
                    'שמורים',
                    Icons.bookmark_border_rounded,
                    Icons.bookmark_rounded,
                  ),
                  (
                    3,
                    'התקדמות',
                    Icons.equalizer_rounded,
                    Icons.equalizer_rounded,
                  ),
                ])
                  Expanded(
                    child: Semantics(
                      selected: tab == index,
                      button: true,
                      child: InkWell(
                        key: ValueKey('tab$index'),
                        onTap: () {
                          if (tab != index) change(index);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                tab == index ? selected : icon,
                                color: tab == index ? mint : soft,
                                size: 25,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                name,
                                style: TextStyle(
                                  color: tab == index ? mint : soft,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ),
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
