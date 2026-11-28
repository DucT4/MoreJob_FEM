import 'dart:async';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'api.dart';
import 'conversation_realtime.dart';
import 'theme.dart';

class ConversationsView extends StatefulWidget {
  const ConversationsView({super.key, required this.api, this.realtimeClient});
  final MoreJobApi api;
  final ConversationRealtimeClient? realtimeClient;
  @override
  State<ConversationsView> createState() => _ConversationsViewState();
}

class _ConversationsViewState extends State<ConversationsView>
    with WidgetsBindingObserver {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  late final ConversationRealtimeClient _realtime;
  late final bool _ownsRealtime;
  StreamSubscription<ConversationConnectionStatus>? _statusSub;
  StreamSubscription<ConversationRealtimeEvent>? _eventsSub;
  ConversationConnectionStatus _realtimeStatus =
      ConversationConnectionStatus.idle;
  Duration _pollInterval = conversationPollInterval(
    ConversationConnectionStatus.idle,
  );
  Timer? _timer;
  List<Map<String, dynamic>> _conversations = [], _messages = [];
  Map<String, dynamic>? _active;
  bool _loading = true, _sending = false, _polling = false, _foreground = true;
  String? _error, _pendingId, _pendingText;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ownsRealtime = widget.realtimeClient == null;
    _realtime =
        widget.realtimeClient ??
        ConversationRealtimeClient(
          originUrl: widget.api.originUrl,
          refreshToken: () async {
            final refreshed = await widget.api.refreshSession();
            return refreshed ? widget.api.accessToken : null;
          },
        );
    _realtimeStatus = _realtime.status;
    _statusSub = _realtime.statusStream.listen(_onRealtimeStatus);
    _eventsSub = _realtime.events.listen(_onRealtimeEvent);
    _load();
    _connectRealtime();
    _startPollingTimer();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _statusSub?.cancel();
    _eventsSub?.cancel();
    _realtime.disconnect();
    if (_ownsRealtime) {
      unawaited(_realtime.dispose());
    }
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (_foreground == resumed) return;
    _foreground = resumed;
    if (_foreground) {
      _connectRealtime();
      _poll();
    } else {
      _realtime.disconnect();
    }
  }

  void _connectRealtime() {
    final token = widget.api.accessToken;
    if (!_foreground || token == null || token.trim().isEmpty) return;
    _realtime.connect(token);
  }

  void _startPollingTimer() {
    _timer?.cancel();
    _pollInterval = conversationPollInterval(_realtimeStatus);
    _timer = Timer.periodic(_pollInterval, (_) => _poll());
  }

  void _onRealtimeStatus(ConversationConnectionStatus status) {
    if (!mounted) return;
    final wasConnected =
        _realtimeStatus == ConversationConnectionStatus.connected;
    setState(() => _realtimeStatus = status);
    final nextInterval = conversationPollInterval(status);
    if (nextInterval != _pollInterval) {
      _startPollingTimer();
    }
    if (!wasConnected && status == ConversationConnectionStatus.connected) {
      _poll();
    }
  }

  void _onRealtimeEvent(ConversationRealtimeEvent event) {
    if (!mounted) return;
    switch (event.eventType) {
      case ConversationRealtimeEventType.messageCreated:
        _handleMessageCreated(event);
      case ConversationRealtimeEventType.messagesRead:
        _handleMessagesRead(event);
      case ConversationRealtimeEventType.conversationCreated:
        _handleConversationCreated(event);
    }
  }

  void _handleMessageCreated(ConversationRealtimeEvent event) {
    final incoming = Map<String, dynamic>.from(event.payload);
    final convId = '${incoming['conversationId'] ?? event.conversationId}';
    final activeId = _active?['id']?.toString();
    final isOpen = activeId != null && activeId == convId;
    final currentUserId = widget.api.user?['id']?.toString();
    final isFromMe =
        currentUserId != null &&
        incoming['senderUserId']?.toString() == currentUserId;

    var foundConversation = false;
    final updatedConversations = _conversations.map((conversation) {
      if ('${conversation['id']}' != convId) return conversation;
      foundConversation = true;
      final currentUnread = (conversation['unreadCount'] as num?)?.toInt() ?? 0;
      return <String, dynamic>{
        ...conversation,
        'lastMessage': incoming['content'] ?? conversation['lastMessage'],
        'lastMessageAt':
            incoming['createdAt'] ??
            event.occurredAt,
        'unreadCount': (!isOpen && !isFromMe)
            ? currentUnread + 1
            : currentUnread,
      };
    }).toList();

    if (foundConversation) {
      _sortConversations(updatedConversations);
    }

    if (isOpen) {
      final nearBottom =
          !_scroll.hasClients || _scroll.position.extentAfter < 100;
      final merged = mergeConversationMessage(_messages, incoming);
      setState(() {
        _messages = merged;
        if (foundConversation) _conversations = updatedConversations;
      });
      if (nearBottom) _scrollToBottom();
      if (!isFromMe) {
        unawaited(
          widget.api
              .patch('/conversations/$convId/read')
              .then((_) {}, onError: (_) {}),
        );
      }
    } else if (foundConversation) {
      setState(() => _conversations = updatedConversations);
    } else {
      unawaited(_load());
    }
  }

  void _handleMessagesRead(ConversationRealtimeEvent event) {
    final convId = '${event.conversationId}';
    final readerUserId = '${event.payload['readerUserId'] ?? event.actorUserId}';
    final readAt = event.payload['readAt']?.toString();
    final currentUserId = widget.api.user?['id']?.toString();
    final isOpen = _active?['id']?.toString() == convId;

    final updatedConversations = _conversations.map((conversation) {
      if ('${conversation['id']}' != convId) return conversation;
      if (currentUserId != null && readerUserId != currentUserId) {
        return conversation;
      }
      return <String, dynamic>{...conversation, 'unreadCount': 0};
    }).toList();

    final updatedMessages = isOpen
        ? _messages.map((message) {
            if ('${message['senderUserId']}' == readerUserId) return message;
            return <String, dynamic>{
              ...message,
              'read': true,
              if (message['readAt'] == null && readAt != null) 'readAt': readAt,
            };
          }).toList()
        : _messages;

    setState(() {
      _conversations = updatedConversations;
      if (isOpen) _messages = updatedMessages;
    });
  }

  void _handleConversationCreated(ConversationRealtimeEvent event) {
    final incoming = Map<String, dynamic>.from(event.payload);
    final incomingId = '${incoming['id'] ?? event.conversationId}';
    final existingIndex = _conversations.indexWhere(
      (conversation) => '${conversation['id']}' == incomingId,
    );
    final updated = <Map<String, dynamic>>[
      if (existingIndex < 0) incoming,
      for (var i = 0; i < _conversations.length; i++)
        i == existingIndex
            ? <String, dynamic>{..._conversations[i], ...incoming}
            : _conversations[i],
    ];
    _sortConversations(updated);
    final shouldSelectFirst = _active == null && updated.isNotEmpty;
    setState(() => _conversations = updated);
    if (shouldSelectFirst) {
      unawaited(_select(updated.first).catchError((Object e) => _fail(e)));
    }
  }

  void _sortConversations(List<Map<String, dynamic>> conversations) {
    int timestamp(Map<String, dynamic> c) {
      final raw = c['lastMessageAt'] ?? c['updatedAt'] ?? c['createdAt'];
      if (raw == null) return 0;
      return DateTime.tryParse(raw.toString())?.millisecondsSinceEpoch ?? 0;
    }

    conversations.sort((a, b) => timestamp(b).compareTo(timestamp(a)));
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });
  }

  void _fail(Object error) {
    if (mounted) setState(() => _error = '$error');
  }

  Future<void> _load() async {
    try {
      final rows = await widget.api.getAllPages('/conversations/me');
      if (!mounted) return;
      setState(() {
        _conversations = rows;
        _error = null;
      });
      if (_active == null && rows.isNotEmpty) await _select(rows.first);
    } catch (e) {
      _fail(e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _select(Map<String, dynamic> item) async {
    setState(() {
      _active = item;
      _messages = [];
      _error = null;
    });
    await _loadMessages();
  }

  Future<void> _loadMessages() async {
    final id = _active?['id'];
    if (id == null) return;
    // Backend message pages are ascending; read all pages to include recent replies.
    final messages = await widget.api.getAllPages(
      '/conversations/$id/messages',
    );
    if (!mounted || _active?['id'] != id) return;
    messages.sort((a, b) => '${a['createdAt']}'.compareTo('${b['createdAt']}'));
    final nearBottom =
        !_scroll.hasClients || _scroll.position.extentAfter < 100;
    setState(() => _messages = messages);
    if (nearBottom) _scrollToBottom();
    await widget.api.patch('/conversations/$id/read');
  }

  Future<void> _poll() async {
    if (_polling || !_foreground || !mounted || _sending) return;
    _polling = true;
    try {
      await _load();
      if (_active != null) await _loadMessages();
    } catch (e) {
      _fail(e);
    } finally {
      _polling = false;
    }
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _active == null || _sending) return;
    if (_pendingText != text) {
      _pendingText = text;
      _pendingId = 'mobile_${DateTime.now().microsecondsSinceEpoch}';
    }
    final clientMessageId = _pendingId!;
    final id = _active!['id'];
    final optimistic = <String, dynamic>{
      'id': 'optimistic_$clientMessageId',
      'conversationId': id,
      'senderUserId': widget.api.user?['id'],
      'senderName':
          widget.api.user?['fullName'] ?? widget.api.user?['name'] ?? '',
      'content': text,
      'clientMessageId': clientMessageId,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
      'deliveryStatus': 'sending',
    };
    setState(() {
      _sending = true;
      _error = null;
      final exists = _messages.any(
        (m) => m['clientMessageId']?.toString() == clientMessageId,
      );
      if (!exists) {
        _messages = <Map<String, dynamic>>[..._messages, optimistic];
      }
    });
    _scrollToBottom();
    try {
      final created = await widget.api.post(
        '/conversations/$id/messages',
        body: {'clientMessageId': clientMessageId, 'content': text},
      );
      if (!mounted) return;
      if (_input.text.trim() == text) _input.clear();
      _pendingId = null;
      _pendingText = null;
      if (_active?['id'] == id) {
        if (created is Map) {
          setState(() {
            _messages = mergeConversationMessage(
              _messages,
              Map<String, dynamic>.from(created),
            );
          });
          _scrollToBottom();
        } else {
          await _loadMessages();
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages = _messages
              .where(
                (m) => m['id'] != 'optimistic_$clientMessageId',
              )
              .toList();
        });
      }
      _fail(e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _attach() async {
    final id = _active?['id'];
    if (id == null || _sending) return;
    final file = await FilePicker.pickFile();
    if (file == null || !mounted) return;
    setState(() => _sending = true);
    try {
      await widget.api.sendConversationAttachment(
        conversationId: (id as num).toInt(),
        clientMessageId: 'file_${DateTime.now().microsecondsSinceEpoch}',
        file: file,
      );
      if (mounted && _active?['id'] == id) await _loadMessages();
    } catch (e) {
      _fail(e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _download(Map<String, dynamic> message) async {
    try {
      final bytes = await widget.api.downloadBytes(
        '/conversations/${message['conversationId'] ?? _active?['id']}/messages/${message['id']}/attachment',
      );
      if (!mounted) return;
      final name = '${message['attachment']?['fileName'] ?? 'attachment'}'
          .split(RegExp(r'[/\\]'))
          .last;
      await FilePicker.saveFile(
        dialogTitle: 'Lưu tệp đính kèm',
        fileName: name,
        bytes: bytes,
      );
    } catch (e) {
      _fail(e);
    }
  }

  String? _statusHintText() {
    final token = widget.api.accessToken;
    if (token == null || token.trim().isEmpty) return null;
    return switch (_realtimeStatus) {
      ConversationConnectionStatus.connected => null,
      ConversationConnectionStatus.connecting => 'Đang kết nối…',
      ConversationConnectionStatus.offline => 'Ngoại tuyến · Đang kết nối lại…',
      ConversationConnectionStatus.reconnecting ||
      ConversationConnectionStatus.error ||
      ConversationConnectionStatus.idle => 'Đang kết nối lại…',
    };
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final statusHint = _statusHintText();
    return Column(
      children: [
        if (statusHint != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: const BoxDecoration(
              color: MoreJobColors.amberSoft,
              border: Border(bottom: BorderSide(color: MoreJobColors.border)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.sync,
                  size: 14,
                  color: MoreJobColors.amber,
                ),
                const SizedBox(width: 6),
                Text(
                  statusHint,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: MoreJobColors.amber,
                  ),
                ),
              ],
            ),
          ),
        if (_error != null)
          MaterialBanner(
            content: Text('$_error'),
            actions: [
              TextButton(onPressed: _poll, child: const Text('Thử lại')),
            ],
          ),
        if (_conversations.isEmpty)
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Chưa có hội thoại với nhà tuyển dụng.'),
                  TextButton(onPressed: _load, child: const Text('Làm mới')),
                ],
              ),
            ),
          )
        else ...[
          SizedBox(
            height: 64,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.all(8),
              children: [
                for (final c in _conversations)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      selected: _active?['id'] == c['id'],
                      label: Text(
                        '${c['companyName'] ?? c['employerName'] ?? c['title'] ?? 'Hội thoại #${c['id']}'}${(c['unreadCount'] as num? ?? 0) > 0 ? ' (${c['unreadCount']})' : ''}',
                      ),
                      onSelected: _sending
                          ? null
                          : (_) => _select(c).catchError((Object e) => _fail(e)),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.all(12),
              children: [
                for (final m in _messages)
                  Align(
                    alignment: m['senderUserId'] == widget.api.user?['id']
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${m['senderName'] ?? ''}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if ('${m['content'] ?? ''}'.isNotEmpty)
                              SelectableText('${m['content']}'),
                            if (m['attachment'] is Map)
                              TextButton.icon(
                                onPressed: () => _download(m),
                                icon: const Icon(Icons.download),
                                label: Text('${m['attachment']['fileName']}'),
                              ),
                            Text(
                              '${m['createdAt'] ?? ''}${m['read'] == true ? ' · Đã đọc' : ''}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Gửi tệp đính kèm',
                    onPressed: _sending ? null : _attach,
                    icon: const Icon(Icons.attach_file),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _input,
                      minLines: 1,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        hintText: 'Nhập tin nhắn…',
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Gửi tin nhắn',
                    onPressed: _sending ? null : _send,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
