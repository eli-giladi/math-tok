import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const ink = Color(0xff0a0d18);
const panel = Color(0xff161c2d);
const line = Color(0xff292f42);
const soft = Color(0xffa9b4cb);
const mint = Color(0xff57f3d0);
const lilac = Color(0xffb798ff);
const coral = Color(0xffff7f97);
const gold = Color(0xffffcd62);
const labels = ['הכול', 'חדו״א א׳', 'דיסקרטית'];

String norm(String s) =>
    s.trim().toLowerCase().replaceAll(RegExp(r'[^א-תa-z0-9]'), '');
String dateId(DateTime day) => day.toIso8601String().split('T').first;

class Lesson {
  final int id, answer;
  final String topic, title, question, why;
  final List<String> captions, options;
  Lesson.from(Map<String, dynamic> map)
    : id = map['id'] as int,
      topic = map['topic'] as String,
      title = map['title'] as String,
      answer = map['answer'] as int,
      question = map['question'] as String,
      why = map['why'] as String,
      options = List<String>.from(map['options'] as List),
      captions = List<String>.from(map['captions'] as List);
  String get movie => 'Media/$id.mp4';
  String get poster => 'Media/$id.jpg';
  int get course => id.isOdd ? 1 : 2;
  Color get accent => course == 1 ? mint : lilac;
  bool matches(String q) {
    final index = [
      topic,
      title,
      labels[course],
      if (course == 2) 'מתמטיקה בדידה',
      ...captions,
      question,
      why,
    ].map(norm).join(' ');
    return q.split(RegExp(r'\s+')).every((word) => index.contains(norm(word)));
  }
}

// Progress lives exclusively on this device. The current position is independent
// of the viewing history so a seek does not award a completed lesson.
class Study extends ChangeNotifier {
  final List<Lesson> all;
  final SharedPreferences prefs;
  final Set<int> saved = {}, liked = {}, seen = {}, correct = {}, missed = {};
  final Set<String> days = {};
  int attempts = 0, hits = 0, course = 0, current = 1, position = 0;
  bool quiet = false;
  double speed = 1;
  static const key = 'mathtok.study.v1';

  Study(this.all, this.prefs) {
    final raw = prefs.getString(key);
    if (raw == null) return;
    final data = jsonDecode(raw) as Map<String, dynamic>;
    for (final entry in sets.entries) {
      entry.value.addAll(List<int>.from(data[entry.key] as List? ?? []));
    }
    days.addAll(List<String>.from(data['days'] as List? ?? []));
    attempts = data['attempts'] ?? 0;
    hits = data['hits'] ?? 0;
    course = data['course'] ?? 0;
    current = data['current'] ?? all.first.id;
    if (!feed.any((l) => l.id == current)) current = feed.first.id;
    position = data['position'] ?? 0;
    quiet = data['muted'] ?? false;
    speed = (data['speed'] as num? ?? 1).toDouble();
  }

  static Future<Study> load() async {
    final raw = await rootBundle.loadString('Media/lessons.json');
    final list = (jsonDecode(raw) as List)
        .cast<Map<String, dynamic>>()
        .map(Lesson.from)
        .toList();
    return Study(list, await SharedPreferences.getInstance());
  }

  Map<String, Set<int>> get sets => {
    'saved': saved,
    'liked': liked,
    'seen': seen,
    'correct': correct,
    'missed': missed,
  };
  List<Lesson> get feed =>
      all.where((l) => course == 0 || l.course == course).toList();
  int get points => correct.length * 10;
  int get streak {
    final now = DateTime.now();
    var d = DateTime(now.year, now.month, now.day);
    if (!days.contains(dateId(d))) d = DateTime(d.year, d.month, d.day - 1);
    int result = 0;
    while (days.contains(dateId(d))) {
      result++;
      d = DateTime(d.year, d.month, d.day - 1);
    }
    return result;
  }

  void flush({bool notify = true}) {
    final json = jsonEncode({
      for (final entry in sets.entries) entry.key: entry.value.toList(),
      'days': days.toList(),
      'attempts': attempts,
      'hits': hits,
      'current': current,
      'course': course,
      'position': position,
      'muted': quiet,
      'speed': speed,
    });
    unawaited(prefs.setString(key, json));
    if (notify) notifyListeners();
  }

  void jump(int filter, [Lesson? lesson]) {
    course = filter;
    current = lesson?.id ?? feed.first.id;
    position = 0;
    flush();
  }

  void favorite(int id, {bool force = false}) {
    if (force || !liked.contains(id)) {
      liked.add(id);
    } else {
      liked.remove(id);
    }
    flush();
  }

  void save(int id) {
    if (!saved.remove(id)) saved.add(id);
    flush();
  }

  void watched(int id) {
    final change = days.add(dateId(DateTime.now()));
    if (seen.add(id) || change) flush();
  }

  bool check(Lesson l, int choice) {
    days.add(dateId(DateTime.now()));
    attempts++;
    if (choice == l.answer) {
      hits++;
      correct.add(l.id);
      missed.remove(l.id);
    } else {
      missed.add(l.id);
    }
    flush();
    return choice == l.answer;
  }
}
