import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:typed_data';
import '../../utils/constants.dart';
import '../../services/database_helper.dart';
import '../../services/skill_service.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class CVBuilderPage extends StatefulWidget {
  final int studentId;

  const CVBuilderPage({super.key, required this.studentId});

  @override
  State<CVBuilderPage> createState() => _CVBuilderPageState();
}

class _CVBuilderPageState extends State<CVBuilderPage> {
  final DatabaseHelper _db = DatabaseHelper();
  final SkillService _skillService = SkillService();

  Map<String, dynamic>? _userData;
  List<Map<String, dynamic>> _skills = [];
  List<Map<String, dynamic>> _experiences = [];
  bool _isLoading = true;
  int _selectedTemplate = 0;

  final List<Map<String, dynamic>> _templates = [
    {'name': 'احترافي داكن', 'icon': Icons.view_sidebar},
    {'name': 'متدرج حديث', 'icon': Icons.gradient},
    {'name': 'كلاسيكي', 'icon': Icons.article},
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final userResult = await _db.query(
        'SELECT u.*, s.bio FROM users u LEFT JOIN students s ON u.id = s.user_id WHERE u.id = @id',
        params: {'id': widget.studentId},
      );
      final skills = await _skillService.getStudentSkills(widget.studentId);
      final expResult = await _db.query(
        'SELECT * FROM user_experiences WHERE student_id = @id ORDER BY start_date DESC',
        params: {'id': widget.studentId},
      );

      setState(() {
        _userData = userResult.isNotEmpty ? userResult.first.toColumnMap() : null;
        _skills = skills;
        _experiences = expResult.map((r) => r.toColumnMap()).toList();
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading CV data: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('مصمم السيرة الذاتية'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            tooltip: 'حفظ كملف PDF',
            onPressed: _saveAsPdf,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Template Selection
                Container(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('اختر القالب:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 80,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _templates.length,
                          itemBuilder: (context, index) {
                            final template = _templates[index];
                            final isSelected = _selectedTemplate == index;
                            return GestureDetector(
                              onTap: () => setState(() => _selectedTemplate = index),
                              child: Container(
                                width: 100,
                                margin: const EdgeInsets.only(left: 12),
                                decoration: BoxDecoration(
                                  color: isSelected ? AppConstants.primaryColor.withOpacity(0.1) : Colors.white,
                                  border: Border.all(
                                    color: isSelected ? AppConstants.primaryColor : Colors.grey[300]!,
                                    width: isSelected ? 3 : 1,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(template['icon'], color: isSelected ? AppConstants.primaryColor : Colors.grey),
                                    const SizedBox(height: 4),
                                    Text(
                                      template['name'],
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),

                // HTML Preview
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SingleChildScrollView(
                        child: Html(
                          data: _getHtmlTemplate(_selectedTemplate),
                          style: {
                            "body": Style(margin: Margins.zero, padding: HtmlPaddings.zero),
                          },
                        ),
                      ),
                    ),
                  ),
                ),

                // Action buttons
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _saveAsPdf,
                      icon: const Icon(Icons.picture_as_pdf),
                      label: const Text('حفظ كملف PDF', style: TextStyle(fontSize: 16)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppConstants.primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Future<void> _saveAsPdf() async {
    // Navigate to PDF preview page with print/save options
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text('معاينة PDF - ${_templates[_selectedTemplate]['name']}'),
            backgroundColor: AppConstants.primaryColor,
            foregroundColor: Colors.white,
          ),
          body: PdfPreview(
            build: (format) => _buildPdf(format),
            canChangeOrientation: false,
            canChangePageFormat: false,
            allowSharing: true,
            allowPrinting: true,
            initialPageFormat: PdfPageFormat.a4,
            pdfFileName: 'CV_${_userData?['full_name'] ?? 'student'}.pdf',
          ),
        ),
      ),
    );
  }

  Future<Uint8List> _buildPdf(PdfPageFormat format) async {
    final pdf = pw.Document();
    
    // Load Arabic font
    final arabicFont = await PdfGoogleFonts.cairoRegular();
    final arabicBoldFont = await PdfGoogleFonts.cairoBold();

    final name = _userData?['full_name'] ?? 'الاسم';
    final email = _userData?['email'] ?? '';
    final phone = _userData?['phone'] ?? '';
    final bio = _userData?['bio'] ?? 'ملخص موجز عن خبراتي ومهاراتي.';

    switch (_selectedTemplate) {
      case 0:
        pdf.addPage(_buildTemplate1Pdf(format, arabicFont, arabicBoldFont, name, email, phone, bio));
        break;
      case 1:
        pdf.addPage(_buildTemplate2Pdf(format, arabicFont, arabicBoldFont, name, email, phone, bio));
        break;
      case 2:
        pdf.addPage(_buildTemplate3Pdf(format, arabicFont, arabicBoldFont, name, email, phone, bio));
        break;
    }

    return pdf.save();
  }

  // PDF Template 1: Dark Sidebar
  pw.Page _buildTemplate1Pdf(PdfPageFormat format, pw.Font font, pw.Font boldFont, String name, String email, String phone, String bio) {
    const sidebarColor = PdfColor.fromInt(0xFF0f172a);
    const accentColor = PdfColor.fromInt(0xFF93c5fd);

    return pw.Page(
      pageFormat: format,
      textDirection: pw.TextDirection.rtl,
      theme: pw.ThemeData.withFont(base: font, bold: boldFont),
      build: (context) {
        return pw.Row(
          children: [
            // Main Content
            pw.Expanded(
              child: pw.Padding(
                padding: const pw.EdgeInsets.all(24),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('الملخص', style: pw.TextStyle(font: boldFont, fontSize: 14)),
                    pw.Divider(),
                    pw.Text(bio, style: pw.TextStyle(font: font, fontSize: 11)),
                    pw.SizedBox(height: 20),
                    pw.Text('الخبرات', style: pw.TextStyle(font: boldFont, fontSize: 14)),
                    pw.Divider(),
                    ..._experiences.map((exp) => pw.Container(
                      margin: const pw.EdgeInsets.only(bottom: 10),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text('${exp['title'] ?? ''} - ${exp['company_name'] ?? ''}', style: pw.TextStyle(font: boldFont, fontSize: 11)),
                          if (exp['description'] != null)
                            pw.Text(exp['description'], style: pw.TextStyle(font: font, fontSize: 10)),
                        ],
                      ),
                    )),
                  ],
                ),
              ),
            ),
            // Sidebar
            pw.Container(
              width: 180,
              color: sidebarColor,
              padding: const pw.EdgeInsets.all(16),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(name, style: pw.TextStyle(font: boldFont, fontSize: 18, color: PdfColors.white)),
                  pw.SizedBox(height: 4),
                  pw.Text('مطور برمجيات', style: pw.TextStyle(font: font, fontSize: 10, color: accentColor)),
                  pw.SizedBox(height: 20),
                  pw.Text('التواصل', style: pw.TextStyle(font: boldFont, fontSize: 10, color: accentColor)),
                  pw.SizedBox(height: 6),
                  pw.Text(phone, style: pw.TextStyle(font: font, fontSize: 9, color: PdfColors.white)),
                  pw.Text(email, style: pw.TextStyle(font: font, fontSize: 9, color: PdfColors.white)),
                  pw.SizedBox(height: 20),
                  pw.Text('المهارات', style: pw.TextStyle(font: boldFont, fontSize: 10, color: accentColor)),
                  pw.SizedBox(height: 6),
                  pw.Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: _skills.map((s) => pw.Container(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.white),
                        borderRadius: pw.BorderRadius.circular(10),
                      ),
                      child: pw.Text(s['name'] ?? '', style: pw.TextStyle(font: font, fontSize: 8, color: PdfColors.white)),
                    )).toList(),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  // PDF Template 2: Gradient Header
  pw.Page _buildTemplate2Pdf(PdfPageFormat format, pw.Font font, pw.Font boldFont, String name, String email, String phone, String bio) {
    const primaryColor = PdfColor.fromInt(0xFF1e40af);

    return pw.Page(
      pageFormat: format,
      textDirection: pw.TextDirection.rtl,
      theme: pw.ThemeData.withFont(base: font, bold: boldFont),
      margin: pw.EdgeInsets.zero,
      build: (context) {
        return pw.Column(
          children: [
            // Header
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(24),
              color: primaryColor,
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(name, style: pw.TextStyle(font: boldFont, fontSize: 24, color: PdfColors.white)),
                      pw.Text('مطور برمجيات', style: pw.TextStyle(font: font, fontSize: 11, color: PdfColors.white)),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(phone, style: pw.TextStyle(font: font, fontSize: 10, color: PdfColors.white)),
                      pw.Text(email, style: pw.TextStyle(font: font, fontSize: 10, color: PdfColors.white)),
                    ],
                  ),
                ],
              ),
            ),
            // Content
            pw.Expanded(
              child: pw.Padding(
                padding: const pw.EdgeInsets.all(20),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(
                      flex: 2,
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text('الخبرات', style: pw.TextStyle(font: boldFont, fontSize: 13)),
                          pw.SizedBox(height: 8),
                          ..._experiences.map((exp) => pw.Container(
                            margin: const pw.EdgeInsets.only(bottom: 10),
                            child: pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: [
                                pw.Text('${exp['title'] ?? ''} - ${exp['company_name'] ?? ''}', style: pw.TextStyle(font: boldFont, fontSize: 11)),
                                if (exp['description'] != null)
                                  pw.Text(exp['description'], style: pw.TextStyle(font: font, fontSize: 10)),
                              ],
                            ),
                          )),
                        ],
                      ),
                    ),
                    pw.SizedBox(width: 20),
                    pw.SizedBox(
                      width: 140,
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text('المهارات', style: pw.TextStyle(font: boldFont, fontSize: 13)),
                          pw.SizedBox(height: 8),
                          pw.Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            children: _skills.map((s) => pw.Container(
                              padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: pw.BoxDecoration(
                                color: const PdfColor.fromInt(0xFFeff6ff),
                                borderRadius: pw.BorderRadius.circular(10),
                              ),
                              child: pw.Text(s['name'] ?? '', style: pw.TextStyle(font: boldFont, fontSize: 9, color: primaryColor)),
                            )).toList(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // PDF Template 3: Classic
  pw.Page _buildTemplate3Pdf(PdfPageFormat format, pw.Font font, pw.Font boldFont, String name, String email, String phone, String bio) {
    return pw.Page(
      pageFormat: format,
      textDirection: pw.TextDirection.rtl,
      theme: pw.ThemeData.withFont(base: font, bold: boldFont),
      margin: const pw.EdgeInsets.all(24),
      build: (context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // Header
            pw.Container(
              padding: const pw.EdgeInsets.only(bottom: 10),
              decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(width: 2))),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(name, style: pw.TextStyle(font: boldFont, fontSize: 22)),
                  pw.SizedBox(height: 6),
                  pw.Wrap(
                    spacing: 14,
                    children: [
                      pw.Text('مطور برمجيات', style: pw.TextStyle(font: font, fontSize: 11)),
                      pw.Text('الهاتف: $phone', style: pw.TextStyle(font: font, fontSize: 11)),
                      pw.Text('البريد: $email', style: pw.TextStyle(font: font, fontSize: 11)),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 16),
            pw.Text('الملخص', style: pw.TextStyle(font: boldFont, fontSize: 13)),
            pw.Divider(),
            pw.Text(bio, style: pw.TextStyle(font: font, fontSize: 11)),
            pw.SizedBox(height: 16),
            pw.Text('الخبرات', style: pw.TextStyle(font: boldFont, fontSize: 13)),
            pw.Divider(),
            ..._experiences.map((exp) => pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 8),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('${exp['title'] ?? ''} - ${exp['company_name'] ?? ''}', style: pw.TextStyle(font: boldFont, fontSize: 11)),
                  if (exp['description'] != null)
                    pw.Text('• ${exp['description']}', style: pw.TextStyle(font: font, fontSize: 10)),
                ],
              ),
            )),
            pw.SizedBox(height: 16),
            pw.Text('المهارات', style: pw.TextStyle(font: boldFont, fontSize: 13)),
            pw.Divider(),
            pw.Wrap(
              spacing: 12,
              runSpacing: 6,
              children: _skills.map((s) => pw.Text('• ${s['name']}', style: pw.TextStyle(font: font, fontSize: 11))).toList(),
            ),
          ],
        );
      },
    );
  }

  String _getHtmlTemplate(int templateIndex) {
    final name = _userData?['full_name'] ?? 'الاسم';
    final email = _userData?['email'] ?? 'email@example.com';
    final phone = _userData?['phone'] ?? '+967 XXX XXX XXX';
    
    final skillsHtml = _skills.map((s) => '<span class="pill">${s['name']}</span>').join('\n');
    final skillsGrid = _skills.map((s) => '<div class="p">• ${s['name']}</div>').join('\n');
    final skillsTags = _skills.map((s) => '<span class="tag">${s['name']}</span>').join('\n');
    
    final experiencesHtml1 = _experiences.map((exp) => '''
      <div class="item">
        <div class="item-head">
          <h4>${exp['title'] ?? 'منصب'} — ${exp['company_name'] ?? 'شركة'}</h4>
          <span>${_formatDate(exp['start_date'])} — ${_formatDate(exp['end_date']) ?? 'الآن'}</span>
        </div>
        <ul>
          ${exp['description'] != null ? '<li>${exp['description']}</li>' : ''}
        </ul>
      </div>
    ''').join('\n');

    final experiencesHtml2 = _experiences.map((exp) => '''
      <div class="item">
        <div class="row">
          <h4>${exp['title'] ?? 'منصب'} — ${exp['company_name'] ?? 'شركة'}</h4>
          <span>${_formatDate(exp['start_date'])} — ${_formatDate(exp['end_date']) ?? 'الآن'}</span>
        </div>
        <ul>
          ${exp['description'] != null ? '<li>${exp['description']}</li>' : ''}
        </ul>
      </div>
    ''').join('\n');

    final experiencesHtml3 = _experiences.map((exp) => '''
      <div class="item">
        <div class="top">
          <span>${exp['title'] ?? 'منصب'} — ${exp['company_name'] ?? 'شركة'}</span>
          <span class="small">${_formatDate(exp['start_date'])} — ${_formatDate(exp['end_date']) ?? 'الآن'}</span>
        </div>
        <ul>
          ${exp['description'] != null ? '<li>${exp['description']}</li>' : ''}
        </ul>
      </div>
    ''').join('\n');

    switch (templateIndex) {
      case 0:
        return _template1(name, email, phone, skillsHtml, experiencesHtml1);
      case 1:
        return _template2(name, email, phone, skillsTags, experiencesHtml2);
      case 2:
        return _template3(name, email, phone, skillsGrid, experiencesHtml3);
      default:
        return _template1(name, email, phone, skillsHtml, experiencesHtml1);
    }
  }

  String _formatDate(dynamic date) {
    if (date == null) return 'الآن';
    if (date is DateTime) {
      return '${date.year}';
    }
    return date.toString().split('-').first;
  }

  // ==================== Template 1: Professional Dark Sidebar ====================
  String _template1(String name, String email, String phone, String skills, String experiences) {
    return '''
<!doctype html>
<html lang="ar" dir="rtl">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>CV - $name</title>
  <style>
    @page { size: A4; margin: 12mm; }
    * { box-sizing: border-box; }
    html, body { height: 100%; }
    body {
      margin: 0;
      font-family: "Segoe UI", Tahoma, Arial, sans-serif;
      color: #111;
      background: #f3f4f6;
    }
    .page {
      width: 210mm;
      min-height: 297mm;
      margin: 10mm auto;
      background: #fff;
      box-shadow: 0 6px 24px rgba(0,0,0,.12);
      border-radius: 10px;
      overflow: hidden;
      display: grid;
      grid-template-columns: 72mm 1fr;
    }
    @media print {
      body { background: #fff; }
      .page { margin: 0; box-shadow: none; border-radius: 0; }
    }

    .side {
      background: #0f172a;
      color: #e5e7eb;
      padding: 14mm 10mm;
    }
    .main {
      padding: 14mm 12mm;
    }

    .name {
      font-size: 22px;
      font-weight: 800;
      line-height: 1.2;
      margin: 0 0 6px;
      color: #fff;
    }
    .title {
      margin: 0 0 14px;
      font-size: 13px;
      color: #cbd5e1;
    }

    .block { margin: 14px 0 0; }
    .h {
      font-size: 12px;
      letter-spacing: .4px;
      font-weight: 800;
      text-transform: uppercase;
      margin: 0 0 8px;
      color: #93c5fd;
    }

    .kv { display: grid; gap: 6px; font-size: 12px; }
    .kv div { display: flex; gap: 8px; align-items: baseline; }
    .kv b { color: #fff; min-width: 52px; font-size: 11px; opacity: .9; }

    .pillrow { display: flex; flex-wrap: wrap; gap: 6px; }
    .pill {
      border: 1px solid rgba(255,255,255,.18);
      padding: 5px 8px;
      border-radius: 999px;
      font-size: 11px;
      color: #e5e7eb;
    }

    .summary {
      font-size: 12.5px;
      line-height: 1.8;
      color: #111827;
      margin: 0;
    }

    .section { margin-top: 16px; }
    .section-title {
      font-size: 13px;
      margin: 0 0 10px;
      font-weight: 900;
      color: #0f172a;
      display: flex;
      align-items: center;
      gap: 8px;
    }
    .section-title::before {
      content: "";
      width: 14px;
      height: 4px;
      border-radius: 999px;
      background: #0f172a;
      display: inline-block;
    }

    .item { margin: 0 0 12px; }
    .item-head {
      display: flex;
      justify-content: space-between;
      gap: 10px;
      align-items: baseline;
    }
    .item-head h4 {
      margin: 0;
      font-size: 12.8px;
      font-weight: 800;
      color: #111827;
    }
    .item-head span {
      font-size: 11px;
      color: #6b7280;
      white-space: nowrap;
    }
    ul { margin: 0; padding: 0 18px 0 0; }
    li { font-size: 12px; line-height: 1.7; color: #111827; margin: 3px 0; }
  </style>
</head>

<body>
  <div class="page">
    <aside class="side">
      <h1 class="name">$name</h1>
      <p class="title">مطوّر برمجيات</p>

      <div class="block">
        <div class="h">التواصل</div>
        <div class="kv">
          <div><b>هاتف</b><span>$phone</span></div>
          <div><b>بريد</b><span>$email</span></div>
        </div>
      </div>

      <div class="block">
        <div class="h">المهارات</div>
        <div class="pillrow">
          $skills
        </div>
      </div>

      <div class="block">
        <div class="h">اللغات</div>
        <div class="kv">
          <div><b>العربية</b><span>ممتاز</span></div>
          <div><b>English</b><span>جيد جدًا</span></div>
        </div>
      </div>
    </aside>

    <main class="main">
      <section class="section">
        <h2 class="section-title">الملخص</h2>
        <p class="summary">
          مطوّر برمجيات بخبرة في بناء تطبيقات وأنظمة متكاملة.
        </p>
      </section>

      <section class="section">
        <h2 class="section-title">الخبرات</h2>
        $experiences
      </section>
    </main>
  </div>
</body>
</html>
''';
  }

  // ==================== Template 2: Modern Gradient Header ====================
  String _template2(String name, String email, String phone, String skills, String experiences) {
    return '''
<!doctype html>
<html lang="ar" dir="rtl">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>CV - $name</title>
  <style>
    @page { size: A4; margin: 12mm; }
    * { box-sizing: border-box; }
    body {
      margin: 0;
      font-family: "Segoe UI", Tahoma, Arial, sans-serif;
      background: #f5f7fb;
      color: #0b1220;
    }
    .page {
      width: 210mm;
      min-height: 297mm;
      margin: 10mm auto;
      background: #fff;
      border-radius: 14px;
      box-shadow: 0 8px 28px rgba(0,0,0,.10);
      overflow: hidden;
    }
    @media print {
      body { background: #fff; }
      .page { margin: 0; box-shadow: none; border-radius: 0; }
    }

    header {
      padding: 14mm 12mm 10mm;
      background: linear-gradient(135deg, #0ea5e9, #1e40af);
      color: #fff;
    }
    .top {
      display: grid;
      grid-template-columns: 1fr auto;
      gap: 12px;
      align-items: end;
    }
    h1 { margin: 0; font-size: 26px; font-weight: 900; }
    .role { margin: 4px 0 0; opacity: .9; font-size: 13px; }
    .contact {
      display: grid;
      gap: 4px;
      font-size: 11.5px;
      text-align: left;
      direction: ltr;
    }

    .content {
      padding: 10mm 12mm 14mm;
      display: grid;
      grid-template-columns: 1fr 68mm;
      gap: 12mm;
    }

    .card {
      border: 1px solid #e5e7eb;
      border-radius: 12px;
      padding: 10px 12px;
      background: #fff;
      margin-bottom: 10px;
    }

    .section-title {
      margin: 0 0 8px;
      font-size: 13px;
      font-weight: 900;
      color: #0b1220;
      display: flex;
      align-items: center;
      gap: 8px;
    }
    .dot {
      width: 8px; height: 8px; border-radius: 50%;
      background: #1e40af;
      display: inline-block;
    }

    .summary { margin: 0; font-size: 12.5px; line-height: 1.8; color: #111827; }
    .item { margin-top: 10px; }
    .row {
      display: flex; justify-content: space-between; gap: 10px; align-items: baseline;
    }
    .row h4 { margin: 0; font-size: 12.6px; font-weight: 800; }
    .row span { font-size: 11px; color: #6b7280; white-space: nowrap; }
    ul { margin: 0; padding: 0 18px 0 0; }
    li { margin: 3px 0; font-size: 12px; line-height: 1.7; }

    .tags { display: flex; flex-wrap: wrap; gap: 6px; }
    .tag {
      background: #eff6ff;
      border: 1px solid #dbeafe;
      color: #1e40af;
      padding: 5px 8px;
      border-radius: 999px;
      font-size: 11px;
      font-weight: 700;
    }
  </style>
</head>

<body>
  <div class="page">
    <header>
      <div class="top">
        <div>
          <h1>$name</h1>
          <p class="role">مطور برمجيات</p>
        </div>
        <div class="contact">
          <div>$phone</div>
          <div>$email</div>
        </div>
      </div>
    </header>

    <div class="content">
      <div>
        <div class="card">
          <h2 class="section-title"><span class="dot"></span>الملخص</h2>
          <p class="summary">
            ملخص موجز عن خبراتي ومهاراتي الأساسية.
          </p>
        </div>

        <div class="card">
          <h2 class="section-title"><span class="dot"></span>الخبرات</h2>
          $experiences
        </div>
      </div>

      <aside>
        <div class="card">
          <h2 class="section-title"><span class="dot"></span>المهارات</h2>
          <div class="tags">
            $skills
          </div>
        </div>

        <div class="card">
          <h2 class="section-title"><span class="dot"></span>اللغات</h2>
          <p>العربية - ممتاز</p>
          <p>English - جيد جداً</p>
        </div>
      </aside>
    </div>
  </div>
</body>
</html>
''';
  }

  // ==================== Template 3: Classic Minimal ====================
  String _template3(String name, String email, String phone, String skills, String experiences) {
    return '''
<!doctype html>
<html lang="ar" dir="rtl">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>CV - $name</title>
  <style>
    @page { size: A4; margin: 14mm; }
    * { box-sizing: border-box; }
    body {
      margin: 0;
      font-family: Arial, "Segoe UI", Tahoma, sans-serif;
      background: #eee;
      color: #111;
    }
    .page {
      width: 210mm;
      min-height: 297mm;
      margin: 10mm auto;
      background: #fff;
      padding: 0;
      box-shadow: 0 6px 22px rgba(0,0,0,.12);
    }
    @media print {
      body { background: #fff; }
      .page { margin: 0; box-shadow: none; }
    }

    .wrap { padding: 14mm; }

    header {
      border-bottom: 2px solid #111;
      padding-bottom: 10px;
      margin-bottom: 12px;
    }
    h1 { margin: 0; font-size: 22px; font-weight: 800; }
    .meta {
      margin-top: 6px;
      font-size: 12px;
      color: #111;
      display: flex;
      flex-wrap: wrap;
      gap: 10px 14px;
    }
    .meta span { white-space: nowrap; }

    h2 {
      font-size: 13px;
      margin: 14px 0 6px;
      font-weight: 800;
      text-transform: uppercase;
      letter-spacing: .4px;
    }
    .line { border-top: 1px solid #111; margin: 6px 0 10px; }

    .p { margin: 0; font-size: 12.5px; line-height: 1.8; }
    .item { margin: 10px 0; }
    .item .top {
      display: flex;
      justify-content: space-between;
      gap: 12px;
      align-items: baseline;
      font-size: 12.5px;
      font-weight: 700;
    }
    ul { margin: 6px 0 0; padding: 0 18px 0 0; }
    li { margin: 3px 0; font-size: 12px; line-height: 1.7; }

    .grid2 {
      display: grid;
      grid-template-columns: 1fr 1fr;
      gap: 10px 18px;
    }
    .small { font-size: 12px; }
  </style>
</head>

<body>
  <div class="page">
    <div class="wrap">
      <header>
        <h1>$name</h1>
        <div class="meta">
          <span>مطور برمجيات</span>
          <span>الهاتف: $phone</span>
          <span>البريد: $email</span>
        </div>
      </header>

      <section>
        <h2>الملخص</h2>
        <div class="line"></div>
        <p class="p">ملخص موجز عن خبراتي ومهاراتي الأساسية.</p>
      </section>

      <section>
        <h2>الخبرات</h2>
        <div class="line"></div>
        $experiences
      </section>

      <section>
        <h2>المهارات</h2>
        <div class="line"></div>
        <div class="grid2">
          $skills
        </div>
      </section>
    </div>
  </div>
</body>
</html>
''';
  }
}
