import 'dart:async';

import 'package:flutter/material.dart';

import 'api.dart';
import 'billing_pages.dart';
import 'theme.dart';

/// Parses `morejob://payment/result?orderId=<numericId>` into a positive order ID.
///
/// Accepts only scheme `morejob`, host `payment`, path `/result`, and a
/// positive all-digit `orderId` query parameter. Rejects everything else.
int? parsePaymentResultLink(Uri uri) {
  if (uri.scheme.toLowerCase() != 'morejob') return null;
  if (uri.host.toLowerCase() != 'payment') return null;
  if (uri.hasPort || uri.userInfo.isNotEmpty) return null;
  if (uri.path != '/result') return null;
  final rawOrderId = uri.queryParameters['orderId'];
  if (rawOrderId == null || !RegExp(r'^[0-9]+$').hasMatch(rawOrderId)) {
    return null;
  }
  final parsed = int.tryParse(rawOrderId);
  if (parsed == null || parsed <= 0) return null;
  return parsed;
}

enum _PaymentStatusKind {
  pending,
  paid,
  failed,
  cancelled,
  expired,
  timedOut,
  error,
}

class PaymentResultPage extends StatefulWidget {
  const PaymentResultPage({
    super.key,
    required this.api,
    required this.orderId,
    this.pollInterval = const Duration(seconds: 3),
    this.maxPollDuration = const Duration(seconds: 60),
    this.onBackToPricing,
  });

  final MoreJobApi api;
  final int orderId;
  final Duration pollInterval;
  final Duration maxPollDuration;
  final VoidCallback? onBackToPricing;

  @override
  State<PaymentResultPage> createState() => _PaymentResultPageState();
}

class _PaymentResultPageState extends State<PaymentResultPage> {
  Timer? _pollTimer;
  _PaymentStatusKind _kind = _PaymentStatusKind.pending;
  Map<String, dynamic>? _order;
  String? _errorMessage;
  int _pollsCompleted = 0;

  int get _maxPolls {
    final intervalMs = widget.pollInterval.inMilliseconds;
    if (intervalMs <= 0) return 1;
    final count = widget.maxPollDuration.inMilliseconds ~/ intervalMs;
    return count < 1 ? 1 : count;
  }

  @override
  void initState() {
    super.initState();
    _startPolling();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  void _startPolling() {
    _pollTimer?.cancel();
    setState(() {
      _kind = _PaymentStatusKind.pending;
      _errorMessage = null;
      _pollsCompleted = 0;
    });
    _pollOnce();
  }

  Future<void> _pollOnce() async {
    if (!mounted) return;
    try {
      final res = await widget.api.get('/billing/orders/${widget.orderId}');
      if (!mounted) return;
      final order = res is Map ? Map<String, dynamic>.from(res) : null;
      final status = (order?['status'] ?? 'PENDING').toString().toUpperCase();
      final mapped = _classifyStatus(status);

      if (mapped != _PaymentStatusKind.pending) {
        _pollTimer?.cancel();
        setState(() {
          _order = order;
          _kind = mapped;
          _errorMessage = null;
        });
        return;
      }

      if (_pollsCompleted >= _maxPolls) {
        _pollTimer?.cancel();
        setState(() {
          _order = order;
          _kind = _PaymentStatusKind.timedOut;
        });
        return;
      }

      _pollsCompleted++;
      setState(() {
        _order = order;
        _kind = _PaymentStatusKind.pending;
      });
      _pollTimer?.cancel();
      _pollTimer = Timer(widget.pollInterval, _pollOnce);
    } catch (e) {
      if (!mounted) return;
      _pollTimer?.cancel();
      setState(() {
        _kind = _PaymentStatusKind.error;
        _errorMessage = e.toString();
      });
    }
  }

  static _PaymentStatusKind _classifyStatus(String status) {
    switch (status) {
      case 'PAID':
      case 'COMPLETED':
      case 'SUCCESS':
        return _PaymentStatusKind.paid;
      case 'FAILED':
      case 'ERROR':
        return _PaymentStatusKind.failed;
      case 'CANCELLED':
      case 'CANCELED':
        return _PaymentStatusKind.cancelled;
      case 'EXPIRED':
        return _PaymentStatusKind.expired;
      default:
        return _PaymentStatusKind.pending;
    }
  }

  String _formatVnd(dynamic v) {
    final numVal =
        v is num ? v.round() : int.tryParse(v?.toString() ?? '') ?? 0;
    final str = numVal.toString();
    final buf = StringBuffer();
    for (var i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buf.write('.');
      buf.write(str[i]);
    }
    return '${buf.toString()} đ';
  }

  void _handleBackToPricing() {
    if (widget.onBackToPricing != null) {
      widget.onBackToPricing!();
      return;
    }
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
    } else {
      nav.pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => Scaffold(
            appBar: AppBar(title: const Text('Nâng cấp AI Pro & PayOS')),
            body: BillingPricingPage(api: widget.api),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final spec = _statusSpec(_kind);
    return Scaffold(
      appBar: AppBar(title: const Text('Kết quả thanh toán')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: spec.bgColor,
                            shape: BoxShape.circle,
                          ),
                          child: _kind == _PaymentStatusKind.pending
                              ? const Padding(
                                  padding: EdgeInsets.all(18),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 3,
                                    color: MoreJobColors.brand,
                                  ),
                                )
                              : Icon(spec.icon, size: 40, color: spec.color),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        spec.title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: MoreJobColors.ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        spec.description,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: MoreJobColors.muted,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: MoreJobColors.panel,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: MoreJobColors.border),
                        ),
                        child: Column(
                          children: [
                            _InfoRow(
                              label: 'Mã đơn hàng',
                              value: '#${widget.orderId}',
                            ),
                            if (_order?['planCode'] != null) ...[
                              const SizedBox(height: 8),
                              _InfoRow(
                                label: 'Gói dịch vụ',
                                value: _order!['planCode'].toString(),
                              ),
                            ],
                            if (_order?['amount'] != null ||
                                _order?['price'] != null) ...[
                              const SizedBox(height: 8),
                              _InfoRow(
                                label: 'Số tiền',
                                value: _formatVnd(
                                  _order!['amount'] ?? _order!['price'],
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Trạng thái',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: MoreJobColors.muted,
                                  ),
                                ),
                                StatusPill(
                                  label: spec.pillLabel,
                                  color: spec.color,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (_kind == _PaymentStatusKind.timedOut ||
                          _kind == _PaymentStatusKind.error) ...[
                        OutlinedButton.icon(
                          onPressed: _startPolling,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Kiểm tra lại'),
                        ),
                        const SizedBox(height: 10),
                      ],
                      FilledButton.icon(
                        onPressed: _handleBackToPricing,
                        icon: const Icon(Icons.arrow_back_rounded),
                        label: const Text('Quay lại bảng giá'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  _StatusVisual _statusSpec(_PaymentStatusKind kind) {
    switch (kind) {
      case _PaymentStatusKind.pending:
        return _StatusVisual(
          icon: Icons.hourglass_top_rounded,
          color: MoreJobColors.brand,
          bgColor: MoreJobColors.brandSoft,
          pillLabel: 'Đang xử lý',
          title: 'Đang xác nhận thanh toán',
          description:
              'Hệ thống đang kiểm tra trạng thái đơn hàng #${widget.orderId} từ PayOS. Vui lòng đợi trong giây lát...',
        );
      case _PaymentStatusKind.paid:
        return _StatusVisual(
          icon: Icons.check_circle_rounded,
          color: MoreJobColors.green,
          bgColor: MoreJobColors.greenSoft,
          pillLabel: 'Thành công',
          title: 'Thanh toán thành công',
          description:
              'Đơn hàng #${widget.orderId} đã được xác nhận. Quyền lợi của bạn đã được kích hoạt.',
        );
      case _PaymentStatusKind.failed:
        return _StatusVisual(
          icon: Icons.error_rounded,
          color: MoreJobColors.danger,
          bgColor: MoreJobColors.dangerSoft,
          pillLabel: 'Thất bại',
          title: 'Thanh toán thất bại',
          description:
              'Giao dịch không thể hoàn tất. Bạn có thể quay lại bảng giá để thử thanh toán lại.',
        );
      case _PaymentStatusKind.cancelled:
        return _StatusVisual(
          icon: Icons.cancel_rounded,
          color: MoreJobColors.amber,
          bgColor: MoreJobColors.amberSoft,
          pillLabel: 'Đã hủy',
          title: 'Thanh toán đã bị hủy',
          description:
              'Giao dịch thanh toán trên PayOS đã bị hủy. Không có khoản phí nào bị trừ.',
        );
      case _PaymentStatusKind.expired:
        return _StatusVisual(
          icon: Icons.schedule_rounded,
          color: MoreJobColors.amber,
          bgColor: MoreJobColors.amberSoft,
          pillLabel: 'Hết hạn',
          title: 'Phiên thanh toán đã hết hạn',
          description:
              'Liên kết thanh toán đã quá thời gian hiệu lực. Vui lòng tạo giao dịch mới từ bảng giá.',
        );
      case _PaymentStatusKind.timedOut:
        return _StatusVisual(
          icon: Icons.hourglass_bottom_rounded,
          color: MoreJobColors.amber,
          bgColor: MoreJobColors.amberSoft,
          pillLabel: 'Chờ xác nhận',
          title: 'Đơn hàng vẫn đang chờ xác nhận',
          description:
              'PayOS chưa cập nhật kết quả sau thời gian chờ. Bạn có thể bấm kiểm tra lại hoặc quay lại bảng giá.',
        );
      case _PaymentStatusKind.error:
        return _StatusVisual(
          icon: Icons.wifi_off_rounded,
          color: MoreJobColors.danger,
          bgColor: MoreJobColors.dangerSoft,
          pillLabel: 'Lỗi kết nối',
          title: 'Không thể kiểm tra đơn hàng',
          description: _errorMessage ??
              'Đã xảy ra lỗi khi tải trạng thái đơn hàng. Vui lòng thử lại.',
        );
    }
  }
}

class _StatusVisual {
  const _StatusVisual({
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.pillLabel,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final Color color;
  final Color bgColor;
  final String pillLabel;
  final String title;
  final String description;
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: MoreJobColors.muted),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: MoreJobColors.ink,
            ),
          ),
        ),
      ],
    );
  }
}
