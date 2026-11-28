import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:more_job_fem/api.dart';
import 'package:more_job_fem/forgot_password.dart';
import 'package:more_job_fem/main.dart';
import 'package:more_job_fem/theme.dart';

MockClient createFailingMockClient() => MockClient((request) async {
      fail('Unexpected HTTP request: ${request.method} ${request.url}');
    });

Future<void> mountAuthPage(WidgetTester tester, MoreJobApi api) async {
  tester.view.physicalSize = const Size(480, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(
    MaterialApp(
      theme: MoreJobTheme.lightTheme,
      home: AuthPage(onLogin: () {}, api: api),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('validateForgotPasswordContact', () {
    test('rejects empty and whitespace-only values', () {
      expect(
        validateForgotPasswordContact(null),
        'Vui lòng nhập email hoặc số điện thoại.',
      );
      expect(
        validateForgotPasswordContact(''),
        'Vui lòng nhập email hoặc số điện thoại.',
      );
      expect(
        validateForgotPasswordContact('   '),
        'Vui lòng nhập email hoặc số điện thoại.',
      );
    });

    test('accepts valid emails and 10-digit Vietnamese phone numbers', () {
      expect(validateForgotPasswordContact('name@company.com'), isNull);
      expect(validateForgotPasswordContact('  user.name+1@morejob.vn '), isNull);
      expect(validateForgotPasswordContact('0912345678'), isNull);
      expect(validateForgotPasswordContact('0381234567'), isNull);
    });

    test('rejects invalid emails and phone numbers', () {
      const invalidMsg =
          'Vui lòng nhập email hợp lệ hoặc số điện thoại gồm 10 chữ số bắt đầu bằng 0.';
      for (final invalid in [
        'not-an-email',
        'abc@',
        '@company.com',
        'abc@company',
        'abc def@company.com',
        '012345678', // 9 digits
        '01234567890', // 11 digits
        '1234567890', // does not start with 0
        '091234567a', // non-digit
      ]) {
        expect(validateForgotPasswordContact(invalid), invalidMsg, reason: invalid);
      }
    });
  });

  testWidgets('forgot password link opens ForgotPasswordPage and back returns to login', (
    tester,
  ) async {
    final mockClient = createFailingMockClient();
    await http.runWithClient(() async {
      await mountAuthPage(tester, MoreJobApi(client: mockClient));

      final link = find.text('Quên mật khẩu?');
      expect(link, findsOneWidget);

      await tester.ensureVisible(link);
      await tester.tap(link);
      await tester.pumpAndSettle();

      expect(find.byType(ForgotPasswordPage), findsOneWidget);
      expect(find.text('Quên mật khẩu'), findsOneWidget);
      expect(find.text('Email/Số điện thoại'), findsOneWidget);
      expect(find.text('name@company.com'), findsOneWidget);
      expect(find.text('Gửi mã'), findsOneWidget);

      // AppBar back button returns to login
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(find.byType(ForgotPasswordPage), findsNothing);
      expect(find.text('Đăng nhập vào MoreJob'), findsOneWidget);
      expect(find.text(forgotPasswordNotice), findsNothing);

      // Open again and verify in-card back button also returns to login
      await tester.ensureVisible(find.text('Quên mật khẩu?'));
      await tester.tap(find.text('Quên mật khẩu?'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Quay lại đăng nhập'));
      await tester.pumpAndSettle();

      expect(find.byType(ForgotPasswordPage), findsNothing);
      expect(find.text('Đăng nhập vào MoreJob'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }, () => mockClient);
  });

  testWidgets('shows validation messages for empty and invalid input without popping', (
    tester,
  ) async {
    final mockClient = createFailingMockClient();
    await http.runWithClient(() async {
      await mountAuthPage(tester, MoreJobApi(client: mockClient));

      await tester.ensureVisible(find.text('Quên mật khẩu?'));
      await tester.tap(find.text('Quên mật khẩu?'));
      await tester.pumpAndSettle();

      // Empty submit
      await tester.tap(find.text('Gửi mã'));
      await tester.pumpAndSettle();
      expect(find.text('Vui lòng nhập email hoặc số điện thoại.'), findsOneWidget);
      expect(find.byType(ForgotPasswordPage), findsOneWidget);

      // Invalid input submit
      await tester.enterText(find.byType(TextFormField), '12345');
      await tester.tap(find.text('Gửi mã'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Vui lòng nhập email hợp lệ hoặc số điện thoại gồm 10 chữ số bắt đầu bằng 0.',
        ),
        findsOneWidget,
      );
      expect(find.byType(ForgotPasswordPage), findsOneWidget);
      expect(find.text(forgotPasswordNotice), findsNothing);
    }, () => mockClient);
  });

  testWidgets('valid email submit pops back, shows notice SnackBar, and makes no HTTP call', (
    tester,
  ) async {
    final mockClient = createFailingMockClient();
    await http.runWithClient(() async {
      await mountAuthPage(tester, MoreJobApi(client: mockClient));

      await tester.ensureVisible(find.text('Quên mật khẩu?'));
      await tester.tap(find.text('Quên mật khẩu?'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField), 'name@company.com');
      await tester.tap(find.text('Gửi mã'));
      await tester.pumpAndSettle();

      expect(find.byType(ForgotPasswordPage), findsNothing);
      expect(find.text('Đăng nhập vào MoreJob'), findsOneWidget);
      expect(
        find.text(
          'Tính năng đặt lại mật khẩu đang được phát triển. Vui lòng liên hệ hỗ trợ.',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    }, () => mockClient);
  });

  testWidgets('valid Vietnamese phone submit pops back, shows notice SnackBar, and makes no HTTP call', (
    tester,
  ) async {
    final mockClient = createFailingMockClient();
    await http.runWithClient(() async {
      await mountAuthPage(tester, MoreJobApi(client: mockClient));

      await tester.ensureVisible(find.text('Quên mật khẩu?'));
      await tester.tap(find.text('Quên mật khẩu?'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField), '0912345678');
      await tester.tap(find.text('Gửi mã'));
      await tester.pumpAndSettle();

      expect(find.byType(ForgotPasswordPage), findsNothing);
      expect(find.text('Đăng nhập vào MoreJob'), findsOneWidget);
      expect(find.text(forgotPasswordNotice), findsOneWidget);
      expect(tester.takeException(), isNull);
    }, () => mockClient);
  });
}
