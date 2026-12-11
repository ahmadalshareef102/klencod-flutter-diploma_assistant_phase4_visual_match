import 'dart:convert';

/// أسماء الدورات الست للدبلوم بالترتيب.
const List<String> defaultCourseNames = <String>[
  'مقدمة في الحاسوب مع الويندوز',
  'الوورد',
  'الإكسل',
  'الباوربوينت',
  'الإكسس',
  'الإنترنت',
];

/// ساعات كل دورة (دبلوم البرامج التطبيقية = 100 ساعة) بنفس ترتيب الدورات.
const List<int> defaultCourseHours = <int>[16, 24, 20, 10, 24, 6];

class Cohort {
  final int id;
  final String name;

  const Cohort({required this.id, required this.name});

  factory Cohort.fromMap(Map<String, Object?> m) =>
      Cohort(id: m['id'] as int, name: m['name'] as String);
}

class Student {
  final int? id;
  final int cohortId;
  final int number;
  final String name;
  final String phone;
  final String notes;
  final String? photoPath;

  const Student({
    this.id,
    required this.cohortId,
    required this.number,
    required this.name,
    this.phone = '',
    this.notes = '',
    this.photoPath,
  });

  factory Student.fromMap(Map<String, Object?> m) => Student(
        id: m['id'] as int,
        cohortId: m['cohort_id'] as int,
        number: m['number'] as int,
        name: m['name'] as String,
        phone: (m['phone'] as String?) ?? '',
        notes: (m['notes'] as String?) ?? '',
        photoPath: m['photo_path'] as String?,
      );

  Map<String, Object?> toMap() => <String, Object?>{
        if (id != null) 'id': id,
        'cohort_id': cohortId,
        'number': number,
        'name': name,
        'phone': phone,
        'notes': notes,
        'photo_path': photoPath,
      };
}

enum CourseStatus { unscheduled, upcoming, running, finished }

class Course {
  final int id;
  final int cohortId;
  final int idx;
  final String name;
  final String? startDate;
  final String? endDate;
  final int lectures;
  final int hours;

  const Course({
    required this.id,
    required this.cohortId,
    required this.idx,
    required this.name,
    this.startDate,
    this.endDate,
    this.lectures = 0,
    this.hours = 0,
  });

  factory Course.fromMap(Map<String, Object?> m) => Course(
        id: m['id'] as int,
        cohortId: m['cohort_id'] as int,
        idx: m['idx'] as int,
        name: m['name'] as String,
        startDate: m['start_date'] as String?,
        endDate: m['end_date'] as String?,
        lectures: (m['lectures'] as int?) ?? 0,
        hours: (m['hours'] as int?) ?? 0,
      );

  CourseStatus statusAt(DateTime now) {
    final s = startDate == null ? null : DateTime.tryParse(startDate!);
    final e = endDate == null ? null : DateTime.tryParse(endDate!);
    if (s == null && e == null) return CourseStatus.unscheduled;
    final today = DateTime(now.year, now.month, now.day);
    if (s != null && today.isBefore(s)) return CourseStatus.upcoming;
    if (e != null && today.isAfter(e)) return CourseStatus.finished;
    return CourseStatus.running;
  }
}


// ======================= المرحلة 2: الحضور =======================

enum AttStatus { present, absent, late, excused }

extension AttStatusX on AttStatus {
  String get label {
    switch (this) {
      case AttStatus.present:
        return 'حاضر';
      case AttStatus.absent:
        return 'غائب';
      case AttStatus.late:
        return 'متأخر';
      case AttStatus.excused:
        return 'بعذر';
    }
  }
}

AttStatus? attStatusFromKey(String? k) {
  for (final v in AttStatus.values) {
    if (v.name == k) return v;
  }
  return null;
}

// ======================= المرحلة 2: بنك الأسئلة =======================

enum QType { mcq, tf, fill, essay }

extension QTypeX on QType {
  String get label {
    switch (this) {
      case QType.mcq:
        return 'اختيار من متعدد';
      case QType.tf:
        return 'صح وخطأ';
      case QType.fill:
        return 'إكمال الفراغ';
      case QType.essay:
        return 'مقالي';
    }
  }

  String get shortLabel {
    switch (this) {
      case QType.mcq:
        return 'اختيار';
      case QType.tf:
        return 'صح/خطأ';
      case QType.fill:
        return 'فراغ';
      case QType.essay:
        return 'مقالي';
    }
  }
}

QType qTypeFromKey(String? k) {
  for (final v in QType.values) {
    if (v.name == k) return v;
  }
  return QType.mcq;
}

String difficultyLabel(int d) => d <= 1 ? 'سهل' : (d == 2 ? 'متوسط' : 'صعب');

/// سؤال في بنك الأسئلة.
/// الإجابة: mcq = رقم الخيار الصحيح (يبدأ من 0)، tf = "true" أو "false"،
/// fill = الإجابة (يمكن عدة إجابات مقبولة مفصولة بـ |)، essay = إجابة نموذجية اختيارية.
class Question {
  final int? id;
  final int courseId;
  final QType type;
  final String text;
  final List<String> options;
  final String answer;
  final double points;
  final int difficulty;
  final String topic;

  const Question({
    this.id,
    required this.courseId,
    required this.type,
    required this.text,
    this.options = const <String>[],
    this.answer = '',
    this.points = 1,
    this.difficulty = 2,
    this.topic = '',
  });

  factory Question.fromMap(Map<String, Object?> m) {
    var opts = <String>[];
    try {
      final raw = m['options'] as String?;
      if (raw != null && raw.isNotEmpty) {
        final d = jsonDecode(raw);
        if (d is List) opts = d.map((e) => '$e').toList();
      }
    } catch (_) {}
    return Question(
      id: m['id'] as int,
      courseId: m['course_id'] as int,
      type: qTypeFromKey(m['type'] as String?),
      text: m['text'] as String,
      options: opts,
      answer: (m['answer'] as String?) ?? '',
      points: ((m['points'] as num?) ?? 1).toDouble(),
      difficulty: (m['difficulty'] as int?) ?? 2,
      topic: (m['topic'] as String?) ?? '',
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
        if (id != null) 'id': id,
        'course_id': courseId,
        'type': type.name,
        'text': text,
        'options': jsonEncode(options),
        'answer': answer,
        'points': points,
        'difficulty': difficulty,
        'topic': topic,
      };

  /// نص الإجابة الصحيحة للعرض.
  String get answerDisplay {
    switch (type) {
      case QType.mcq:
        final i = int.tryParse(answer);
        if (i == null || i < 0 || i >= options.length) return '—';
        return options[i];
      case QType.tf:
        return answer == 'true' ? 'صح' : 'خطأ';
      case QType.fill:
      case QType.essay:
        return answer.isEmpty ? '—' : answer.replaceAll('|', ' / ');
    }
  }
}
