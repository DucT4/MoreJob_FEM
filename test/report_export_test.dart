import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:more_job_fem/numerology.dart';
import 'package:more_job_fem/report_export.dart';
import 'package:more_job_fem/theme.dart';
import 'package:more_job_fem/utilities.dart';
import 'package:pdf/pdf.dart';

void main() {
  group('Text report builders match web reference exactly', () {
    test('buildMbtiReport matches mbti-result.tsx for a concrete type', () {
      const result = MbtiScoreResult(
        code: 'INTJ',
        axes: [
          MbtiAxisScore(axis: 'EI', percent: 30, letter: 'I', balanced: false),
          MbtiAxisScore(axis: 'SN', percent: 20, letter: 'N', balanced: false),
          MbtiAxisScore(axis: 'TF', percent: 80, letter: 'T', balanced: false),
          MbtiAxisScore(axis: 'JP', percent: 70, letter: 'J', balanced: false),
        ],
      );

      final expected = [
        'MBTI by MoreJob · INTJ',
        'Người vạch chiến lược',
        'Bộ tự đánh giá MoreJob, không phải MBTI chính thức.',
        'EI: Hướng ngoại 30% / Hướng nội 70%',
        'SN: Thực tế 20% / Trực giác 80%',
        'TF: Lý trí 80% / Cảm xúc 20%',
        'JP: Kế hoạch 70% / Linh hoạt 30%',
        'Hứng thú với hệ thống và cách cải thiện chúng theo một định hướng dài hạn.',
        'Tư duy hệ thống',
        'Lập chiến lược',
        'Tự học độc lập',
        'Chia sẻ cách bạn đi đến kết luận và mời nhóm phản hồi sớm.',
        'Kết quả không đo năng lực và không quyết định nghề nghiệp.',
      ].join('\n\n');

      expect(buildMbtiReport(result), expected);
    });

    test('buildMbtiReport matches mbti-result.tsx when an axis is balanced (X)', () {
      const result = MbtiScoreResult(
        code: 'INTX',
        axes: [
          MbtiAxisScore(axis: 'EI', percent: 40, letter: 'I', balanced: false),
          MbtiAxisScore(axis: 'SN', percent: 35, letter: 'N', balanced: false),
          MbtiAxisScore(axis: 'TF', percent: 65, letter: 'T', balanced: false),
          MbtiAxisScore(axis: 'JP', percent: 50, letter: 'X', balanced: true),
        ],
      );

      final expected = [
        'MBTI by MoreJob · INTX',
        'Có cặp xu hướng cân bằng',
        'Bộ tự đánh giá MoreJob, không phải MBTI chính thức.',
        'EI: Hướng ngoại 40% / Hướng nội 60%',
        'SN: Thực tế 35% / Trực giác 65%',
        'TF: Lý trí 65% / Cảm xúc 35%',
        'JP: Kế hoạch 50% / Linh hoạt 50%',
        'Các nhóm để tìm hiểu thêm: INTJ, INTP',
        'Hãy quan sát thêm cách bạn phản ứng trong nhiều tình huống.',
        'Kết quả không đo năng lực và không quyết định nghề nghiệp.',
      ].join('\n\n');

      expect(buildMbtiReport(result), expected);
    });

    test('buildAssessmentReport matches assessment-result.tsx for DISC', () {
      const scores = [
        QuizScoreItem(
          group: 'D',
          label: 'D · Chủ động',
          mean: 4.5,
          percent: 88,
          tip:
              'Phát huy khả năng chủ động; dành thêm thời gian lắng nghe trước khi chốt phương án.',
        ),
        QuizScoreItem(
          group: 'I',
          label: 'I · Kết nối',
          mean: 3.0,
          percent: 50,
          tip:
              'Phát huy kết nối; dùng danh sách việc và thời hạn để theo sát ý tưởng.',
        ),
        QuizScoreItem(
          group: 'S',
          label: 'S · Ổn định',
          mean: 2.5,
          percent: 38,
          tip:
              'Phát huy sự kiên nhẫn; tập nói rõ nhu cầu và chủ động thử thay đổi nhỏ.',
        ),
        QuizScoreItem(
          group: 'C',
          label: 'C · Cẩn trọng',
          mean: 4.5,
          percent: 88,
          tip:
              'Phát huy độ chính xác; phân biệt việc cần hoàn hảo với việc cần hoàn thành.',
        ),
      ];

      final expected = [
        'MOREJOB · DISC · KẾT QUẢ TỰ ĐÁNH GIÁ',
        'D · Chủ động · C · Cẩn trọng',
        'Điểm các nhóm không cộng thành 100%. Bạn có thể đồng thời thể hiện nhiều phong cách; kết quả phụ thuộc bối cảnh và cách tự nhìn nhận.',
        'D · Chủ động: 4.50/5 (88% mức đồng tình)\nPhát huy khả năng chủ động; dành thêm thời gian lắng nghe trước khi chốt phương án.',
        'I · Kết nối: 3.00/5 (50% mức đồng tình)\nPhát huy kết nối; dùng danh sách việc và thời hạn để theo sát ý tưởng.',
        'S · Ổn định: 2.50/5 (38% mức đồng tình)\nPhát huy sự kiên nhẫn; tập nói rõ nhu cầu và chủ động thử thay đổi nhỏ.',
        'C · Cẩn trọng: 4.50/5 (88% mức đồng tình)\nPhát huy độ chính xác; phân biệt việc cần hoàn hảo với việc cần hoàn thành.',
        'Bộ câu hỏi tự biên soạn, chưa chuẩn hóa; không xác định năng lực hoặc điều kiện tuyển dụng.',
      ].join('\n\n');

      expect(buildAssessmentReport(type: 'disc', scores: scores), expected);
    });

    test('buildAssessmentReport handles balanced MI scores', () {
      final scores = scoreQuiz(
        miQuiz,
        List<int>.filled(miQuiz.questions.length, 3),
      );

      final report = buildAssessmentReport(type: 'mi', scores: scores);
      expect(
        report,
        startsWith(
          'MOREJOB · MI · KẾT QUẢ TỰ ĐÁNH GIÁ\n\n'
          'Các nhóm có điểm ngang nhau\n\n'
          'Bài này phản ánh mức đồng tình với các mô tả sở thích, không đo IQ, năng lực hoặc xác định một kiểu học cố định. Hãy kết hợp nhiều cách học và đánh giá qua trải nghiệm thực tế.',
        ),
      );
      expect(
        report,
        endsWith(
          'Bộ câu hỏi tự biên soạn, chưa chuẩn hóa; không xác định năng lực hoặc điều kiện tuyển dụng.',
        ),
      );
    });

    test('buildScamCheckReport matches scam-tool.tsx exactly', () {
      const findings = [
        ScamFinding(
          'Yêu cầu trả tiền trước khi được tuyển',
          'Không chuyển tiền; xác minh trực tiếp với doanh nghiệp qua kênh chính thức.',
        ),
        ScamFinding(
          'Yêu cầu thông tin tài khoản hoặc mã bảo mật',
          'Không cung cấp OTP, mật khẩu hoặc thông tin thẻ cho người tuyển dụng.',
        ),
      ];

      final expected = [
        'MOREJOB · RÀ SOÁT TUYỂN DỤNG',
        'Có 2 dấu hiệu cần xác minh.',
        'Yêu cầu trả tiền trước khi được tuyển\nKhông chuyển tiền; xác minh trực tiếp với doanh nghiệp qua kênh chính thức.',
        'Yêu cầu thông tin tài khoản hoặc mã bảo mật\nKhông cung cấp OTP, mật khẩu hoặc thông tin thẻ cho người tuyển dụng.',
        'Không kết luận tin là lừa đảo hoặc an toàn. Công cụ đối chiếu dấu hiệu trong văn bản và thông tin tự khai; không tra cứu pháp nhân.',
      ].join('\n\n');

      expect(buildScamCheckReport(findings), expected);
    });

    test('buildFinanceReport matches utility-fields.tsx ResultRows exactly', () {
      final expected = [
        'MOREJOB · KẾT QUẢ ƯỚC TÍNH',
        'Lương Net ước tính: 17.900.000 đ',
        'Lương Gross: 20.000.000 đ',
        'Tổng bảo hiểm bắt buộc: -2.100.000 đ',
        'Thuế TNCN phải nộp: 0 đ',
        'Kết quả từ dữ liệu đã nhập, quy định đối chiếu 10/10/2026. Không thay thế quyết toán hoặc quyết định của cơ quan bảo hiểm. Xem căn cứ và phạm vi tính trên trang MoreJob.',
      ].join('\n');

      expect(
        buildFinanceReport(
          title: 'Lương Net ước tính: 17.900.000 đ',
          rows: const [
            ('Lương Gross', '20.000.000 đ'),
            ('Tổng bảo hiểm bắt buộc', '-2.100.000 đ'),
            ('Thuế TNCN phải nộp', '0 đ'),
          ],
        ),
        expected,
      );
    });

    test('buildNumerologyReport includes profile, numbers and disclaimer', () {
      final result = calculateNumerology('Nguyễn Minh Anh', '2001-12-25');
      final report = buildNumerologyReport(
        result,
        fullName: 'Nguyễn Minh Anh',
        birthDate: '2001-12-25',
      );

      expect(report, contains('MOREJOB · THẦN SỐ HỌC VUI'));
      expect(report, contains('Họ và tên: Nguyễn Minh Anh'));
      expect(report, contains('Ngày sinh: 2001-12-25'));
      expect(report, contains('Số chủ đạo: 4 — Người kiến tạo'));
      expect(report, contains('Số ngày sinh: 7'));
      expect(report, contains('Số thái độ: 1'));
      expect(report, contains('Số biểu đạt: 9'));
      expect(report, contains('Số linh hồn: 9'));
      expect(report, endsWith(numerologyDisclaimerText));
    });
  });

  group('Bank CV PDF builder', () {
    test(
      'builds non-empty PDF bytes for each template with bundled Roboto font and Vietnamese text',
      () async {
        TestWidgetsFlutterBinding.ensureInitialized();
        const cv = BankCvData(
          name: 'Nguyễn Thị Ánh - Ngân hàng Đông Á',
          contact: 'anh.nguyen@example.com · 0912 345 678 · TP. Hồ Chí Minh',
          bank: 'Ngân hàng Đông Á (DongA Bank)',
          position: 'Chuyên viên Quan hệ Khách hàng Doanh nghiệp',
          objective:
              'Phát triển danh mục khách hàng doanh nghiệp vừa và nhỏ tại khu vực phía Nam.',
          education:
              'Cử nhân Tài chính - Ngân hàng, Đại học Kinh tế TP. Hồ Chí Minh (GPA 3.6/4.0).',
          experience:
              'Thực tập sinh Tín dụng tại Chi nhánh Quận 1: thẩm định hồ sơ, chăm sóc 40+ khách hàng.',
          skills:
              'Thẩm định tín dụng, phân tích báo cáo tài chính, Excel nâng cao.',
          certificates: 'TOEIC 820, Chứng chỉ Nghiệp vụ Ngân hàng Thương mại.',
        );

        expect(bankCvTemplates.length, 3);
        for (final tpl in bankCvTemplates) {
          final bytes = await buildBankCvPdf(cv, templateId: tpl.id);
          expect(
            bytes,
            isNotEmpty,
            reason: 'Template ${tpl.id} produced empty PDF',
          );
          expect(
            String.fromCharCodes(bytes.take(5)),
            '%PDF-',
            reason: 'Template ${tpl.id} did not emit valid PDF header',
          );
        }
      },
    );
  });

  group('Utility views wire export/share/print actions', () {
    testWidgets('MBTI result view shows share button and invokes injected handler', (
      tester,
    ) async {
      String? sharedFilename;
      String? sharedContent;
      String? sharedSubject;

      final exporter = ReportExporter(
        shareTextHandler: ({
          required filename,
          required content,
          subject,
        }) async {
          sharedFilename = filename;
          sharedContent = content;
          sharedSubject = subject;
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: MoreJobTheme.lightTheme,
          home: Scaffold(body: MbtiToolView(exporter: exporter)),
        ),
      );

      await tester.tap(find.text('Xem kết quả ngay'));
      await tester.pumpAndSettle();

      final shareBtn = find.text('Tải / Chia sẻ');
      await tester.scrollUntilVisible(
        shareBtn,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(shareBtn, findsOneWidget);

      await tester.tap(shareBtn);
      await tester.pumpAndSettle();

      expect(sharedFilename, 'morejob-mbti-XXXX.txt');
      expect(sharedSubject, 'MBTI by MoreJob · XXXX');
      expect(sharedContent, startsWith('MBTI by MoreJob · XXXX'));
      expect(
        sharedContent,
        endsWith('Kết quả không đo năng lực và không quyết định nghề nghiệp.'),
      );
    });

    testWidgets('Scam check view shows share button and invokes injected handler', (
      tester,
    ) async {
      String? sharedFilename;
      String? sharedContent;

      final exporter = ReportExporter(
        shareTextHandler: ({
          required filename,
          required content,
          subject,
        }) async {
          sharedFilename = filename;
          sharedContent = content;
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: MoreJobTheme.lightTheme,
          home: Scaffold(body: ScamCheckToolView(exporter: exporter)),
        ),
      );

      await tester.enterText(
        find.byType(TextField).first,
        'Tuyển gấp việc nhẹ lương cao, yêu cầu nộp phí hồ sơ và cung cấp mã OTP.',
      );
      await tester.pumpAndSettle();

      final shareBtn = find.text('Tải / Chia sẻ');
      await tester.scrollUntilVisible(
        shareBtn,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(shareBtn);
      await tester.pumpAndSettle();
      expect(shareBtn, findsOneWidget);

      await tester.tap(shareBtn);
      await tester.pumpAndSettle();

      expect(sharedFilename, 'morejob-ra-soat-tuyen-dung.txt');
      expect(sharedContent, startsWith('MOREJOB · RÀ SOÁT TUYỂN DỤNG'));
      expect(sharedContent, contains('Có 3 dấu hiệu cần xác minh.'));
    });

    testWidgets('Bank CV view shows 3 templates and fires PDF export/print/share', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final sharedPdfs = <(String, Uint8List, String?)>[];
      final printedPdfs = <(String, Uint8List)>[];

      final exporter = ReportExporter(
        sharePdfHandler: ({
          required filename,
          required bytes,
          subject,
        }) async {
          sharedPdfs.add((filename, bytes, subject));
        },
        printPdfHandler: ({required filename, required onLayout}) async {
          final bytes = await onLayout(PdfPageFormat.a4);
          printedPdfs.add((filename, bytes));
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: MoreJobTheme.lightTheme,
          home: Scaffold(body: BankCvToolView(exporter: exporter)),
        ),
      );

      await tester.scrollUntilVisible(
        find.text('MoreJob · Cam'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Chuyên nghiệp · Xanh dương'), findsOneWidget);
      expect(find.text('Hiện đại · Xanh lá'), findsOneWidget);
      expect(find.text('MoreJob · Cam'), findsOneWidget);

      await tester.tap(find.text('MoreJob · Cam'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Xuất PDF'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Xuất PDF'), findsOneWidget);
      expect(find.text('In'), findsOneWidget);
      expect(find.text('Chia sẻ'), findsOneWidget);

      await tester.tap(find.text('Xuất PDF'));
      await tester.pumpAndSettle();
      expect(sharedPdfs.length, 1);
      expect(sharedPdfs.first.$1, 'morejob-cv-ngan-hang.pdf');
      expect(sharedPdfs.first.$2, isNotEmpty);

      await tester.tap(find.text('In'));
      await tester.pumpAndSettle();
      expect(printedPdfs.length, 1);
      expect(printedPdfs.first.$1, 'morejob-cv-ngan-hang.pdf');
      expect(printedPdfs.first.$2, isNotEmpty);

      await tester.tap(find.text('Chia sẻ'));
      await tester.pumpAndSettle();
      expect(sharedPdfs.length, 2);
    });
  });
}
