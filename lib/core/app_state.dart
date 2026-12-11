import 'dart:convert';

import 'package:flutter/material.dart';

import 'db.dart';
import 'models.dart';

/// حالة التطبيق العامة (بدون حزم خارجية): ChangeNotifier + InheritedNotifier.
class AppState extends ChangeNotifier {
  final AppDb _db = AppDb.instance;

  bool loading = true;
  String? loadError;
  List<Cohort> cohorts = <Cohort>[];
  int? cohortId;
  List<Student> students = <Student>[];
  List<Course> courses = <Course>[];
  Map<String, String> settings = <String, String>{};

  /// يزداد عند تغيّر الحضور أو الأسئلة ليُحدّث لوحة المعلومات.
  int dataVersion = 0;

  void bump() {
    dataVersion++;
    notifyListeners();
  }

  // ---------------- التهيئة ----------------

  Future<void> init() async {
    try {
      settings = await _db.allSettings();
      cohorts = await _db.cohorts();
      if (cohorts.isEmpty) {
        await _db.addCohort('الدفعة الأولى');
        cohorts = await _db.cohorts();
      }
      final saved = int.tryParse(settings['cohort_id'] ?? '');
      cohortId = cohorts.any((c) => c.id == saved) ? saved : cohorts.first.id;
      await _loadCohortData();
      loadError = null;
    } catch (e) {
      loadError = 'تعذّر فتح قاعدة البيانات: $e';
    }
    loading = false;
    notifyListeners();
  }

  Future<void> _loadCohortData() async {
    final id = cohortId;
    if (id == null) {
      students = <Student>[];
      courses = <Course>[];
      return;
    }
    students = await _db.students(id);
    courses = await _db.courses(id);
  }

  // ---------------- الإعدادات ----------------

  String get instituteName => settings['institute'] ?? 'معهد المهارات الذكية';
  String? get instituteLogoPath => settings['institute_logo_path'];

  ThemeMode get themeMode {
    switch (settings['theme']) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode m) async {
    final v = m == ThemeMode.light
        ? 'light'
        : m == ThemeMode.dark
            ? 'dark'
            : 'system';
    settings['theme'] = v;
    await _db.setSetting('theme', v);
    notifyListeners();
  }

  Future<void> setSettingValue(String key, String value) async {
    settings[key] = value;
    await _db.setSetting(key, value);
    notifyListeners();
  }

  Future<void> setInstituteName(String name) async {
    settings['institute'] = name;
    await _db.setSetting('institute', name);
    notifyListeners();
  }

  // ---------------- الدفعات ----------------

  Cohort? get currentCohort {
    for (final c in cohorts) {
      if (c.id == cohortId) return c;
    }
    return null;
  }

  Future<void> selectCohort(int id) async {
    cohortId = id;
    settings['cohort_id'] = '$id';
    await _db.setSetting('cohort_id', '$id');
    await _loadCohortData();
    notifyListeners();
  }

  Future<void> addCohort(String name) async {
    final id = await _db.addCohort(name);
    cohorts = await _db.cohorts();
    await selectCohort(id);
  }

  Future<void> renameCohort(int id, String name) async {
    await _db.renameCohort(id, name);
    cohorts = await _db.cohorts();
    notifyListeners();
  }

  /// يرجع false إذا كانت الدفعة الأخيرة (لا يمكن حذفها).
  Future<bool> deleteCohort(int id) async {
    if (cohorts.length <= 1) return false;
    await _db.deleteCohort(id);
    cohorts = await _db.cohorts();
    if (cohortId == id) {
      await selectCohort(cohorts.first.id);
    } else {
      notifyListeners();
    }
    return true;
  }

  // ---------------- الطلاب ----------------

  int get nextStudentNumber =>
      students.fold<int>(0, (m, s) => s.number > m ? s.number : m) + 1;

  bool numberTaken(int number, {int? exceptId}) =>
      students.any((s) => s.number == number && s.id != exceptId);

  Future<void> saveStudent(Student s) async {
    if (s.id == null) {
      await _db.insertStudent(s);
    } else {
      await _db.updateStudent(s);
    }
    students = await _db.students(cohortId!);
    notifyListeners();
  }

  Future<void> deleteStudent(int id) async {
    await _db.deleteStudent(id);
    students = await _db.students(cohortId!);
    notifyListeners();
  }

  /// استيراد قائمة نصية: كل سطر "الاسم" أو "الاسم، رقم الهاتف". يرجع عدد المضافين.
  Future<int> importNames(String text) async {
    final cid = cohortId;
    if (cid == null) return 0;
    var n = nextStudentNumber;
    final list = <Student>[];
    final numbering = RegExp(r'^[0-9٠-٩]+\s*[\.\-\)]\s*');
    for (final raw in text.split(RegExp(r'[\r\n]+'))) {
      var line = raw.trim();
      if (line.isEmpty) continue;
      line = line.replaceFirst(numbering, '');
      final parts = line.split(RegExp(r'[,،;؛\t]'));
      final name = parts.first.trim();
      if (name.isEmpty) continue;
      final phone = parts.length > 1 ? parts[1].trim() : '';
      list.add(Student(cohortId: cid, number: n++, name: name, phone: phone));
    }
    if (list.isEmpty) return 0;
    await _db.insertStudents(list);
    students = await _db.students(cid);
    notifyListeners();
    return list.length;
  }

  // ---------------- الدورات ----------------

  /// الدورة الجارية الآن، وإلا أول دورة لم تنتهِ.
  Course? get currentCourse {
    final now = DateTime.now();
    for (final c in courses) {
      if (c.statusAt(now) == CourseStatus.running) return c;
    }
    for (final c in courses) {
      final s = c.statusAt(now);
      if (s == CourseStatus.upcoming || s == CourseStatus.unscheduled) {
        return c;
      }
    }
    return null;
  }

  Future<void> saveCourse({
    required int id,
    required String name,
    required String? startDate,
    required String? endDate,
    required int lectures,
  }) async {
    await _db.updateCourse(
      id: id,
      name: name,
      startDate: startDate,
      endDate: endDate,
      lectures: lectures,
    );
    courses = await _db.courses(cohortId!);
    notifyListeners();
  }

  // ---------------- النسخ الاحتياطي ----------------

  Future<String> exportBackup() async {
    final data = await _db.exportAll();
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  Future<void> importBackup(String text) async {
    final data = jsonDecode(text);
    if (data is! Map<String, dynamic>) {
      throw const FormatException('ملف النسخة الاحتياطية غير صالح');
    }
    await _db.importAll(data);
    await init();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  /// للقراءة داخل build (يعيد البناء عند أي تغيير).
  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// للقراءة داخل initState أو الأحداث (لا يعيد البناء).
  static AppState read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
