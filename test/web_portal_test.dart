import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:more_job_fem/api.dart';
import 'package:more_job_fem/web_portal.dart';

class _FakeWebSessionSource implements WebSessionSource {
  _FakeWebSessionSource({
    this.accessToken,
    this.refreshToken,
    Map<String, dynamic>? user,
  }) : _sessionUser = user;

  @override
  String? accessToken;

  @override
  String? refreshToken;

  final Map<String, dynamic>? _sessionUser;
  int adoptCalls = 0;

  @override
  Map<String, dynamic>? webSessionUser() => _sessionUser;

  @override
  Future<void> adoptTokens(String accessToken, String refreshToken) async {
    adoptCalls++;
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
  }
}

void main() {
  test('web feature routes are unique and stay on app origin', () {
    final features = [...publicFeatures, ...studentFeatures, ...adminFeatures];
    final paths = features.map((feature) => feature.path).toList();
    expect(paths.toSet().length, paths.length);
    expect(paths.every((path) => path.startsWith('/')), isTrue);
    expect(Uri.parse(webBaseUrl).scheme, 'https');
  });

  test(
    'buildSessionInjectionScript sets all 3 keys and safely escapes quotes and script tags',
    () {
      const trickyAccess = 'tok"en\'with</script>\\slash';
      const trickyRefresh = 'ref"resh</script>';
      final user = <String, dynamic>{
        'id': '42',
        'email': 'student@example.com',
        'name': 'Nguyen "A" </script>',
        'role': 'USER',
        'isOnboardingCompleted': true,
      };

      final script = buildSessionInjectionScript(
        trickyAccess,
        trickyRefresh,
        user,
      );

      expect(script, contains('"morejob_access_token"'));
      expect(script, contains('"morejob_refresh_token"'));
      expect(script, contains('"morejob_user"'));
      expect(script, contains('localStorage.setItem'));
      expect(script, isNot(contains('</script>')));
      expect(script, contains(r'\"'));
      expect(script, contains(r'\u003c/script\u003e'));
      expect(script, contains('student@example.com'));
    },
  );

  test('clearSessionScript removes all 3 localStorage keys', () {
    final script = clearSessionScript();
    expect(script, contains('removeItem("morejob_access_token")'));
    expect(script, contains('removeItem("morejob_refresh_token")'));
    expect(script, contains('removeItem("morejob_user")'));
  });

  test('isTrustedWebOrigin validates scheme, host, and port strictly', () {
    final trusted = Uri.parse(webBaseUrl);
    final alternateScheme = trusted.scheme == 'https' ? 'http' : 'https';

    expect(isTrustedWebOrigin(webBaseUrl), isTrue);
    expect(isTrustedWebOrigin('$webBaseUrl/'), isTrue);
    expect(isTrustedWebOrigin('$webBaseUrl/users?view=jobs&page=2'), isTrue);

    expect(isTrustedWebOrigin('https://evil.example.com/users'), isFalse);
    expect(isTrustedWebOrigin('https://${trusted.host}.evil.com/'), isFalse);
    expect(isTrustedWebOrigin('$alternateScheme://${trusted.host}/'), isFalse);
    expect(
      isTrustedWebOrigin('${trusted.scheme}://${trusted.host}:8443/'),
      isFalse,
    );
    expect(isTrustedWebOrigin(null), isFalse);
    expect(isTrustedWebOrigin(''), isFalse);
    expect(isTrustedWebOrigin('not a valid url'), isFalse);
    expect(isTrustedWebOrigin('javascript:alert(1)'), isFalse);
    expect(isTrustedWebOrigin('://missing-scheme'), isFalse);
  });

  test('MoreJobApi.webSessionUser maps fullName to name and id to string', () {
    final api = MoreJobApi();
    expect(api.webSessionUser(), isNull);
    expect(api.refreshToken, isNull);

    api.user = <String, dynamic>{
      'id': 123,
      'email': 'candidate@morejob.vn',
      'fullName': 'Tran Van B',
      'role': 'USER',
    };

    expect(api.webSessionUser(), <String, dynamic>{
      'id': '123',
      'email': 'candidate@morejob.vn',
      'name': 'Tran Van B',
      'role': 'USER',
      'isOnboardingCompleted': true,
    });
  });

  testWidgets('feature hub exposes student and public tools', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: WebPortalHub()));
    expect(find.text('Tìm việc và so khớp CV'), findsOneWidget);
    expect(find.text('Công khai và tiện ích'), findsOneWidget);
    await tester.tap(find.text('Công khai và tiện ích'));
    await tester.pumpAndSettle();
    expect(find.text('Trắc nghiệm MBTI'), findsOneWidget);
  });

  testWidgets('feature hub builds with an injected session', (tester) async {
    final session = _FakeWebSessionSource(
      accessToken: 'access-123',
      refreshToken: 'refresh-456',
      user: const <String, dynamic>{
        'id': '7',
        'email': 'user@morejob.vn',
        'name': 'Le Thi C',
        'role': 'USER',
        'isOnboardingCompleted': true,
      },
    );

    await tester.pumpWidget(MaterialApp(home: WebPortalHub(session: session)));
    expect(find.text('Tính năng More Job'), findsOneWidget);
    expect(find.text('Tìm việc và so khớp CV'), findsOneWidget);
    expect(find.textContaining('tự động sử dụng phiên đăng nhập'), findsOneWidget);
  });

  test(
    'buildTokenSyncHookScript includes channel name, both keys, and idempotence guard',
    () {
      final script = buildTokenSyncHookScript();
      expect(script, contains(authBridgeChannelName));
      expect(script, contains('MoreJobAuthBridge'));
      expect(script, contains('"morejob_access_token"'));
      expect(script, contains('"morejob_refresh_token"'));
      expect(script, contains('__moreJobAuthBridgeInstalled'));
      expect(script, contains('setTimeout'));
    },
  );

  test(
    'parseTokenSyncMessage accepts valid messages and rejects invalid inputs',
    () {
      final valid = parseTokenSyncMessage(
        jsonEncode({
          'type': 'tokens',
          'accessToken': 'new-access',
          'refreshToken': 'new-refresh',
        }),
      );
      expect(valid, isNotNull);
      expect(valid!.accessToken, 'new-access');
      expect(valid.refreshToken, 'new-refresh');

      expect(parseTokenSyncMessage('not json'), isNull);
      expect(parseTokenSyncMessage('[]'), isNull);
      expect(
        parseTokenSyncMessage(
          jsonEncode({
            'type': 'logout',
            'accessToken': 'a',
            'refreshToken': 'b',
          }),
        ),
        isNull,
      );
      expect(
        parseTokenSyncMessage(
          jsonEncode({
            'type': 'tokens',
            'accessToken': '',
            'refreshToken': 'b',
          }),
        ),
        isNull,
      );
      expect(
        parseTokenSyncMessage(
          jsonEncode({
            'type': 'tokens',
            'accessToken': 'a',
            'refreshToken': '   ',
          }),
        ),
        isNull,
      );
      expect(
        parseTokenSyncMessage(
          jsonEncode({
            'type': 'tokens',
            'accessToken': 123,
            'refreshToken': 'b',
          }),
        ),
        isNull,
      );
    },
  );

  test(
    'handleTokenSyncMessage adopts tokens only on trusted origin when changed',
    () async {
      final session = _FakeWebSessionSource(
        accessToken: 'access-1',
        refreshToken: 'refresh-1',
      );
      final samePayload = jsonEncode({
        'type': 'tokens',
        'accessToken': 'access-1',
        'refreshToken': 'refresh-1',
      });
      final rotatedPayload = jsonEncode({
        'type': 'tokens',
        'accessToken': 'access-2',
        'refreshToken': 'refresh-2',
      });

      // Unchanged tokens: should not adopt.
      expect(
        await handleTokenSyncMessage(
          rawMessage: samePayload,
          currentUrl: '$webBaseUrl/users?view=jobs',
          session: session,
        ),
        isFalse,
      );
      expect(session.adoptCalls, 0);

      // Untrusted origin: must ignore even if tokens changed.
      expect(
        await handleTokenSyncMessage(
          rawMessage: rotatedPayload,
          currentUrl: 'https://pay.payos.vn/web/checkout',
          session: session,
        ),
        isFalse,
      );
      expect(session.adoptCalls, 0);
      expect(session.accessToken, 'access-1');

      // Trusted origin with rotated tokens: adopts once.
      expect(
        await handleTokenSyncMessage(
          rawMessage: rotatedPayload,
          currentUrl: '$webBaseUrl/users?view=jobs',
          session: session,
        ),
        isTrue,
      );
      expect(session.adoptCalls, 1);
      expect(session.accessToken, 'access-2');
      expect(session.refreshToken, 'refresh-2');

      // Repeating the same rotated tokens: no second adopt call.
      expect(
        await handleTokenSyncMessage(
          rawMessage: rotatedPayload,
          currentUrl: '$webBaseUrl/users?view=jobs',
          session: session,
        ),
        isFalse,
      );
      expect(session.adoptCalls, 1);
    },
  );
}
