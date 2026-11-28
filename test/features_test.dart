import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:more_job_fem/admin_pages.dart';
import 'package:more_job_fem/ai_interview.dart';
import 'package:more_job_fem/api.dart';
import 'package:more_job_fem/billing_pages.dart';
import 'package:more_job_fem/career_guide.dart';
import 'package:more_job_fem/cv_studio.dart';
import 'package:more_job_fem/student_pages.dart';
import 'package:more_job_fem/theme.dart';
import 'package:more_job_fem/utilities.dart';

MoreJobApi createMockApi() {
  final client = MockClient((request) async {
    final path = request.url.path;
    if (path.endsWith('/billing/plans')) {
      return http.Response(
        jsonEncode({
          'success': true,
          'data': [
            {
              'code': 'STUDENT_AI_PRO',
              'name': 'Gói Student AI Pro',
              'price': 99000,
              'description': 'Mở khóa toàn bộ tính năng AI',
            },
            {
              'code': 'AI_INTERVIEW_CREDIT',
              'name': '1 lượt phỏng vấn thử với AI',
              'price': 10000,
              'description': 'Tối đa 20 phút • có transcript & báo cáo',
            },
            {
              'code': 'GROUP_CAREER_EVENT',
              'name': 'Trải nghiệm hướng nghiệp theo nhóm',
              'price': 10000,
              'description': 'Tối thiểu 30 người',
            },
          ],
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }
    if (path.endsWith('/student-profiles/me')) {
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'desiredPosition': 'Fresher Flutter Developer',
            'desiredIndustry': 'Công nghệ thông tin',
            'city': 'Hồ Chí Minh',
            'preferredDistrict': 'Thủ Đức',
            'employmentType': 'Full-time',
            'priorityCriteria': 'Môi trường học hỏi',
            'expectedSalary': 12000000,
            'skillsText': 'Flutter, Dart, Git, REST API',
            'workExperienceSummary': 'Đồ án tốt nghiệp ứng dụng MoreJob',
          },
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }
    if (path.endsWith('/cv-templates')) {
      return http.Response(
        jsonEncode({
          'success': true,
          'data': [
            {
              'id': 1,
              'code': 'ATS_MODERN',
              'name': 'ATS Modern Clean',
              'category': 'Tech',
              'special': false,
            }
          ],
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }
    if (path.endsWith('/admin/sourced-jobs')) {
      return http.Response(
        jsonEncode({
          'success': true,
          'data': [
            {
              'id': 101,
              'title': 'Backend Java Engineer',
              'companyName': 'MoreJob Tech',
              'reviewStatus': 'PENDING',
            }
          ],
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }
    return http.Response(
      jsonEncode({'success': true, 'data': []}),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  });
  return MoreJobApi(client: client);
}

void main() {
  test('Theme uses Be Vietnam Pro and web brand palette', () {
    final theme = MoreJobTheme.lightTheme;
    expect(MoreJobTheme.fontFamily, 'Be Vietnam Pro');
    expect(MoreJobColors.brand, const Color(0xFFFF7A11));
    expect(MoreJobColors.brandStrong, const Color(0xFFFF5A00));
    expect(MoreJobColors.ink, const Color(0xFF102033));
    expect(MoreJobColors.navy, const Color(0xFF0F3560));
    expect(MoreJobColors.green, const Color(0xFF10B981));
    expect(theme.colorScheme.primary, MoreJobColors.brand);
  });

  test('Career guides contains 8 industries matching web career-guide-data', () {
    expect(careerGuides.length, 8);
    final ids = careerGuides.map((c) => c.id).toList();
    expect(ids, containsAll([
      'shoe-design',
      'fashion-design',
      'graphic-design',
      'technology',
      'marketing',
      'business',
      'finance',
      'human-resources',
    ]));

    final shoe = careerGuides.firstWhere((c) => c.id == 'shoe-design');
    expect(shoe.name, 'Thiết kế giày');
    expect(shoe.searchKeyword, 'thiết kế giày');
    expect(shoe.interviewPosition, 'Thực tập sinh thiết kế giày');

    final tech = careerGuides.firstWhere((c) => c.id == 'technology');
    expect(tech.name, 'Công nghệ thông tin');
    expect(tech.searchKeyword, 'công nghệ thông tin');
    expect(tech.interviewPosition, 'Thực tập sinh phát triển phần mềm');
  });

  test('Career utilities calculations match web logic', () {
    // Gross to Net calculation
    final breakdown = salaryBreakdown(20000000, 0, 0, null);
    expect(breakdown.gross, 20000000);
    expect(breakdown.net, lessThan(20000000));
    expect(breakdown.net, greaterThan(15000000));

    // Bank CV parser
    final parsed = parseBankCvText('Mục tiêu nghề nghiệp:\nChuyên viên tín dụng\nHọc vấn:\nĐH Kinh Tế');
    expect(parsed['objective'], contains('Chuyên viên tín dụng'));
    expect(parsed['education'], contains('ĐH Kinh Tế'));
  });

  testWidgets('CareerGuideSection renders and fires callbacks', (tester) async {
    String? searchedKeyword;
    String? interviewPos;

    await tester.pumpWidget(
      MaterialApp(
        theme: MoreJobTheme.lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            child: CareerGuideSection(
              onSearchJobs: (kw) => searchedKeyword = kw,
              onInterview: (pos) => interviewPos = pos,
            ),
          ),
        ),
      ),
    );

    expect(find.text('CẨM NANG NGHỀ NGHIỆP'), findsOneWidget);
    expect(find.text('Khám phá ngành phù hợp với bạn'), findsOneWidget);
    expect(find.text('Thiết kế giày'), findsWidgets);

    await tester.tap(find.text('Tìm việc').first);
    expect(searchedKeyword, 'thiết kế giày');

    await tester.tap(find.text('Luyện phỏng vấn').first);
    expect(interviewPos, 'Thực tập sinh thiết kế giày');
  });

  testWidgets('UtilitiesHubPage renders all 10 career utilities', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: MoreJobTheme.lightTheme,
        home: const UtilitiesHubPage(),
      ),
    );
    expect(utilityTools.length, 10);
    expect(find.text('Hiểu bản thân. Chủ động sự nghiệp.'), findsOneWidget);
    expect(find.text('Trắc nghiệm tính cách MBTI'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Thần số học vui'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Thần số học vui'), findsOneWidget);
  });

  testWidgets('NumerologyView calculates profile and displays disclaimer',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final numerologyTool =
        utilityTools.firstWhere((t) => t.id == 'numerology');

    await tester.pumpWidget(
      MaterialApp(
        theme: MoreJobTheme.lightTheme,
        home: UtilityDetailPage(tool: numerologyTool),
      ),
    );

    await tester.enterText(
      find.byKey(const Key('numerology_full_name_field')),
      'Nguyễn Minh Anh',
    );
    await tester.enterText(
      find.byKey(const Key('numerology_birth_date_field')),
      '2001-12-25',
    );
    await tester.tap(find.text('Xem con số của mình'));
    await tester.pumpAndSettle();

    expect(find.text('Người kiến tạo'), findsOneWidget);
    expect(
      find.text(
        'Nhắc nhẹ: Thần số học không phải phương pháp khoa học hay công cụ hướng nghiệp. '
        'Hãy xem đây là nội dung giải trí để gợi mở suy ngẫm; đừng dùng kết quả để '
        'quyết định nghề nghiệp, sức khỏe, tài chính hoặc đánh giá một con người.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('CvStudioPage, AiInterviewPage, BillingPricingPage & AdminPortalPage render',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final mockApi = createMockApi();

    await tester.pumpWidget(
      MaterialApp(
        theme: MoreJobTheme.lightTheme,
        home: Scaffold(body: CvStudioPage(api: mockApi)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('CV Studio & Kho mẫu chuẩn ATS'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: MoreJobTheme.lightTheme,
        home: Scaffold(
          body: AiInterviewPage(
            api: mockApi,
            initialPosition: 'Thực tập sinh thiết kế thời trang',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Phỏng vấn thử AI (AI Mock Interview)'), findsOneWidget);
    expect(find.text('PHỎNG VẤN THỬ VỚI AI TRỰC TIẾP'), findsOneWidget);
    expect(find.text('1 lượt phỏng vấn AI'), findsOneWidget);
    expect(find.text('Thực tập sinh thiết kế thời trang'), findsWidgets);

    await tester.pumpWidget(
      MaterialApp(
        theme: MoreJobTheme.lightTheme,
        home: Scaffold(body: BillingPricingPage(api: mockApi)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Nâng cấp Tài khoản & Thanh toán PayOS'), findsOneWidget);
    expect(find.text('MOREJOB CHECKOUT'), findsOneWidget);
    expect(find.text('Trải nghiệm hướng nghiệp theo nhóm'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: MoreJobTheme.lightTheme,
        home: AdminPortalPage(api: mockApi, onLogout: () {}),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('ADMIN PORTAL'), findsOneWidget);
    expect(find.text('Backend Java Engineer'), findsOneWidget);
  });

  testWidgets('StudentProfileEnhancedView renders candidate profile with progress and tools',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final mockApi = createMockApi();

    await tester.pumpWidget(
      MaterialApp(
        theme: MoreJobTheme.lightTheme,
        home: Scaffold(
          body: StudentProfileEnhancedView(
            api: mockApi,
            initialProfile: const {
              'fullName': 'Nguyễn Văn A',
              'desiredPosition': 'Fresher Flutter Developer',
              'desiredIndustry': 'Công nghệ thông tin',
              'city': 'Hồ Chí Minh',
              'preferredDistrict': 'Thủ Đức',
              'employmentType': 'Full-time',
              'skillsText': 'Flutter, Dart',
              'workExperienceSummary': 'Dự án Mobile',
            },
            onProfileUpdated: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hồ sơ cá nhân'), findsOneWidget);
    expect(find.text('Chương tiếp theo của bạn'), findsOneWidget);
    expect(find.text('Tiến độ hoàn thiện hồ sơ'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('Lưu toàn bộ Hồ sơ & Kỹ năng'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('BỘ CÔNG CỤ CỦA BẠN'), findsOneWidget);
  });

  testWidgets('StudentDashboardView renders KPIs and actions', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: MoreJobTheme.lightTheme,
        home: Scaffold(
          body: StudentDashboardView(
            profile: const {
              'fullName': 'Nguyễn Văn A',
              'major': 'Kỹ thuật Phần mềm',
              'university': 'ĐH Bách Khoa',
            },
            cvs: const [{'id': 1, 'title': 'CV Java'}],
            applications: const [{'id': 10, 'status': 'APPLIED'}],
            savedJobs: const [],
            recommendedJobs: const [
              {
                'id': 99,
                'title': 'Fresher Flutter Developer',
                'companyName': 'MoreJob Corp',
                'location': 'TP.HCM',
              }
            ],
            interviews: const [],
            onNavigateJobs: () {},
            onNavigateCvStudio: () {},
            onNavigateApplications: () {},
            onNavigateAiInterview: () {},
            onSelectJob: (_) {},
          ),
        ),
      ),
    );
    expect(find.textContaining('Nguyễn Văn A'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('Fresher Flutter Developer'), findsOneWidget);
  });
}
