import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'models.dart';

const _navy = PdfColor.fromInt(0xFF17477F);
const _blue = PdfColor.fromInt(0xFF2C6FA8);
const _pale = PdfColor.fromInt(0xFFEAF2F8);

Future<pw.ThemeData> _theme() async => pw.ThemeData.withFont(
  base: pw.Font.ttf(await rootBundle.load('assets/fonts/Cairo-Regular.ttf')),
  bold: pw.Font.ttf(await rootBundle.load('assets/fonts/Cairo-Bold.ttf')),
);

Future<Uint8List?> _fileBytes(String? path) async {
  if (path == null || path.isEmpty) return null;
  try { final f = File(path); if (await f.exists()) return await f.readAsBytes(); } catch (_) {}
  return null;
}

String _date(String? value) {
  if (value == null || value.isEmpty) return '—';
  final d = DateTime.tryParse(value);
  if (d == null) return value;
  return '${d.day}/${d.month}/${d.year}';
}

pw.Widget _cell(String s, pw.Font f, {double size = 8, bool bold = false}) => pw.Padding(
  padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 5),
  child: pw.Text(s, textAlign: pw.TextAlign.center, style: pw.TextStyle(font: f, fontSize: size, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
);

/// كشف فردي مصمم على بنية نموذج خالد: المادة، الفترة، الساعات، الدرجة والتقدير والمجموع والمعدل.
Future<Uint8List> buildStudentTranscript({
  required String institute, required Student student, required List<Course> courses,
  required Map<int,double> scores, required String Function(double) rating,
  required String cohort, String registrar = 'أ/ متعبة محمد فارع',
  String trainer = 'م/ أسامة محمد رامي', String director = 'أ/ نبيل عبدالرزاق القنبولي',
}) async {
  final theme = await _theme(); final doc = pw.Document();
  final total = courses.fold<double>(0, (a,c)=>a+(scores[c.id]??0));
  final complete = courses.isNotEmpty && courses.every((c)=>scores.containsKey(c.id));
  final avg = complete ? total/courses.length : null;
  doc.addPage(pw.Page(pageFormat: PdfPageFormat.a4.landscape, margin: const pw.EdgeInsets.all(24), theme: theme, build: (_) => pw.Directionality(textDirection: pw.TextDirection.rtl, child: pw.Container(
    decoration: pw.BoxDecoration(border: pw.Border.all(color:_navy,width:1.6)), padding: const pw.EdgeInsets.all(14),
    child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
      pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
        pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [pw.Text('الجمهورية اليمنية',style:pw.TextStyle(fontSize:11,fontWeight:pw.FontWeight.bold)),pw.Text('وزارة التربية والتعليم والبحث العلمي',style:const pw.TextStyle(fontSize:8)),pw.Text('مكتب التعليم الفني والتدريب المهني - زبيد',style:const pw.TextStyle(fontSize:8))]),
        pw.Column(children:[pw.Text(institute,style:pw.TextStyle(fontSize:15,fontWeight:pw.FontWeight.bold,color:_navy)),pw.Text('SMART SKILLS INSTITUTE',style:pw.TextStyle(fontSize:8,color:_blue)),pw.Text('كشف درجات الطالب',style:pw.TextStyle(fontSize:17,fontWeight:pw.FontWeight.bold,color:_navy))]),
        pw.Column(crossAxisAlignment:pw.CrossAxisAlignment.end,children:[pw.Text('القسم: الحاسوب',style:const pw.TextStyle(fontSize:9)),pw.Text('الدفعة: $cohort',style:const pw.TextStyle(fontSize:9)),pw.Text('رقم الطالب: ${student.number}',style:const pw.TextStyle(fontSize:9))]),
      ]),
      pw.Divider(color:_navy,thickness:1.5),
      pw.Text('اسم الطالب: ${student.name}',style:pw.TextStyle(fontSize:13,fontWeight:pw.FontWeight.bold)),
      pw.SizedBox(height:8),
      pw.Table(border:pw.TableBorder.all(color:PdfColors.grey700,width:.65), defaultVerticalAlignment:pw.TableCellVerticalAlignment.middle, children:[
        pw.TableRow(decoration:const pw.BoxDecoration(color:_pale),children:[_cell('م',theme.bold,bold:true),_cell('المادة',theme.bold,bold:true),_cell('الفترة من',theme.bold,bold:true),_cell('الفترة إلى',theme.bold,bold:true),_cell('عدد الساعات',theme.bold,bold:true),_cell('الدرجة النهائية',theme.bold,bold:true),_cell('الدرجة الحاصل عليها',theme.bold,bold:true),_cell('التقدير',theme.bold,bold:true),_cell('الملاحظات',theme.bold,bold:true)]),
        ...courses.asMap().entries.map((e){final c=e.value;final score=scores[c.id];return pw.TableRow(children:[_cell('${e.key+1}',theme.base),_cell(c.name,theme.base),_cell(_date(c.startDate),theme.base),_cell(_date(c.endDate),theme.base),_cell('${c.hours}',theme.base),_cell('100',theme.base),_cell(score?.toStringAsFixed(0)??'—',theme.base),_cell(score==null?'—':rating(score),theme.base),_cell('',theme.base)]);}),
        pw.TableRow(decoration:const pw.BoxDecoration(color:_pale),children:[_cell('',theme.base),_cell('المجموع',theme.bold,bold:true),_cell('',theme.base),_cell('',theme.base),_cell('${courses.fold<int>(0,(a,c)=>a+c.hours)}',theme.bold,bold:true),_cell('${courses.length*100}',theme.bold,bold:true),_cell(total.toStringAsFixed(0),theme.bold,bold:true),_cell('',theme.base),_cell('',theme.base)]),
      ]),
      pw.SizedBox(height:10),
      pw.Row(children:[pw.Expanded(child:pw.Text('المعدل: ${avg?.toStringAsFixed(2) ?? 'غير مكتمل'}${avg==null?'':'%'}',style:pw.TextStyle(fontSize:13,fontWeight:pw.FontWeight.bold,color:_navy))),pw.Expanded(child:pw.Text('التقدير العام: ${avg==null?'غير مكتمل':rating(avg)}',style:pw.TextStyle(fontSize:13,fontWeight:pw.FontWeight.bold,color:_navy))),pw.Expanded(child:pw.Text('حالة الرصد: ${complete?'مكتمل':'غير مكتمل'}',style:const pw.TextStyle(fontSize:10)))]),
      pw.Spacer(), pw.Row(mainAxisAlignment:pw.MainAxisAlignment.spaceAround,children:[_sign('المسجل',registrar,theme.bold),_sign('قسم الحاسوب',trainer,theme.bold),_sign('مدير المعهد',director,theme.bold)]),
    ]))));
  return doc.save();
}

pw.Widget _sign(String title,String name,pw.Font f)=>pw.Column(children:[pw.Text(title,style:pw.TextStyle(fontSize:10,fontWeight:pw.FontWeight.bold)),pw.SizedBox(height:12),pw.Container(width:125,height:1,color:PdfColors.black),pw.SizedBox(height:5),pw.Text(name,style:pw.TextStyle(font: f,fontSize:9,color:_navy))]);

/// شهادة دبلوم أفقية بهوية زرقاء هندسية قابلة للتعبئة لكل طالب.
Future<Uint8List> buildDiplomaCertificate({
 required String institute, required Student student, required String diplomaName,
 required double? average, required String grade, required String registration,
 required String startDate, required String endDate, required String issueDate,
 String birthplace='—', String nationality='—', String birthDate='—', required int trainingHours,
 String registrar='أ/ متعبة محمد فارع', String trainer='م/ أسامة محمد رامي', String director='أ/ نبيل عبدالرزاق القنبولي',
 String? logoPath,
}) async {
 final theme=await _theme(); final doc=pw.Document(); final photo=await _fileBytes(student.photoPath); final logo=await _fileBytes(logoPath);
 final reg=pw.Font.ttf(await rootBundle.load('assets/fonts/Cairo-Regular.ttf'));
 doc.addPage(pw.Page(pageFormat:PdfPageFormat.a4.landscape,margin:const pw.EdgeInsets.all(18),theme:theme,build:(_){
  final dots=<pw.Widget>[];
  for(var y=0;y<8;y++){for(var x=0;x<22;x++){final dx=(x*31.0)+(y.isOdd?12:0);final dy=y*23.0;dots.add(pw.Positioned(left:dx,top:dy,child:pw.Container(width:4,height:4,decoration:const pw.BoxDecoration(color:PdfColor.fromInt(0xFFE6E8EA),shape:pw.BoxShape.circle))));}}
  return pw.Directionality(textDirection:pw.TextDirection.rtl,child:pw.Container(decoration:pw.BoxDecoration(border:pw.Border.all(color:_navy,width:2)),child:pw.Stack(children:[
   pw.Positioned(left:0,top:0,child:pw.Container(width:18,height:130,color:_blue)),
   pw.Positioned(right:0,bottom:0,child:pw.Container(width:18,height:140,color:_blue)),
   pw.Positioned(left:180,top:160,child:pw.SizedBox(width:600,height:190,child:pw.Stack(children:dots))),
   pw.Padding(padding:const pw.EdgeInsets.fromLTRB(24,18,24,16),child:pw.Column(crossAxisAlignment:pw.CrossAxisAlignment.stretch,children:[
    pw.Row(mainAxisAlignment:pw.MainAxisAlignment.spaceBetween,crossAxisAlignment:pw.CrossAxisAlignment.start,children:[
      pw.Column(crossAxisAlignment:pw.CrossAxisAlignment.start,children:[pw.Text('Republic of Yemen',style:pw.TextStyle(font:reg,fontSize:17,color:_navy)),pw.Text('Ministry of Education & Scientific Research',style:pw.TextStyle(font:reg,fontSize:8)),pw.Text('Technical Education & Vocational Training',style:pw.TextStyle(font:reg,fontSize:8)),pw.Text('$institute - Zabid',style:pw.TextStyle(font:reg,fontSize:8))]),
      pw.Column(children:[pw.Text('بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',style:pw.TextStyle(font:reg,fontSize:13)),pw.SizedBox(height:6),if(logo!=null)pw.Image(pw.MemoryImage(logo),width:58,height:48,fit:pw.BoxFit.contain) else pw.Text('✦',style:pw.TextStyle(fontSize:28,color:_navy)),pw.Text(institute,style:pw.TextStyle(fontSize:10,fontWeight:pw.FontWeight.bold,color:_navy)),pw.Text('SMART SKILLS INSTITUTE',style:pw.TextStyle(font:reg,fontSize:7,color:_navy))]),
      pw.Column(crossAxisAlignment:pw.CrossAxisAlignment.end,children:[pw.Text('الجمهورية اليمنية',style:pw.TextStyle(fontSize:15,fontWeight:pw.FontWeight.bold,color:_navy)),pw.Text('وزارة التربية والتعليم والبحث العلمي',style:const pw.TextStyle(fontSize:9)),pw.Text('مكتب التعليم الفني والتدريب المهني - زبيد',style:const pw.TextStyle(fontSize:8))]),
    ]),
    pw.SizedBox(height:3),pw.Text('شهادة دبلوم',textAlign:pw.TextAlign.center,style:pw.TextStyle(fontSize:22,fontWeight:pw.FontWeight.bold)),pw.Text('Certificate of Diploma',textAlign:pw.TextAlign.center,style:pw.TextStyle(font:reg,fontSize:25,fontWeight:pw.FontWeight.bold,color:_navy)),
    pw.SizedBox(height:4),pw.Row(crossAxisAlignment:pw.CrossAxisAlignment.start,children:[
      pw.Container(width:94,height:112,decoration:pw.BoxDecoration(border:pw.Border.all(color:_navy,width:1)),child:photo==null?pw.Center(child:pw.Text('صورة الطالب',style:const pw.TextStyle(fontSize:8))):pw.Image(pw.MemoryImage(photo),fit:pw.BoxFit.cover)),
      pw.SizedBox(width:14),pw.Expanded(child:pw.Column(crossAxisAlignment:pw.CrossAxisAlignment.stretch,children:[
       pw.Text('نشهد بأن الطالب / ${student.name}',style:pw.TextStyle(fontSize:13,fontWeight:pw.FontWeight.bold)),
       pw.Text('We certify that ${student.name}',style:pw.TextStyle(font:reg,fontSize:11,color:_blue)),
       pw.SizedBox(height:3),pw.Text('المولود في ($birthplace) بتاريخ ($birthDate) $nationality الجنسية.',style:pw.TextStyle(fontSize:10)),
       pw.Text('has successfully completed $diplomaName',style:pw.TextStyle(font:reg,fontSize:10,color:_blue)),
       pw.Text('بنجاح لمدة $trainingHours ساعة تدريبية، بتقدير عام ($grade) ومعدل عام (${average?.toStringAsFixed(2)??'—'}%).',style:pw.TextStyle(fontSize:11,fontWeight:pw.FontWeight.bold)),
       pw.Text('خلال الفترة من ${_date(startDate)} إلى ${_date(endDate)} — صدرت بتاريخ ${_date(issueDate)}.',style:const pw.TextStyle(fontSize:9)),
       pw.Text('رقم القيد: $registration',style:pw.TextStyle(fontSize:10,fontWeight:pw.FontWeight.bold,color:_navy)),
      ])),
    ]),
    pw.Spacer(),pw.Row(mainAxisAlignment:pw.MainAxisAlignment.spaceAround,children:[_sign('المسجل',registrar,theme.bold),_sign('قسم الحاسوب',trainer,theme.bold),_sign('مدير المعهد',director,theme.bold)]),
    pw.SizedBox(height:7),pw.Text('مرخص من وزارة التربية والتعليم والبحث العلمي',textAlign:pw.TextAlign.center,style:pw.TextStyle(fontSize:8,fontWeight:pw.FontWeight.bold)),
   ])),
  ]));
 }));
 return doc.save();
}
