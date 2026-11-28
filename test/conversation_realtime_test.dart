import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:more_job_fem/api.dart';
import 'package:more_job_fem/candidate_messages.dart';
import 'package:more_job_fem/conversation_realtime.dart';

class _FakeTransport implements ConversationRealtimeTransport {
  _FakeTransport(this.config);

  final ConversationRealtimeTransportConfig config;
  bool activated = false;
  bool deactivated = false;

  @override
  void activate() {
    activated = true;
  }

  @override
  void deactivate() {
    deactivated = true;
  }

  void simulateConnect() => config.onConnect();
  void simulateMessage(String body) => config.onMessage(body);
  void simulateDisconnect() => config.onDisconnect();
  void simulateStompError(String? message) => config.onStompError(message);
  void simulateWebSocketError(Object error) => config.onWebSocketError(error);
}

http.Response _ok(dynamic data) => http.Response(
  jsonEncode({'success': true, 'data': data}),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Map<String, dynamic> _page(List<dynamic> rows) => {
  'content': rows,
  'last': true,
  'totalPages': 1,
  'totalElements': rows.length,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  group('conversationWebSocketUrl', () {
    test('maps http to ws and https to wss on /ws', () {
      expect(
        conversationWebSocketUrl('http://10.0.2.2:8080'),
        'ws://10.0.2.2:8080/ws',
      );
      expect(
        conversationWebSocketUrl('https://api.morejob.vn/'),
        'wss://api.morejob.vn/ws',
      );
    });
  });

  group('parseConversationEvent', () {
    test('accepts valid MESSAGE_CREATED, CONVERSATION_CREATED, MESSAGES_READ', () {
      final msgEvent = parseConversationEvent(
        jsonEncode({
          'eventId': 'evt-1',
          'eventType': 'MESSAGE_CREATED',
          'eventVersion': 1,
          'conversationId': 42,
          'actorUserId': 7,
          'occurredAt': '2026-11-28T10:00:00Z',
          'payload': {
            'id': 100,
            'conversationId': 42,
            'senderUserId': 7,
            'content': 'Xin chào',
            'clientMessageId': 'c-1',
            'createdAt': '2026-11-28T10:00:00Z',
          },
        }),
      );
      expect(msgEvent, isNotNull);
      expect(msgEvent!.eventId, 'evt-1');
      expect(msgEvent.eventType, ConversationRealtimeEventType.messageCreated);
      expect(msgEvent.conversationId, 42);
      expect(msgEvent.actorUserId, 7);
      expect(msgEvent.payload['content'], 'Xin chào');

      final convEvent = parseConversationEvent(
        jsonEncode({
          'eventId': 'evt-2',
          'eventType': 'CONVERSATION_CREATED',
          'eventVersion': 1,
          'conversationId': 43,
          'actorUserId': 8,
          'occurredAt': '2026-11-28T10:01:00Z',
          'payload': {'id': 43, 'companyName': 'Acme Corp'},
        }),
      );
      expect(convEvent?.eventType, ConversationRealtimeEventType.conversationCreated);
      expect(convEvent?.payload['companyName'], 'Acme Corp');

      final readEvent = parseConversationEvent(
        jsonEncode({
          'eventId': 'evt-3',
          'eventType': 'MESSAGES_READ',
          'eventVersion': 1,
          'conversationId': 42,
          'actorUserId': 9,
          'occurredAt': '2026-11-28T10:02:00Z',
          'payload': {
            'readerUserId': 9,
            'readAt': '2026-11-28T10:02:00Z',
            'updatedCount': 2,
          },
        }),
      );
      expect(readEvent?.eventType, ConversationRealtimeEventType.messagesRead);
      expect(readEvent?.payload['readerUserId'], 9);
    });

    test('rejects bad JSON, unknown eventType, and malformed payloads', () {
      expect(parseConversationEvent('not-json'), isNull);
      expect(parseConversationEvent('[]'), isNull);
      expect(
        parseConversationEvent(
          jsonEncode({
            'eventId': 'evt-x',
            'eventType': 'TYPING_STARTED',
            'conversationId': 1,
            'payload': {},
          }),
        ),
        isNull,
      );
      expect(
        parseConversationEvent(
          jsonEncode({
            'eventId': 'evt-y',
            'eventType': 'MESSAGE_CREATED',
            'conversationId': 1,
            'payload': 'not-a-map',
          }),
        ),
        isNull,
      );
      expect(
        parseConversationEvent(
          jsonEncode({
            'eventId': '',
            'eventType': 'MESSAGE_CREATED',
            'conversationId': 1,
            'payload': {},
          }),
        ),
        isNull,
      );
    });
  });

  group('mergeConversationMessage', () {
    test('dedupes by id as string, merges fields in place, sets deliveryStatus sent', () {
      final initial = <Map<String, dynamic>>[
        {
          'id': 10,
          'content': 'Old',
          'localMeta': 'keep',
          'createdAt': '2026-11-28T10:00:00Z',
        },
      ];
      final result = mergeConversationMessage(initial, {
        'id': '10',
        'content': 'Updated',
        'createdAt': '2026-11-28T10:00:00Z',
      });

      expect(result, hasLength(1));
      expect(result.first['content'], 'Updated');
      expect(result.first['localMeta'], 'keep');
      expect(result.first['deliveryStatus'], 'sent');
      // Does not mutate input list.
      expect(initial.first['content'], 'Old');
    });

    test('dedupes optimistic message by non-empty clientMessageId', () {
      final initial = <Map<String, dynamic>>[
        {
          'id': 'optimistic_1',
          'clientMessageId': 'mobile_123',
          'content': 'Chào anh/chị',
          'deliveryStatus': 'sending',
          'createdAt': '2026-11-28T10:00:01Z',
        },
      ];
      final result = mergeConversationMessage(initial, {
        'id': 501,
        'clientMessageId': 'mobile_123',
        'content': 'Chào anh/chị',
        'createdAt': '2026-11-28T10:00:00Z',
      });

      expect(result, hasLength(1));
      expect(result.first['id'], 501);
      expect(result.first['deliveryStatus'], 'sent');
    });

    test('does not dedupe when clientMessageId is empty', () {
      final initial = <Map<String, dynamic>>[
        {
          'id': 1,
          'clientMessageId': '',
          'content': 'A',
          'createdAt': '2026-11-28T10:00:00Z',
        },
      ];
      final result = mergeConversationMessage(initial, {
        'id': 2,
        'clientMessageId': '',
        'content': 'B',
        'createdAt': '2026-11-28T10:01:00Z',
      });
      expect(result, hasLength(2));
    });

    test('sorts by createdAt ascending then id as string', () {
      final initial = <Map<String, dynamic>>[
        {'id': 'b', 'content': 'Second same ts', 'createdAt': '2026-11-28T10:00:00Z'},
        {'id': '1', 'content': 'Later', 'createdAt': '2026-11-28T10:05:00Z'},
      ];
      final result = mergeConversationMessage(initial, {
        'id': 'a',
        'content': 'First same ts',
        'createdAt': '2026-11-28T10:00:00Z',
      });

      expect(result.map((m) => m['id']).toList(), ['a', 'b', '1']);
    });
  });

  group('poll interval & reconnect backoff', () {
    test('conversationPollInterval is 30s when connected and 5s otherwise', () {
      expect(
        conversationPollInterval(ConversationConnectionStatus.connected),
        const Duration(seconds: 30),
      );
      for (final status in [
        ConversationConnectionStatus.idle,
        ConversationConnectionStatus.connecting,
        ConversationConnectionStatus.reconnecting,
        ConversationConnectionStatus.offline,
        ConversationConnectionStatus.error,
      ]) {
        expect(conversationPollInterval(status), const Duration(seconds: 5));
      }
    });

    test('realtimeReconnectDelay follows 1s, 2s, 5s, 10s, 30s max', () {
      expect(realtimeReconnectDelay(0), const Duration(seconds: 1));
      expect(realtimeReconnectDelay(1), const Duration(seconds: 2));
      expect(realtimeReconnectDelay(2), const Duration(seconds: 5));
      expect(realtimeReconnectDelay(3), const Duration(seconds: 10));
      expect(realtimeReconnectDelay(4), const Duration(seconds: 30));
      expect(realtimeReconnectDelay(9), const Duration(seconds: 30));
    });
  });

  group('ConversationRealtimeClient', () {
    test(
      'connects with Bearer header, emits events, reconnects with backoff, refreshes on auth error, and stops on disconnect',
      () async {
        final transports = <_FakeTransport>[];
        var refreshCalls = 0;
        final statuses = <ConversationConnectionStatus>[];
        final received = <ConversationRealtimeEvent>[];

        final client = ConversationRealtimeClient(
          originUrl: 'http://10.0.2.2:8080',
          backoffSchedule: const <Duration>[
            Duration(milliseconds: 20),
            Duration(milliseconds: 40),
            Duration(milliseconds: 60),
          ],
          refreshToken: () async {
            refreshCalls++;
            return 'fresh-token-$refreshCalls';
          },
          transportFactory: (config) {
            final t = _FakeTransport(config);
            transports.add(t);
            return t;
          },
        );
        final statusSub = client.statusStream.listen(statuses.add);
        final eventSub = client.events.listen(received.add);

        // 1. Connect with Bearer header and queue destination.
        client.connect('initial-token');
        expect(transports, hasLength(1));
        expect(transports.last.activated, isTrue);
        expect(transports.last.config.url, 'ws://10.0.2.2:8080/ws');
        expect(
          transports.last.config.destination,
          '/user/queue/conversations',
        );
        expect(
          transports.last.config.headers['Authorization'],
          'Bearer initial-token',
        );
        expect(client.status, ConversationConnectionStatus.connecting);

        // 2. Connect succeeds & emits parsed events (ignoring invalid frames).
        transports.last.simulateConnect();
        expect(client.status, ConversationConnectionStatus.connected);

        transports.last.simulateMessage('bad-json');
        transports.last.simulateMessage(
          jsonEncode({
            'eventId': 'e-1',
            'eventType': 'MESSAGE_CREATED',
            'eventVersion': 1,
            'conversationId': 5,
            'actorUserId': 2,
            'occurredAt': '2026-11-28T10:00:00Z',
            'payload': {
              'id': 99,
              'conversationId': 5,
              'senderUserId': 2,
              'content': 'Hello',
              'createdAt': '2026-11-28T10:00:00Z',
            },
          }),
        );
        await Future<void>.delayed(Duration.zero);
        expect(received, hasLength(1));
        expect(received.first.payload['content'], 'Hello');

        // 3. Drop -> reconnects after 1st backoff (20ms).
        transports.last.simulateDisconnect();
        expect(client.status, ConversationConnectionStatus.reconnecting);
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(transports, hasLength(2));
        expect(
          transports.last.config.headers['Authorization'],
          'Bearer initial-token',
        );

        // Second drop -> reconnects after 2nd backoff (40ms).
        transports.last.simulateDisconnect();
        await Future<void>.delayed(const Duration(milliseconds: 10));
        expect(transports, hasLength(2));
        await Future<void>.delayed(const Duration(milliseconds: 60));
        expect(transports, hasLength(3));

        // 4. Auth error -> calls refresher before reconnecting and uses new token.
        transports.last.simulateStompError('Invalid or expired access token');
        expect(client.status, ConversationConnectionStatus.error);
        expect(refreshCalls, 0);
        await Future<void>.delayed(const Duration(milliseconds: 90));
        expect(refreshCalls, 1);
        expect(transports, hasLength(4));
        expect(
          transports.last.config.headers['Authorization'],
          'Bearer fresh-token-1',
        );

        // 5. Disconnect stops further reconnects.
        transports.last.simulateDisconnect();
        client.disconnect();
        expect(client.status, ConversationConnectionStatus.idle);
        expect(transports.last.deactivated, isTrue);
        await Future<void>.delayed(const Duration(milliseconds: 100));
        expect(transports, hasLength(4));

        await statusSub.cancel();
        await eventSub.cancel();
        await client.dispose();
      },
    );
  });

  group('MoreJobApi.refreshSession', () {
    test('calls /auth/refresh and updates accessToken', () async {
      final api = MoreJobApi(
        client: MockClient((request) async {
          if (request.url.path.endsWith('/auth/refresh')) {
            return _ok({
              'accessToken': 'new-access',
              'refreshToken': 'new-refresh',
              'user': {'id': 1, 'email': 'u@example.com', 'role': 'USER'},
            });
          }
          return _ok({});
        }),
      );
      await api.adoptTokens('old-access', 'old-refresh');
      final ok = await api.refreshSession();
      expect(ok, isTrue);
      expect(api.accessToken, 'new-access');
      expect(api.refreshToken, 'new-refresh');
    });
  });

  group('ConversationsView realtime integration', () {
    testWidgets(
      'connects on open, handles realtime events with dedupe, shows status hint, and disconnects on background',
      (tester) async {
        final transports = <_FakeTransport>[];
        final conversations = <Map<String, dynamic>>[
          {
            'id': 10,
            'companyName': 'Công ty A',
            'unreadCount': 0,
            'lastMessageAt': '2026-11-28T10:00:00Z',
          },
          {
            'id': 20,
            'companyName': 'Công ty B',
            'unreadCount': 0,
            'lastMessageAt': '2026-11-28T09:00:00Z',
          },
        ];
        final messagesByConv = <int, List<Map<String, dynamic>>>{
          10: [
            {
              'id': 1,
              'conversationId': 10,
              'senderUserId': 1,
              'senderName': 'Ứng viên',
              'content': 'Tin nhắn cũ',
              'createdAt': '2026-11-28T10:00:00Z',
              'read': false,
            },
          ],
          20: [],
        };

        final api = MoreJobApi(
          client: MockClient((request) async {
            if (request.url.path.endsWith('/conversations/me')) {
              return _ok(_page(conversations));
            }
            if (request.url.path.endsWith('/conversations/10/messages') &&
                request.method == 'GET') {
              return _ok(_page(messagesByConv[10]!));
            }
            if (request.url.path.endsWith('/conversations/10/messages') &&
                request.method == 'POST') {
              final body = jsonDecode(request.body) as Map<String, dynamic>;
              return _ok({
                'id': 2,
                'conversationId': 10,
                'senderUserId': 1,
                'senderName': 'Ứng viên',
                'content': body['content'],
                'clientMessageId': body['clientMessageId'],
                'createdAt': '2026-11-28T10:05:00Z',
                'read': false,
              });
            }
            if (request.url.path.endsWith('/read')) {
              return _ok({});
            }
            return _ok(_page([]));
          }),
        );
        await api.adoptTokens('tok-1', 'ref-1');
        api.user = {'id': 1, 'fullName': 'Ứng viên', 'role': 'USER'};

        final realtime = ConversationRealtimeClient(
          originUrl: api.originUrl,
          transportFactory: (config) {
            final t = _FakeTransport(config);
            transports.add(t);
            return t;
          },
        );
        addTearDown(() => realtime.dispose());

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ConversationsView(api: api, realtimeClient: realtime),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Connected attempt started on open; status hint visible while connecting.
        expect(transports, hasLength(1));
        expect(find.text('Đang kết nối…'), findsOneWidget);

        // Once connected, status hint disappears.
        transports.last.simulateConnect();
        await tester.pumpAndSettle();
        expect(find.text('Đang kết nối…'), findsNothing);
        expect(find.text('Đang kết nối lại…'), findsNothing);

        // Send a message and also receive the same message over STOMP with same clientMessageId -> no duplicate.
        await tester.enterText(find.byType(TextField), 'Chào nhà tuyển dụng');
        await tester.tap(find.byTooltip('Gửi tin nhắn'));
        await tester.pumpAndSettle();
        expect(find.text('Chào nhà tuyển dụng'), findsOneWidget);

        transports.last.simulateMessage(
          jsonEncode({
            'eventId': 'e-dup',
            'eventType': 'MESSAGE_CREATED',
            'eventVersion': 1,
            'conversationId': 10,
            'actorUserId': 1,
            'occurredAt': '2026-11-28T10:05:00Z',
            'payload': {
              'id': 2,
              'conversationId': 10,
              'senderUserId': 1,
              'senderName': 'Ứng viên',
              'content': 'Chào nhà tuyển dụng',
              'createdAt': '2026-11-28T10:05:00Z',
            },
          }),
        );
        await tester.pumpAndSettle();
        expect(find.text('Chào nhà tuyển dụng'), findsOneWidget);

        // MESSAGE_CREATED for another conversation increments its unread badge.
        transports.last.simulateMessage(
          jsonEncode({
            'eventId': 'e-other',
            'eventType': 'MESSAGE_CREATED',
            'eventVersion': 1,
            'conversationId': 20,
            'actorUserId': 99,
            'occurredAt': '2026-11-28T10:06:00Z',
            'payload': {
              'id': 50,
              'conversationId': 20,
              'senderUserId': 99,
              'senderName': 'HR B',
              'content': 'Mời phỏng vấn',
              'createdAt': '2026-11-28T10:06:00Z',
            },
          }),
        );
        await tester.pumpAndSettle();
        expect(find.text('Công ty B (1)'), findsOneWidget);

        // MESSAGES_READ marks candidate's message as read.
        transports.last.simulateMessage(
          jsonEncode({
            'eventId': 'e-read',
            'eventType': 'MESSAGES_READ',
            'eventVersion': 1,
            'conversationId': 10,
            'actorUserId': 88,
            'occurredAt': '2026-11-28T10:07:00Z',
            'payload': {
              'readerUserId': 88,
              'readAt': '2026-11-28T10:07:00Z',
              'updatedCount': 2,
            },
          }),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Đã đọc'), findsWidgets);

        // CONVERSATION_CREATED adds the new conversation to the list.
        transports.last.simulateMessage(
          jsonEncode({
            'eventId': 'e-conv',
            'eventType': 'CONVERSATION_CREATED',
            'eventVersion': 1,
            'conversationId': 30,
            'actorUserId': 77,
            'occurredAt': '2026-11-28T10:08:00Z',
            'payload': {
              'id': 30,
              'companyName': 'Công ty C',
              'unreadCount': 0,
              'createdAt': '2026-11-28T10:08:00Z',
            },
          }),
        );
        await tester.pumpAndSettle();
        expect(find.text('Công ty C'), findsOneWidget);

        // Background disconnects, resume reconnects (following Flutter's valid lifecycle transitions).
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        expect(transports.last.deactivated, isTrue);

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pump();
        expect(transports, hasLength(2));
        expect(transports.last.activated, isTrue);
      },
    );
  });
}
