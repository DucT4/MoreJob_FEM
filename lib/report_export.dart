import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart' show Color;
import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import 'numerology.dart';
import 'utilities.dart';

// ============================================================================
// ASSESSMENT & UTILITY TEXT REPORT BUILDERS (exact parity with more-job-fe)
// ============================================================================

const Map<String, String> assessmentGuideFaqs = {
  'disc':
      'Điểm các nhóm không cộng thành 100%. Bạn có thể đồng thời thể hiện nhiều phong cách; kết quả phụ thuộc bối cảnh và cách tự nhìn nhận.',
  'mi':
      'Bài này phản ánh mức đồng tình với các mô tả sở thích, không đo IQ, năng lực hoặc xác định một kiểu học cố định. Hãy kết hợp nhiều cách học và đánh giá qua trải nghiệm thực tế.',
};

const String assessmentDisclaimer =
    'Bộ câu hỏi tự biên soạn, chưa chuẩn hóa; không xác định năng lực hoặc điều kiện tuyển dụng.';

const String mbtiIntroDisclaimer =
    'Bộ tự đánh giá MoreJob, không phải MBTI chính thức.';

const String mbtiClosingDisclaimer =
    'Kết quả không đo năng lực và không quyết định nghề nghiệp.';

const String scamClosingDisclaimer =
    'Không kết luận tin là lừa đảo hoặc an toàn. Công cụ đối chiếu dấu hiệu trong văn bản và thông tin tự khai; không tra cứu pháp nhân.';

const String financeClosingDisclaimer =
    'Kết quả từ dữ liệu đã nhập, quy định đối chiếu 10/10/2026. Không thay thế quyết toán hoặc quyết định của cơ quan bảo hiểm. Xem căn cứ và phạm vi tính trên trang MoreJob.';

/// Builds the plain-text MBTI report matching `mbti-result.tsx` exactly.
String buildMbtiReport(MbtiScoreResult result) {
  final profile = mbtiProfiles
      .where((p) => p.code == result.code)
      .firstOrNull;
  final compatible = mbtiProfiles.where((p) {
    if (p.code.length != result.code.length) return false;
    for (var i = 0; i < result.code.length; i++) {
      final letter = result.code[i];
      if (letter != 'X' && letter != p.code[i]) return false;
    }
    return true;
  }).toList();

  final parts = <String>[
    'MBTI by MoreJob · ${result.code}',
    profile?.name ?? 'Có cặp xu hướng cân bằng',
    mbtiIntroDisclaimer,
    ...result.axes.map((a) {
      final labels = mbtiAxisLabels[a.axis]!;
      return '${a.axis}: ${labels[0]} ${a.percent}% / ${labels[1]} ${100 - a.percent}%';
    }),
    profile?.description ??
        'Các nhóm để tìm hiểu thêm: ${compatible.map((p) => p.code).join(', ')}',
    ...(profile?.strengths ?? const <String>[]),
    profile?.practice ??
        'Hãy quan sát thêm cách bạn phản ứng trong nhiều tình huống.',
    mbtiClosingDisclaimer,
  ];
  return parts.join('\n\n');
}

/// Builds the plain-text DISC or MI assessment report matching
/// `assessment-result.tsx` exactly.
String buildAssessmentReport({
  required String type,
  required List<QuizScoreItem> scores,
}) {
  final normalizedType = type.toLowerCase();
  final sorted = [...scores]..sort((a, b) => b.mean.compareTo(a.mean));
  final maxMean = sorted.isEmpty ? 0.0 : sorted.first.mean;
  final top = sorted.where((s) => (s.mean - maxMean).abs() < 1e-9).toList();
  final balanced = scores.isNotEmpty && top.length == scores.length;
  final title = balanced
      ? 'Các nhóm có điểm ngang nhau'
      : top.map((s) => s.label).join(' · ');
  final faq = assessmentGuideFaqs[normalizedType] ?? '';

  final parts = <String>[
    'MOREJOB · ${normalizedType.toUpperCase()} · KẾT QUẢ TỰ ĐÁNH GIÁ',
    title,
    faq,
    ...scores.map(
      (s) =>
          '${s.label}: ${s.mean.toStringAsFixed(2)}/5 (${s.percent}% mức đồng tình)\n${s.tip}',
    ),
    assessmentDisclaimer,
  ];
  return parts.join('\n\n');
}

/// Builds the plain-text scam check report matching `scam-tool.tsx` exactly.
String buildScamCheckReport(List<ScamFinding> findings) {
  final parts = <String>[
    'MOREJOB · RÀ SOÁT TUYỂN DỤNG',
    'Có ${findings.length} dấu hiệu cần xác minh.',
    ...findings.map((item) => '${item.label}\n${item.tip}'),
    scamClosingDisclaimer,
  ];
  return parts.join('\n\n');
}

/// Builds the plain-text salary / tax / insurance report matching
/// `utility-fields.tsx` (`ResultRows`) exactly.
String buildFinanceReport({
  required String title,
  required List<(String, String)> rows,
}) {
  final lines = <String>[
    'MOREJOB · KẾT QUẢ ƯỚC TÍNH',
    title,
    ...rows.map((row) => '${row.$1}: ${row.$2}'),
    financeClosingDisclaimer,
  ];
  return lines.join('\n');
}

/// Builds a concise plain-text summary for the numerology result.
String buildNumerologyReport(
  NumerologyResult result, {
  String? fullName,
  String? birthDate,
}) {
  final parts = <String>[
    'MOREJOB · THẦN SỐ HỌC VUI',
    if (fullName != null && fullName.trim().isNotEmpty)
      'Họ và tên: ${fullName.trim()}',
    if (birthDate != null && birthDate.trim().isNotEmpty)
      'Ngày sinh: ${birthDate.trim()}',
    'Số chủ đạo: ${result.lifePath} — ${result.profile.title}',
    result.profile.tagline,
    'Số ngày sinh: ${result.birthday}\n'
        'Số thái độ: ${result.attitude}\n'
        'Số biểu đạt: ${result.expression?.toString() ?? '—'}\n'
        'Số linh hồn: ${result.soul?.toString() ?? '—'}',
    'Điểm sáng: ${result.profile.strengths.join(', ')}',
    'Nhắc nhẹ: ${result.profile.reminders.join(', ')}',
    numerologyDisclaimerText,
  ];
  return parts.join('\n\n');
}

// ============================================================================
// BANK CV DATA, TEMPLATES & PDF BUILDER
// ============================================================================

class BankCvTemplateOption {
  const BankCvTemplateOption({
    required this.id,
    required this.label,
    required this.hexColor,
    required this.color,
  });

  final String id;
  final String label;
  final String hexColor;
  final Color color;

  PdfColor get pdfColor => PdfColor.fromHex(hexColor);
}

const List<BankCvTemplateOption> bankCvTemplates = [
  BankCvTemplateOption(
    id: 'classic',
    label: 'Chuyên nghiệp · Xanh dương',
    hexColor: '#1858a5',
    color: Color(0xFF1858A5),
  ),
  BankCvTemplateOption(
    id: 'modern',
    label: 'Hiện đại · Xanh lá',
    hexColor: '#12634d',
    color: Color(0xFF12634D),
  ),
  BankCvTemplateOption(
    id: 'morejob',
    label: 'MoreJob · Cam',
    hexColor: '#b84b00',
    color: Color(0xFFB84B00),
  ),
];

BankCvTemplateOption bankCvTemplateById(String id) {
  return bankCvTemplates.firstWhere(
    (t) => t.id == id,
    orElse: () => bankCvTemplates.first,
  );
}

class BankCvData {
  const BankCvData({
    this.name = '',
    this.contact = '',
    this.bank = '',
    this.position = '',
    this.objective = '',
    this.education = '',
    this.experience = '',
    this.skills = '',
    this.certificates = '',
  });

  final String name;
  final String contact;
  final String bank;
  final String position;
  final String objective;
  final String education;
  final String experience;
  final String skills;
  final String certificates;

  List<(String, String)> get nonEmptySections => [
    if (objective.trim().isNotEmpty) ('Mục tiêu nghề nghiệp', objective.trim()),
    if (education.trim().isNotEmpty) ('Học vấn', education.trim()),
    if (experience.trim().isNotEmpty) ('Kinh nghiệm / dự án', experience.trim()),
    if (skills.trim().isNotEmpty) ('Kỹ năng', skills.trim()),
    if (certificates.trim().isNotEmpty) ('Chứng chỉ', certificates.trim()),
  ];
}

// ============================================================================
// PDF VIETNAMESE FONT LOADER (single entry point)
// ============================================================================

const String kPdfRegularFontAsset = 'assets/fonts/Roboto-Regular.ttf';
const String kPdfBoldFontAsset = 'assets/fonts/Roboto-Bold.ttf';

class PdfFontPair {
  const PdfFontPair({required this.regular, required this.bold});
  final pw.Font regular;
  final pw.Font bold;
}

typedef PdfFontLoader = Future<PdfFontPair> Function();

/// Loads the bundled Vietnamese-capable Roboto TTF fonts for offline PDF
/// generation (`assets/fonts/Roboto-Regular.ttf` and
/// `assets/fonts/Roboto-Bold.ttf`).
Future<PdfFontPair> loadPdfFonts({AssetBundle? bundle}) async {
  final assetBundle = bundle ?? rootBundle;
  final regularData = await assetBundle.load(kPdfRegularFontAsset);
  final boldData = await assetBundle.load(kPdfBoldFontAsset);
  return PdfFontPair(
    regular: pw.Font.ttf(regularData),
    bold: pw.Font.ttf(boldData),
  );
}

/// Generates a Bank CV PDF matching `bankCvHtml` sections and accent styling.
Future<Uint8List> buildBankCvPdf(
  BankCvData cv, {
  String templateId = 'classic',
  PdfPageFormat pageFormat = PdfPageFormat.a4,
  PdfFontPair? fonts,
  PdfFontLoader? fontLoader,
}) async {
  final loadedFonts = fonts ?? await (fontLoader ?? loadPdfFonts)();
  final template = bankCvTemplateById(templateId);
  final accent = template.pdfColor;
  const bodyColor = PdfColor.fromInt(0xFF172B45);
  const dividerColor = PdfColor.fromInt(0xFFDDDDDD);

  final doc = pw.Document(
    title: cv.name.trim().isEmpty ? 'CV Ngân hàng' : 'CV ${cv.name.trim()}',
    author: 'MoreJob',
    theme: pw.ThemeData.withFont(
      base: loadedFonts.regular,
      bold: loadedFonts.bold,
    ),
  );

  final displayName = cv.name.trim().isEmpty
      ? 'HỌ VÀ TÊN ỨNG VIÊN'
      : cv.name.trim();
  final subtitleParts = [
    cv.position.trim(),
    cv.bank.trim(),
  ].where((part) => part.isNotEmpty).toList();

  doc.addPage(
    pw.MultiPage(
      pageFormat: pageFormat,
      margin: const pw.EdgeInsets.fromLTRB(36, 32, 36, 36),
      build: (context) => [
        pw.Container(
          width: double.infinity,
          height: 6,
          color: accent,
        ),
        pw.SizedBox(height: 18),
        pw.Text(
          displayName,
          style: pw.TextStyle(
            font: loadedFonts.bold,
            fontSize: 22,
            color: accent,
          ),
        ),
        if (subtitleParts.isNotEmpty) ...[
          pw.SizedBox(height: 6),
          pw.Text(
            subtitleParts.join(' · '),
            style: pw.TextStyle(
              font: loadedFonts.bold,
              fontSize: 12,
              color: bodyColor,
            ),
          ),
        ],
        if (cv.contact.trim().isNotEmpty) ...[
          pw.SizedBox(height: 4),
          pw.Text(
            cv.contact.trim(),
            style: pw.TextStyle(
              font: loadedFonts.regular,
              fontSize: 11,
              color: bodyColor,
            ),
          ),
        ],
        for (final section in cv.nonEmptySections) ...[
          pw.SizedBox(height: 18),
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.only(bottom: 4),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                bottom: pw.BorderSide(color: dividerColor, width: 1),
              ),
            ),
            child: pw.Text(
              section.$1,
              style: pw.TextStyle(
                font: loadedFonts.bold,
                fontSize: 13.5,
                color: bodyColor,
              ),
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            section.$2,
            style: pw.TextStyle(
              font: loadedFonts.regular,
              fontSize: 11,
              lineSpacing: 3,
              color: bodyColor,
            ),
          ),
        ],
      ],
    ),
  );

  return doc.save();
}

// ============================================================================
// INJECTABLE SHARE & PRINT HELPERS
// ============================================================================

typedef ShareTextCallback = Future<void> Function({
  required String filename,
  required String content,
  String? subject,
});

typedef SharePdfCallback = Future<void> Function({
  required String filename,
  required Uint8List bytes,
  String? subject,
});

typedef PrintPdfCallback = Future<void> Function({
  required String filename,
  required FutureOr<Uint8List> Function(PdfPageFormat format) onLayout,
});

class ReportExporter {
  const ReportExporter({
    this.shareTextHandler,
    this.sharePdfHandler,
    this.printPdfHandler,
    this.fontLoader,
  });

  static const ReportExporter defaultInstance = ReportExporter();

  final ShareTextCallback? shareTextHandler;
  final SharePdfCallback? sharePdfHandler;
  final PrintPdfCallback? printPdfHandler;
  final PdfFontLoader? fontLoader;

  Future<void> shareText({
    required String filename,
    required String content,
    String? subject,
  }) async {
    if (shareTextHandler != null) {
      await shareTextHandler!(
        filename: filename,
        content: content,
        subject: subject,
      );
      return;
    }
    final bytes = Uint8List.fromList(utf8.encode('\uFEFF$content'));
    final file = XFile.fromData(
      bytes,
      mimeType: 'text/plain',
      name: filename,
    );
    await SharePlus.instance.share(
      ShareParams(
        files: [file],
        fileNameOverrides: [filename],
        text: content,
        subject: subject,
      ),
    );
  }

  Future<void> sharePdf({
    required String filename,
    required Uint8List bytes,
    String? subject,
  }) async {
    if (sharePdfHandler != null) {
      await sharePdfHandler!(
        filename: filename,
        bytes: bytes,
        subject: subject,
      );
      return;
    }
    final file = XFile.fromData(
      bytes,
      mimeType: 'application/pdf',
      name: filename,
    );
    await SharePlus.instance.share(
      ShareParams(
        files: [file],
        fileNameOverrides: [filename],
        subject: subject,
      ),
    );
  }

  Future<void> printPdf({
    required String filename,
    required FutureOr<Uint8List> Function(PdfPageFormat format) onLayout,
  }) async {
    if (printPdfHandler != null) {
      await printPdfHandler!(
        filename: filename,
        onLayout: onLayout,
      );
      return;
    }
    await Printing.layoutPdf(
      name: filename,
      onLayout: onLayout,
    );
  }

  Future<Uint8List> generateBankCvPdf(
    BankCvData cv, {
    String templateId = 'classic',
    PdfPageFormat pageFormat = PdfPageFormat.a4,
  }) {
    return buildBankCvPdf(
      cv,
      templateId: templateId,
      pageFormat: pageFormat,
      fontLoader: fontLoader,
    );
  }
}
