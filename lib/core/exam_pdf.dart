import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'exam_logic.dart';
import 'exam_models.dart';
import 'models.dart';
import 'utils.dart';

// ألوان مناسبة للطباعة (أبيض وأسود وتدرجات رمادية مع لمسة نيلية)
const PdfColor _ink = PdfColor.fromInt(0xFF1B1B2F);
const PdfColor _grey = PdfColor.fromInt(0xFF6B6F86);
const PdfColor _line = PdfColor.fromInt(0xFF9A9DB5);
const PdfColor _soft = PdfColor.fromInt(0xFFEEF0FF);
const PdfColor _brand = PdfColor.fromInt(0xFF4F46E5);
const PdfColor _okGreen = PdfColor.fromInt(0xFF0B7A55);

const List<String> _letters = <String>['أ', 'ب', 'ج', 'د', 'هـ', 'و', 'ز', 'ح'];

pw.ThemeData? _themeCache;

/// يحمّل خط Cairo المضمّن (عادي وعريض) للـ PDF.
Future<pw.ThemeData> _theme() async {
  final cached = _themeCache;
  if (cached != null) return cached;
  final reg = pw.Font.ttf(await rootBundle.load('assets/fonts/Cairo-Regular.ttf'));
  final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/Cairo-Bold.ttf'));
  final t = pw.ThemeData.withFont(
    base: reg,
    bold: bold,
    italic: reg,
    boldItalic: bold,
  );
  _themeCache = t;
  return t;
}

pw.Widget _t(
  String text, {
  double size = 11,
  bool bold = false,
  PdfColor color = _ink,
  pw.TextAlign align = pw.TextAlign.right,
}) {
  return pw.Text(
    text,
    textAlign: align,
    textDirection: pw.TextDirection.rtl,
    style: pw.TextStyle(
      fontSize: size,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
      color: color,
      height: 1.35,
    ),
  );
}

pw.Widget _cell(String label, String value, {int flex = 1}) {
  return pw.Expanded(
    flex: flex,
    child: pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: pw.BoxDecoration(border: pw.Border.all(color: _line, width: 0.6)),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: <pw.Widget>[
          _t(label, size: 8.5, color: _grey, align: pw.TextAlign.center),
          _t(value, size: 11, bold: true, align: pw.TextAlign.center),
        ],
      ),
    ),
  );
}

pw.Widget _fillBox(String label, {int flex = 1, String? suffix}) {
  return pw.Expanded(
    flex: flex,
    child: pw.Container(
      height: 40,
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: pw.BoxDecoration(border: pw.Border.all(color: _line, width: 0.8)),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          _t(label, size: 9, color: _grey),
          if (suffix != null)
            pw.Expanded(
              child: pw.Align(
                alignment: pw.Alignment.bottomLeft,
                child: _t(suffix, size: 10, bold: true),
              ),
            ),
        ],
      ),
    ),
  );
}

pw.Widget _header({
  required String institute,
  required String courseName,
  required String title,
  required String variant,
  required bool showVariant,
  String? tag,
  Uint8List? logoBytes,
}) {
  return pw.Container(
    padding: const pw.EdgeInsets.fromLTRB(9, 8, 9, 7),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: _ink, width: 1.0),
    ),
    child: pw.Column(children: <pw.Widget>[
      pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.center, children: <pw.Widget>[
        pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: <pw.Widget>[
          _t('Republic of Yemen', size: 15, bold: true, color: _brand, align: pw.TextAlign.left),
          _t('Ministry of Education & Scientific Research', size: 8, align: pw.TextAlign.left),
          _t('Technical Education & Vocational Training', size: 8, align: pw.TextAlign.left),
          _t('$institute — Zabid', size: 8, align: pw.TextAlign.left),
        ])),
        pw.Container(width: 74, alignment: pw.Alignment.center, child: logoBytes == null
            ? _t('✦', size: 27, bold: true, color: _brand, align: pw.TextAlign.center)
            : pw.Image(pw.MemoryImage(logoBytes), width: 58, height: 48, fit: pw.BoxFit.contain)),
        pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: <pw.Widget>[
          _t('الجمهورية اليمنية', size: 13, bold: true),
          _t('وزارة التربية والتعليم والبحث العلمي', size: 8),
          _t('مكتب التعليم الفني والتدريب المهني - زبيد', size: 8),
          _t(institute, size: 8, bold: true, color: _brand),
        ])),
      ]),
      pw.Container(margin: const pw.EdgeInsets.only(top: 5, bottom: 4), height: 1.2, color: _ink),
      _t(tag ?? title, size: 14, bold: true, align: pw.TextAlign.center),
      if (tag == null) _t('امتحان ${title.contains('نهائي') ? 'نهائي' : 'تحريري'} — المادة: $courseName', size: 9, align: pw.TextAlign.center),
      if (showVariant) _t('النموذج $variant', size: 9, bold: true, color: _brand, align: pw.TextAlign.center),
    ]),
  );
}

pw.Widget _sectionBar(String title, String meta) {
  return pw.Container(
    margin: const pw.EdgeInsets.only(top: 6, bottom: 8),
    padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: pw.BoxDecoration(
      color: _soft,
      border: pw.Border.all(color: _line, width: 0.65),
    ),
    child: pw.Row(
      children: <pw.Widget>[
        pw.Expanded(child: _t(title, size: 11.5, bold: true)),
        _t(meta, size: 9.5, color: _grey),
      ],
    ),
  );
}

pw.Widget _checkBox() => pw.Container(
      width: 12,
      height: 12,
      decoration: pw.BoxDecoration(border: pw.Border.all(color: _ink, width: 0.9)),
    );

pw.Widget _option(String letter, String text, {bool mark = false}) {
  return pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: <pw.Widget>[
      pw.SizedBox(
        width: 20,
        child: _t('$letter)', size: 10.5, bold: mark, color: mark ? _okGreen : _ink),
      ),
      pw.Expanded(
        child: _t(text, size: 10.5, bold: mark, color: mark ? _okGreen : _ink),
      ),
    ],
  );
}

pw.Widget _questionBlock(int n, VQuestion v) {
  final q = v.q;
  final body = <pw.Widget>[
    pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: <pw.Widget>[
        pw.SizedBox(width: 22, child: _t('$n.', bold: true)),
        pw.Expanded(child: _t(q.text, size: 11.5)),
        pw.SizedBox(width: 6),
        _t('(${fmtNum(q.points)})', size: 9.5, color: _grey),
      ],
    ),
  ];
  switch (q.type) {
    case QType.mcq:
      final opts = <String>[for (final i in v.optionOrder) q.options[i]];
      final short = opts.every((o) => o.length <= 24);
      body.add(pw.SizedBox(height: 3));
      if (short && opts.length > 1) {
        for (var i = 0; i < opts.length; i += 2) {
          body.add(
            pw.Padding(
              padding: const pw.EdgeInsets.only(right: 22, bottom: 2),
              child: pw.Row(
                children: <pw.Widget>[
                  pw.Expanded(child: _option(_letters[i % _letters.length], opts[i])),
                  pw.Expanded(
                    child: i + 1 < opts.length
                        ? _option(_letters[(i + 1) % _letters.length], opts[i + 1])
                        : pw.SizedBox(),
                  ),
                ],
              ),
            ),
          );
        }
      } else {
        for (var i = 0; i < opts.length; i++) {
          body.add(
            pw.Padding(
              padding: const pw.EdgeInsets.only(right: 22, bottom: 2),
              child: _option(_letters[i % _letters.length], opts[i]),
            ),
          );
        }
      }
    case QType.tf:
      body.add(
        pw.Padding(
          padding: const pw.EdgeInsets.only(right: 22, top: 5),
          child: pw.Row(
            children: <pw.Widget>[
              _checkBox(),
              pw.SizedBox(width: 5),
              _t('صح', size: 10.5),
              pw.SizedBox(width: 30),
              _checkBox(),
              pw.SizedBox(width: 5),
              _t('خطأ', size: 10.5),
            ],
          ),
        ),
      );
    case QType.fill:
      final hasBlank = q.text.contains('_') || q.text.contains('…') || q.text.contains('...');
      if (!hasBlank) {
        body.add(
          pw.Padding(
            padding: const pw.EdgeInsets.only(right: 22, top: 6),
            child: pw.Row(
              children: <pw.Widget>[
                _t('الإجابة:', size: 10, color: _grey),
                pw.SizedBox(width: 6),
                pw.Expanded(
                  child: pw.Container(
                    height: 14,
                    decoration: pw.BoxDecoration(
                      border: pw.Border(bottom: pw.BorderSide(color: _line, width: 0.7)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    case QType.essay:
      final lines = (3 + q.points / 2).round().clamp(3, 9);
      body.add(pw.SizedBox(height: 4));
      for (var i = 0; i < lines; i++) {
        body.add(
          pw.Container(
            height: 22,
            margin: const pw.EdgeInsets.only(right: 22),
            decoration: pw.BoxDecoration(
              border: pw.Border(bottom: pw.BorderSide(color: _line, width: 0.6)),
            ),
          ),
        );
      }
  }
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 11),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: body,
    ),
  );
}

pw.Widget _footer(pw.Context ctx, String left) {
  return pw.Container(
    padding: const pw.EdgeInsets.only(top: 4),
    decoration: pw.BoxDecoration(
      border: pw.Border(top: pw.BorderSide(color: _line, width: 0.5)),
    ),
    child: pw.Row(
      children: <pw.Widget>[
        pw.Expanded(child: _t(left, size: 8, color: _grey)),
        _t('صفحة ${ctx.pageNumber} من ${ctx.pagesCount}', size: 8, color: _grey),
      ],
    ),
  );
}

pw.MultiPage _page(
  pw.ThemeData theme,
  List<pw.Widget> children,
  String footerText,
) {
  return pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.fromLTRB(30, 28, 30, 30),
    theme: theme,
    textDirection: pw.TextDirection.rtl,
    build: (pw.Context ctx) => children,
    footer: (pw.Context ctx) => _footer(ctx, footerText),
  );
}

String _durationText(int minutes) => minutes <= 0 ? 'مفتوح' : '$minutes دقيقة';

// ======================= ورقة الاختبار =======================

/// ورقة الاختبار الرسمية (للطالب) للنموذج [variant].
Future<Uint8List> buildExamPdf({
  required Exam exam,
  required String variant,
  required String institute,
  required String courseName,
  Uint8List? logoBytes,
}) async {
  final theme = await _theme();
  final vq = buildVariant(exam, variant);
  final children = <pw.Widget>[
    _header(
      institute: institute,
      courseName: courseName,
      title: exam.title,
      variant: variant,
      showVariant: exam.shuffleB,
      logoBytes: logoBytes,
    ),
    pw.SizedBox(height: 8),
    pw.Row(
      children: <pw.Widget>[
        _cell('المادة', courseName, flex: 3),
        _cell('التاريخ', fmtDate(exam.date), flex: 2),
        _cell('زمن الاختبار', _durationText(exam.duration), flex: 2),
        _cell('الدرجة الكلية', fmtNum(exam.total), flex: 2),
      ],
    ),
    pw.SizedBox(height: 6),
    pw.Row(
      children: <pw.Widget>[
        _fillBox('اسم الطالب', flex: 6),
        _fillBox('الرقم الجامعي / رقم الطالب', flex: 3),
      ],
    ),
    pw.SizedBox(height: 7),
    pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: pw.BoxDecoration(
        color: _brand,
        borderRadius: pw.BorderRadius.circular(3),
      ),
      child: _t('استعن بالله ثم أجب عن الأسئلة التالية بوضوح، مع توضيح الخطوات والأمثلة حيثما يلزم.',
          size: 9.5, bold: true, color: PdfColors.white,
          align: pw.TextAlign.center),
    ),
    pw.SizedBox(height: 7),
  ];

  var sec = 0;
  var n = 0;
  for (final t in examTypeOrder) {
    final group = vq.where((v) => v.q.type == t).toList();
    if (group.isEmpty) continue;
    final pts = group.fold<double>(0, (a, v) => a + v.q.points);
    children.add(
      _sectionBar(
        'السؤال ${ordinalAr(sec)}: ${typeInstruction(t)}',
        '${group.length} ${group.length == 1 ? 'سؤال' : 'أسئلة'} — ${fmtNum(pts)} درجة',
      ),
    );
    sec++;
    for (final v in group) {
      n++;
      children.add(_questionBlock(n, v));
    }
  }
  children.add(pw.SizedBox(height: 6));
  children.add(
    _t('— انتهت الأسئلة، مع أطيب التمنيات بالتوفيق —',
        size: 10, color: _grey, align: pw.TextAlign.center),
  );

  final doc = pw.Document(title: exam.title, author: institute);
  doc.addPage(_page(theme, children, '${exam.title} — $courseName — النموذج $variant'));
  return doc.save();
}

// ======================= ورقة الإجابة النموذجية =======================

String _shorten(String s, int max) {
  final t = s.replaceAll(RegExp(r'\s+'), ' ').trim();
  return t.length <= max ? t : '${t.substring(0, max)}…';
}

String _modelAnswer(VQuestion v) {
  final q = v.q;
  switch (q.type) {
    case QType.mcq:
      final pos = v.correctPosition;
      if (pos < 0) return '—';
      return '${_letters[pos % _letters.length]}) ${q.options[v.optionOrder[pos]]}';
    case QType.tf:
      return q.answer == 'true' ? 'صح' : 'خطأ';
    case QType.fill:
      return q.answer.isEmpty ? '—' : q.answer.replaceAll('|', '  أو  ');
    case QType.essay:
      return q.answer.isEmpty ? 'تصحيح يدوي حسب الفكرة العامة' : q.answer;
  }
}

pw.Widget _keyRow(int n, VQuestion v) {
  return pw.Container(
    padding: const pw.EdgeInsets.symmetric(vertical: 5, horizontal: 4),
    decoration: pw.BoxDecoration(
      border: pw.Border(bottom: pw.BorderSide(color: _line, width: 0.5)),
    ),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: <pw.Widget>[
        pw.SizedBox(width: 28, child: _t('$n', bold: true)),
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: <pw.Widget>[
              _t(_modelAnswer(v), size: 11, bold: true, color: _okGreen),
              _t(_shorten(v.q.text, 90), size: 8.5, color: _grey),
            ],
          ),
        ),
        pw.SizedBox(
          width: 46,
          child: _t(fmtNum(v.q.points), align: pw.TextAlign.center),
        ),
      ],
    ),
  );
}

/// ورقة الإجابة النموذجية للمصحّح (للنموذج [variant]).
Future<Uint8List> buildAnswerKeyPdf({
  required Exam exam,
  required String variant,
  required String institute,
  required String courseName,
}) async {
  final theme = await _theme();
  final vq = buildVariant(exam, variant);
  final children = <pw.Widget>[
    _header(
      institute: institute,
      courseName: courseName,
      title: exam.title,
      variant: variant,
      showVariant: exam.shuffleB,
      tag: 'نموذج الإجابة — $courseName',
    ),
    pw.SizedBox(height: 8),
    pw.Row(
      children: <pw.Widget>[
        _cell('التاريخ', fmtDate(exam.date), flex: 2),
        _cell('عدد الأسئلة', '${exam.items.length}', flex: 2),
        _cell('الدرجة الكلية', fmtNum(exam.total), flex: 2),
        _cell('رمز الاختبار', exam.code, flex: 2),
      ],
    ),
    pw.SizedBox(height: 10),
  ];
  var sec = 0;
  var n = 0;
  for (final t in examTypeOrder) {
    final group = vq.where((v) => v.q.type == t).toList();
    if (group.isEmpty) continue;
    final pts = group.fold<double>(0, (a, v) => a + v.q.points);
    children.add(
      _sectionBar(
        'السؤال ${ordinalAr(sec)}: ${t.label}',
        '${group.length} — ${fmtNum(pts)} درجة',
      ),
    );
    sec++;
    children.add(
      pw.Container(
        padding: const pw.EdgeInsets.symmetric(vertical: 3, horizontal: 4),
        child: pw.Row(
          children: <pw.Widget>[
            pw.SizedBox(width: 28, child: _t('م', size: 9, color: _grey)),
            pw.Expanded(child: _t('الإجابة الصحيحة', size: 9, color: _grey)),
            pw.SizedBox(
              width: 46,
              child: _t('الدرجة', size: 9, color: _grey, align: pw.TextAlign.center),
            ),
          ],
        ),
      ),
    );
    for (final v in group) {
      n++;
      children.add(_keyRow(n, v));
    }
  }
  children.add(pw.SizedBox(height: 10));
  children.add(
    _t('مجموع الدرجات: ${fmtNum(exam.total)}',
        size: 12, bold: true, align: pw.TextAlign.center),
  );
  final doc = pw.Document(title: 'نموذج الإجابة - ${exam.title}', author: institute);
  doc.addPage(_page(theme, children, 'نموذج الإجابة — ${exam.title} — النموذج $variant'));
  return doc.save();
}
