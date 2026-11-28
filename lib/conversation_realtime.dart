import 'dart:async';
import 'dart:convert';

import 'package:stomp_dart_client/stomp_dart_client.dart';

const String kConversationsQueueDestination = '/user/queue/conversations';

const List<Duration> kRealtimeReconnectBackoff = <Duration>[
  Duration(seconds: 1),
  Duration(seconds: 2),
  Duration(seconds: 5),
  Duration(seconds: 10),
  Duration(seconds: 30),
];

enum ConversationRealtimeEventType {
  conversationCreated,
  messageCreated,
  messagesRead,
}

enum ConversationConnectionStatus {
  idle,
  connecting,
  connected,
  reconnecting,
  offline,
  error,
}

class ConversationRealtimeEvent {
  const ConversationRealtimeEvent({
    required this.eventId,
    required this.eventType,
    required this.eventVersion,
    required this.conversationId,
    required this.actorUserId,
    required this.occurredAt,
    required this.payload,
  });

  final String eventId;
  final ConversationRealtimeEventType eventType;
  final int eventVersion;
  final int conversationId;
  final int actorUserId;
  final String occurredAt;
  final Map<String, dynamic> payload;
}

String conversationWebSocketUrl(String originUrl) {
  final trimmed = originUrl.trim().replaceAll(RegExp(r'/+$'), '');
  final uri = Uri.parse(trimmed);
  final scheme = switch (uri.scheme.toLowerCase()) {
    'https' || 'wss' => 'wss',
    _ => 'ws',
  };
  return '$scheme://${uri.authority}/ws';
}

Duration conversationPollInterval(ConversationConnectionStatus status) {
  return status == ConversationConnectionStatus.connected
      ? const Duration(seconds: 30)
      : const Duration(seconds: 5);
}

Duration realtimeReconnectDelay(
  int attempt, {
  List<Duration> schedule = kRealtimeReconnectBackoff,
}) {
  if (schedule.isEmpty) return const Duration(seconds: 30);
  if (attempt <= 0) return schedule.first;
  if (attempt >= schedule.length) return schedule.last;
  return schedule[attempt];
}

int? _parseInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

ConversationRealtimeEvent? parseConversationEvent(String body) {
  dynamic decoded;
  try {
    decoded = jsonDecode(body);
  } catch (_) {
    return null;
  }
  if (decoded is! Map) return null;

  final eventType = switch (decoded['eventType']) {
    'CONVERSATION_CREATED' => ConversationRealtimeEventType.conversationCreated,
    'MESSAGE_CREATED' => ConversationRealtimeEventType.messageCreated,
    'MESSAGES_READ' => ConversationRealtimeEventType.messagesRead,
    _ => null,
  };
  if (eventType == null) return null;

  final eventId = decoded['eventId'];
  if (eventId is! String || eventId.isEmpty) return null;

  final conversationId = _parseInt(decoded['conversationId']);
  if (conversationId == null) return null;

  final payloadRaw = decoded['payload'];
  if (payloadRaw is! Map) return null;

  return ConversationRealtimeEvent(
    eventId: eventId,
    eventType: eventType,
    eventVersion: _parseInt(decoded['eventVersion']) ?? 1,
    conversationId: conversationId,
    actorUserId: _parseInt(decoded['actorUserId']) ?? 0,
    occurredAt: (decoded['occurredAt'] ?? '').toString(),
    payload: Map<String, dynamic>.from(payloadRaw),
  );
}

int _messageTimestamp(Map<String, dynamic> message) {
  final raw = message['createdAt'];
  if (raw == null) return 0;
  final parsed = DateTime.tryParse(raw.toString());
  return parsed?.millisecondsSinceEpoch ?? 0;
}

int _compareMessagesByCreatedAt(
  Map<String, dynamic> left,
  Map<String, dynamic> right,
) {
  final leftTime = _messageTimestamp(left);
  final rightTime = _messageTimestamp(right);
  if (leftTime != rightTime) return leftTime.compareTo(rightTime);
  return '${left['id'] ?? ''}'.compareTo('${right['id'] ?? ''}');
}

bool _isSameMessage(
  Map<String, dynamic> current,
  Map<String, dynamic> incoming,
) {
  if (current['id'] != null &&
      incoming['id'] != null &&
      '${current['id']}' == '${incoming['id']}') {
    return true;
  }
  final currentClientId = current['clientMessageId']?.toString() ?? '';
  final incomingClientId = incoming['clientMessageId']?.toString() ?? '';
  return currentClientId.isNotEmpty &&
      incomingClientId.isNotEmpty &&
      currentClientId == incomingClientId;
}

/// Ports more-job-fe/src/features/conversation/utils/message-dedupe.ts.
List<Map<String, dynamic>> mergeConversationMessage(
  List<Map<String, dynamic>> messages,
  Map<String, dynamic> incoming,
) {
  final nextMessage = <String, dynamic>{
    ...incoming,
    'deliveryStatus': 'sent',
  };
  final existingIndex = messages.indexWhere(
    (message) => _isSameMessage(message, incoming),
  );

  final List<Map<String, dynamic>> merged;
  if (existingIndex >= 0) {
    merged = <Map<String, dynamic>>[
      for (var index = 0; index < messages.length; index++)
        index == existingIndex
            ? <String, dynamic>{...messages[index], ...nextMessage}
            : messages[index],
    ];
  } else {
    merged = <Map<String, dynamic>>[...messages, nextMessage];
  }

  merged.sort(_compareMessagesByCreatedAt);
  return merged;
}

abstract class ConversationRealtimeTransport {
  void activate();
  void deactivate();
}

class ConversationRealtimeTransportConfig {
  const ConversationRealtimeTransportConfig({
    required this.url,
    required this.headers,
    required this.destination,
    required this.onConnect,
    required this.onMessage,
    required this.onDisconnect,
    required this.onStompError,
    required this.onWebSocketError,
  });

  final String url;
  final Map<String, String> headers;
  final String destination;
  final void Function() onConnect;
  final void Function(String body) onMessage;
  final void Function() onDisconnect;
  final void Function(String? message) onStompError;
  final void Function(Object error) onWebSocketError;
}

typedef ConversationRealtimeTransportFactory =
    ConversationRealtimeTransport Function(
      ConversationRealtimeTransportConfig config,
    );

typedef RealtimeTokenRefresher = Future<String?> Function();

class _StompConversationRealtimeTransport
    implements ConversationRealtimeTransport {
  _StompConversationRealtimeTransport(ConversationRealtimeTransportConfig config) {
    _client = StompClient(
      config: StompConfig(
        url: config.url,
        useSockJS: false,
        reconnectDelay: Duration.zero,
        heartbeatIncoming: const Duration(seconds: 10),
        heartbeatOutgoing: const Duration(seconds: 10),
        stompConnectHeaders: config.headers,
        onConnect: (_) {
          _client.subscribe(
            destination: config.destination,
            callback: (frame) {
              final body = frame.body;
              if (body != null) config.onMessage(body);
            },
          );
          config.onConnect();
        },
        onStompError: (frame) {
          config.onStompError(frame.headers['message'] ?? frame.body);
        },
        onWebSocketError: (dynamic error) {
          config.onWebSocketError(error ?? 'WebSocket error');
        },
        onWebSocketDone: config.onDisconnect,
      ),
    );
  }

  late final StompClient _client;

  @override
  void activate() => _client.activate();

  @override
  void deactivate() => _client.deactivate();
}

ConversationRealtimeTransport _defaultTransportFactory(
  ConversationRealtimeTransportConfig config,
) => _StompConversationRealtimeTransport(config);

bool isRealtimeAuthError(String? message) {
  if (message == null || message.isEmpty) return false;
  final lower = message.toLowerCase();
  return lower.contains('token') ||
      lower.contains('expired') ||
      lower.contains('unauthorized') ||
      lower.contains('unauthenticated') ||
      lower.contains('authentication') ||
      lower.contains('access denied') ||
      lower.contains('401') ||
      lower.contains('403');
}

class ConversationRealtimeClient {
  ConversationRealtimeClient({
    required String originUrl,
    this.refreshToken,
    ConversationRealtimeTransportFactory? transportFactory,
    this.backoffSchedule = kRealtimeReconnectBackoff,
  }) : _url = conversationWebSocketUrl(originUrl),
       _transportFactory = transportFactory ?? _defaultTransportFactory;

  final String _url;
  final RealtimeTokenRefresher? refreshToken;
  final ConversationRealtimeTransportFactory _transportFactory;
  final List<Duration> backoffSchedule;

  final _statusController =
      StreamController<ConversationConnectionStatus>.broadcast();
  final _eventsController =
      StreamController<ConversationRealtimeEvent>.broadcast();

  ConversationConnectionStatus _status = ConversationConnectionStatus.idle;
  ConversationRealtimeTransport? _transport;
  Timer? _reconnectTimer;
  String? _token;
  bool _shouldReconnect = false;
  bool _pendingAuthRefresh = false;
  bool _disposed = false;
  int _reconnectAttempt = 0;
  int _generation = 0;

  String get url => _url;
  ConversationConnectionStatus get status => _status;
  Stream<ConversationConnectionStatus> get statusStream =>
      _statusController.stream;
  Stream<ConversationRealtimeEvent> get events => _eventsController.stream;

  void connect(String token) {
    if (_disposed) return;
    final trimmed = token.trim();
    if (trimmed.isEmpty) {
      disconnect();
      return;
    }
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _teardownTransport();

    _token = trimmed;
    _shouldReconnect = true;
    _pendingAuthRefresh = false;
    _reconnectAttempt = 0;
    _setStatus(ConversationConnectionStatus.connecting);
    _openTransport();
  }

  void disconnect() {
    _shouldReconnect = false;
    _pendingAuthRefresh = false;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _teardownTransport();
    if (!_disposed) {
      _setStatus(ConversationConnectionStatus.idle);
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    disconnect();
    _disposed = true;
    await _statusController.close();
    await _eventsController.close();
  }

  void _teardownTransport() {
    _generation++;
    final current = _transport;
    _transport = null;
    current?.deactivate();
  }

  void _openTransport() {
    final token = _token;
    if (_disposed || !_shouldReconnect || token == null || token.isEmpty) {
      return;
    }
    final generation = ++_generation;
    final transport = _transportFactory(
      ConversationRealtimeTransportConfig(
        url: _url,
        headers: <String, String>{'Authorization': 'Bearer $token'},
        destination: kConversationsQueueDestination,
        onConnect: () {
          if (generation != _generation || !_shouldReconnect || _disposed) {
            return;
          }
          _reconnectAttempt = 0;
          _pendingAuthRefresh = false;
          _setStatus(ConversationConnectionStatus.connected);
        },
        onMessage: (body) {
          if (generation != _generation || !_shouldReconnect || _disposed) {
            return;
          }
          final event = parseConversationEvent(body);
          if (event != null && !_eventsController.isClosed) {
            _eventsController.add(event);
          }
        },
        onDisconnect: () {
          if (generation != _generation || !_shouldReconnect || _disposed) {
            return;
          }
          _teardownTransport();
          _setStatus(ConversationConnectionStatus.reconnecting);
          _scheduleReconnect();
        },
        onStompError: (message) {
          if (generation != _generation || !_shouldReconnect || _disposed) {
            return;
          }
          if (_status != ConversationConnectionStatus.connected ||
              isRealtimeAuthError(message)) {
            _pendingAuthRefresh = true;
          }
          _teardownTransport();
          _setStatus(ConversationConnectionStatus.error);
          _scheduleReconnect();
        },
        onWebSocketError: (error) {
          if (generation != _generation || !_shouldReconnect || _disposed) {
            return;
          }
          if (isRealtimeAuthError('$error')) {
            _pendingAuthRefresh = true;
          }
          _teardownTransport();
          _setStatus(ConversationConnectionStatus.error);
          _scheduleReconnect();
        },
      ),
    );
    _transport = transport;
    transport.activate();
  }

  void _scheduleReconnect() {
    if (!_shouldReconnect || _disposed) return;
    if (_reconnectTimer?.isActive == true) return;
    final delay = realtimeReconnectDelay(
      _reconnectAttempt++,
      schedule: backoffSchedule,
    );
    _reconnectTimer = Timer(delay, () {
      _reconnectTimer = null;
      unawaited(_reconnect());
    });
  }

  Future<void> _reconnect() async {
    if (!_shouldReconnect || _disposed) return;
    if (_pendingAuthRefresh) {
      _pendingAuthRefresh = false;
      final refresher = refreshToken;
      if (refresher != null) {
        try {
          final nextToken = await refresher();
          if (!_shouldReconnect || _disposed) return;
          if (nextToken == null || nextToken.trim().isEmpty) {
            _shouldReconnect = false;
            _setStatus(ConversationConnectionStatus.error);
            return;
          }
          _token = nextToken.trim();
        } catch (_) {
          if (!_shouldReconnect || _disposed) return;
          _shouldReconnect = false;
          _setStatus(ConversationConnectionStatus.error);
          return;
        }
      }
    }
    _setStatus(ConversationConnectionStatus.reconnecting);
    _openTransport();
  }

  void _setStatus(ConversationConnectionStatus next) {
    if (_disposed || _status == next) return;
    _status = next;
    if (!_statusController.isClosed) {
      _statusController.add(next);
    }
  }
}
