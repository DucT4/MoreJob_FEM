import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:more_job_fem/api.dart';
import 'package:more_job_fem/billing_pages.dart';
import 'package:more_job_fem/theme.dart';

http.Response _jsonOk(Object data) => http.Response(
      jsonEncode({'success': true, 'data': data}),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

void main() {
  group('parsePaymentResultLink', () {
    test('accepts valid morejob://payment/result links with numeric orderId', () {
      expect(
        parsePaymentResultLink(
          Uri.parse('morejob://payment/result?orderId=123'),
        ),
        123,
      );
      expect(
        parsePaymentResultLink(
          Uri.parse('morejob://payment/result?orderId=987654&code=00&status=PAID'),
        ),
        987654,
      );
      expect(
        parsePaymentResultLink(
          Uri.parse('MOREJOB://PAYMENT/result?orderId=42'),
        ),
        42,
      );
    });

    test('rejects invalid schemes, hosts, paths, authority parts, and orderIds', () {
      final invalidUris = <String>[
        'https://payment/result?orderId=123',
        'http://payment/result?orderId=123',
        'morejob://billing/result?orderId=123',
        'morejob:///result?orderId=123',
        'morejob://payment/other?orderId=123',
        'morejob://payment/result/extra?orderId=123',
        'morejob://payment/result/?orderId=123',
        'morejob://payment?orderId=123',
        'morejob://payment/result',
        'morejob://payment/result?orderId=',
        'morejob://payment/result?orderId=abc',
        'morejob://payment/result?orderId=12abc',
        'morejob://payment/result?orderId=-5',
        'morejob://payment/result?orderId=0',
        'morejob://payment/result?orderId=+10',
        'morejob://payment/result?orderId=12.5',
        'morejob://payment:8080/result?orderId=123',
        'morejob://user@payment/result?orderId=123',
      ];

      for (final raw in invalidUris) {
        expect(
          parsePaymentResultLink(Uri.parse(raw)),
          isNull,
          reason: 'Expected null for $raw',
        );
      }
    });
  });

  group('PaymentResultPage', () {
    testWidgets('shows success after PENDING -> PAID polling sequence', (
      tester,
    ) async {
      var orderCalls = 0;
      final api = MoreJobApi(
        client: MockClient((request) async {
          if (request.url.path.endsWith('/billing/orders/555')) {
            orderCalls++;
            if (orderCalls == 1) {
              return _jsonOk({
                'orderId': 555,
                'planCode': 'STUDENT_AI_PRO',
                'amount': 99000,
                'status': 'PENDING',
              });
            }
            return _jsonOk({
              'orderId': 555,
              'planCode': 'STUDENT_AI_PRO',
              'amount': 99000,
              'status': 'PAID',
            });
          }
          return _jsonOk({});
        }),
      );

      var backTapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: MoreJobTheme.lightTheme,
          home: PaymentResultPage(
            api: api,
            orderId: 555,
            pollInterval: const Duration(seconds: 3),
            maxPollDuration: const Duration(seconds: 60),
            onBackToPricing: () => backTapped = true,
          ),
        ),
      );

      // Initial poll returns PENDING.
      await tester.pump();
      expect(orderCalls, 1);
      expect(find.text('Đang xác nhận thanh toán'), findsOneWidget);

      // Advance by poll interval -> second poll returns PAID.
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      expect(orderCalls, 2);
      expect(find.text('Thanh toán thành công'), findsOneWidget);
      expect(find.text('#555'), findsOneWidget);
      expect(find.text('99.000 đ'), findsOneWidget);

      // No further polling after terminal PAID status.
      await tester.pump(const Duration(seconds: 10));
      expect(orderCalls, 2);

      await tester.tap(find.text('Quay lại bảng giá'));
      await tester.pump();
      expect(backTapped, isTrue);
    });

    for (final entry in <String, String>{
      'FAILED': 'Thanh toán thất bại',
      'CANCELLED': 'Thanh toán đã bị hủy',
      'EXPIRED': 'Phiên thanh toán đã hết hạn',
    }.entries) {
      testWidgets('renders Vietnamese UI for ${entry.key} status', (
        tester,
      ) async {
        final api = MoreJobApi(
          client: MockClient((request) async {
            return _jsonOk({
              'orderId': 777,
              'planCode': 'AI_INTERVIEW_CREDIT',
              'amount': 10000,
              'status': entry.key,
            });
          }),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: MoreJobTheme.lightTheme,
            home: PaymentResultPage(api: api, orderId: 777),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(entry.value), findsOneWidget);
        expect(find.text('Quay lại bảng giá'), findsOneWidget);
      });
    }
  });

  group('BillingPricingPage resume check', () {
    testWidgets('checks pending order status once when app resumes', (
      tester,
    ) async {
      var orderStatusCalls = 0;
      final api = MoreJobApi(
        client: MockClient((request) async {
          final path = request.url.path;
          if (path.endsWith('/billing/plans')) {
            return _jsonOk([
              {
                'code': 'STUDENT_AI_PRO',
                'name': 'Gói Student AI Pro',
                'price': 99000,
                'description': 'Mở khóa AI',
              },
            ]);
          }
          if (path.endsWith('/billing/orders/888')) {
            orderStatusCalls++;
            return _jsonOk({
              'orderId': 888,
              'planCode': 'STUDENT_AI_PRO',
              'amount': 99000,
              'status': 'PAID',
            });
          }
          return _jsonOk([]);
        }),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: MoreJobTheme.lightTheme,
          home: Scaffold(
            body: BillingPricingPage(
              api: api,
              initialPendingOrderId: '888',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(orderStatusCalls, 0);

      // Simulate user returning to the app after leaving for PayOS.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(orderStatusCalls, 1);

      // Subsequent resume should not re-query the order endpoint.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(orderStatusCalls, 1);
    });
  });
}
