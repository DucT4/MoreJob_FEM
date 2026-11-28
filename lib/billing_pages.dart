import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api.dart';
import 'theme.dart';
import 'candidate_jobs.dart';

export 'payment_result.dart';

class BillingPricingPage extends StatefulWidget {
  final MoreJobApi api;
  final int? activeMatchBatchId;
  final String? initialPendingOrderId;
  final Future<bool> Function(Uri uri)? launchCheckoutUrl;

  const BillingPricingPage({
    super.key,
    required this.api,
    this.activeMatchBatchId,
    this.initialPendingOrderId,
    this.launchCheckoutUrl,
  });

  @override
  State<BillingPricingPage> createState() => _BillingPricingPageState();
}

class _BillingPricingPageState extends State<BillingPricingPage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late TabController _tabController;
  bool _loading = true;
  bool _busy = false;

  List<dynamic> _plans = [];
  Map<String, dynamic>? _subscription;
  List<dynamic> _jobs = [];
  int? _selectedJobIdForAi;
  Map<String, dynamic>? _jobMatchAnalysis;

  // Group Career Event state
  int _groupParticipants = 30;
  static const int minGroupSize = 30;
  static const int maxGroupSize = 5000;

  // Checkout / Order tracking
  final _orderIdCtrl = TextEditingController();
  Map<String, dynamic>? _currentOrder;
  Timer? _pollTimer;
  String? _pendingOrderId;
  bool _needsResumeCheck = false;

  String? _loadError;
  Map<String,dynamic>? _batch;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tabController = TabController(length: 3, vsync: this);
    final initialOrder = widget.initialPendingOrderId?.trim();
    if (initialOrder != null && initialOrder.isNotEmpty) {
      _pendingOrderId = initialOrder;
      _orderIdCtrl.text = initialOrder;
      _needsResumeCheck = true;
    }
    _loadBillingData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    _tabController.dispose();
    _orderIdCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _pendingOrderId != null &&
        _needsResumeCheck) {
      final orderId = _pendingOrderId!;
      _needsResumeCheck = false;
      _checkOrderStatus(orderId, silent: true);
    }
  }

  Future<void> _loadBillingData() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        widget.api.get('/billing/plans'),
        widget.api.get('/subscriptions/me').catchError((_) => null),
        widget.api.get('/jobs', query: {'page':'0','size':'50'}).catchError((_) => []),
        if(widget.activeMatchBatchId!=null) widget.api.get('/students/me/matches/${widget.activeMatchBatchId}'),
      ]);
      _plans=MoreJobApi.pageItems(results[0]);
      _loadError=null;
      if(results.length>3) _batch=Map<String,dynamic>.from(results[3] as Map);
      _subscription = results[1] is Map<String, dynamic>
          ? results[1] as Map<String, dynamic>
          : null;
      _jobs = MoreJobApi.pageItems(results[2]);
      if (_jobs.isNotEmpty) {
        _selectedJobIdForAi = _jobs.first['id'] as int?;
      }
    } catch(e) {
      _loadError='$e';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showMsg(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? MoreJobColors.danger : MoreJobColors.navy,
      ),
    );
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

  Future<void> _startCheckout(Map<String, dynamic> plan, {int? participantCount}) async {
    final code = (plan['code'] ?? plan['planCode'] ?? 'STUDENT_AI_PRO')
        .toString();
    if(code=='JOB_MATCH_3' || code=='JOB_MATCH_5_V2') {
      if(widget.activeMatchBatchId==null) { _showMsg('Hãy tìm việc theo CV và mở thanh toán từ bộ kết quả.',error:true); return; }
      final allowed = (code == 'JOB_MATCH_3') ? (_batch?['canBuyThree']) : (_batch?['canBuyFive']);
      if(allowed!=true) { _showMsg('Bộ kết quả chưa đủ điều kiện mua gói này.',error:true); return; }
    }
    setState(() => _busy = true);
    try {
      final body = <String, dynamic>{
        'planCode': code,
        
      };
      if (participantCount != null && code == 'GROUP_CAREER_EVENT') {
        body['participantCount'] = participantCount;
      }
      if (widget.activeMatchBatchId != null &&
          (code == 'JOB_MATCH_3' || code == 'JOB_MATCH_5_V2')) {
        body['recommendationBatchId'] = widget.activeMatchBatchId;

      }

      final session =
          await widget.api.post('/billing/checkout-sessions', body: body);
      if (session is Map<String, dynamic>) {
        final orderId =
            session['orderId'] ?? session['orderCode'] ?? session['id'];
        if (orderId != null) {
          final idStr = orderId.toString();
          _orderIdCtrl.text = idStr;
          _currentOrder = session;
          _pendingOrderId = idStr;
          _startOrderPolling(idStr);
        }
        final checkoutUrl =
            session['checkoutUrl'] ?? session['paymentUrl'] ?? session['url'];
        if (checkoutUrl != null) {
          final uri = candidateWebUri(checkoutUrl);
          if (uri != null) {
            if (_pendingOrderId != null) {
              _needsResumeCheck = true;
            }
            final launcher = widget.launchCheckoutUrl ??
                (u) => launchUrl(u, mode: LaunchMode.externalApplication);
            await launcher(uri);
          }
        }
        _tabController.animateTo(2);
        _showMsg('Đã khởi tạo phiên thanh toán PayOS!');
      }
    } catch (e) {
      _showMsg('Không thể khởi tạo PayOS Checkout: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _startOrderPolling(String orderId) {
    _pollTimer?.cancel();
    var ticks = 0;
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (timer) async {
      ticks++;
      if (ticks > 20 || !mounted) {
        timer.cancel();
        return;
      }
      await _checkOrderStatus(orderId, silent: true);
    });
  }

  Future<void> _checkOrderStatus(String orderId, {bool silent = false}) async {
    if (orderId.trim().isEmpty) return;
    if (!silent) setState(() => _busy = true);
    try {
      final res = await widget.api.get('/billing/orders/${orderId.trim()}');
      if (res is Map<String, dynamic> && mounted) {
        setState(() => _currentOrder = res);
        final status = (res['status'] ?? '').toString().toUpperCase();
        if (status == 'PAID' || status == 'COMPLETED' || status == 'SUCCESS') {
          _pollTimer?.cancel();
          _pendingOrderId = null;
          _needsResumeCheck = false;
          _showMsg('Thanh toán thành công! Quyền lợi đã được kích hoạt.');
          await _loadBillingData();
        } else if(['CANCELLED','CANCELED','EXPIRED','FAILED'].contains(status)) {
          _pollTimer?.cancel();
          _pendingOrderId = null;
          _needsResumeCheck = false;
        }
      }
    } catch (e) {
      if (!silent) {
        _showMsg('Không tìm thấy đơn hàng #$orderId: $e', error: true);
      }
    } finally {
      if (!silent && mounted) setState(() => _busy = false);
    }
  }

  Future<void> _runAiJobMatchAnalysis() async {
    if (_selectedJobIdForAi == null) return;
    setState(() => _busy = true);
    try {
      final res = await widget.api.post(
        '/students/me/ai/job-match',
        body: {'jobId': _selectedJobIdForAi},
      );
      if (res is Map<String, dynamic>) {
        setState(() => _jobMatchAnalysis = res);
      }
      _showMsg('Đã hoàn tất phân tích độ khớp CV - JD bằng AI!');
    } catch (e) {
      _showMsg('Lỗi phân tích AI: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if(_loadError!=null) return Center(child:TextButton(onPressed:_loadBillingData,child:Text('Không tải được bảng giá. Thử lại: $_loadError')));
    final isProActive = _subscription != null &&
        ((_subscription!['active'] == true) ||
            (_subscription!['status']?.toString().toUpperCase() == 'ACTIVE'));

    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Nâng cấp Tài khoản & Thanh toán PayOS',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: MoreJobColors.ink,
                      ),
                    ),
                  ),
                  StatusPill(
                    label: isProActive ? 'Student AI Pro' : 'Tài khoản Free',
                    color: isProActive
                        ? MoreJobColors.green
                        : MoreJobColors.brand,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TabBar(
                controller: _tabController,
                isScrollable: true,
                labelColor: MoreJobColors.brand,
                unselectedLabelColor: MoreJobColors.muted,
                indicatorColor: MoreJobColors.brand,
                tabs: const [
                  Tab(text: 'Bảng giá & Gói dịch vụ'),
                  Tab(text: 'Quyền lợi & Hóa đơn'),
                  Tab(text: 'Kiểm tra Đơn hàng PayOS'),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildPlansTab(),
              _buildActivePremiumTab(isProActive),
              _buildOrderTrackingTab(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPlansTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Checkout Hero matching web JobSearchPricing
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF071F35), Color(0xFF173E50), Color(0xFF0B5E59)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: const [
              BoxShadow(
                color: Color(0x280F2B3B),
                blurRadius: 20,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.stars_rounded, size: 16, color: Color(0xFFF2CC8D)),
                  SizedBox(width: 6),
                  Text(
                    'MOREJOB CHECKOUT',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                      color: Color(0xFFF2CC8D),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'Chọn quyền lợi phù hợp.\nThanh toán khi bạn sẵn sàng.',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Mỗi lượt mua áp dụng cho một bộ kết quả hoặc dịch vụ đã chọn. Giá được công khai minh bạch, không tự động gia hạn.',
                style: TextStyle(fontSize: 12.5, color: Color(0xFFC9D9DF), height: 1.4),
              ),
              const SizedBox(height: 16),
              // Payment Seal
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                ),
                child: const Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: Color(0xFFF5D39C),
                      child: Icon(Icons.qr_code_2_rounded, color: Color(0xFF17384E), size: 24),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'CỔNG THANH TOÁN',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.1,
                              color: Color(0xFFA9C0C9),
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'PayOS',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            'QR ngân hàng 24/7 • Tự động kích hoạt sau vài giây',
                            style: TextStyle(fontSize: 11, color: Color(0xFFD6E2E6)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        // Trust badges row
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFDDE4E4)),
          ),
          child: const Wrap(
            alignment: WrapAlignment.spaceAround, spacing:12, runSpacing:8,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.shield_outlined, size: 14, color: MoreJobColors.brand),
                  SizedBox(width: 4),
                  Text('Bảo mật', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF4B6372))),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.verified_outlined, size: 14, color: MoreJobColors.brand),
                  SizedBox(width: 4),
                  Text('Rõ ràng', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF4B6372))),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.lock_outline, size: 14, color: MoreJobColors.brand),
                  SizedBox(width: 4),
                  Text('Không lưu thẻ', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF4B6372))),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Group workshop article
        if(_plans.any((p)=>p['code']=='GROUP_CAREER_EVENT')) _buildGroupCareerEventCard(),
        const SizedBox(height: 16),
        const Text(
          'Gói dịch vụ cá nhân',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: MoreJobColors.ink),
        ),
        const SizedBox(height: 10),
        // Plans list
        ..._plans.map((item) {
          final p = item as Map<String, dynamic>;
          final code = (p['code'] ?? p['planCode'] ?? '').toString();
          if (code == 'GROUP_CAREER_EVENT') return const SizedBox.shrink();
          final isHighlight = code == 'STUDENT_AI_PRO' || code == 'JOB_MATCH_5_V2';
          final features = p['features'] is List
              ? (p['features'] as List).map((e) => e.toString()).toList()
              : <String>[
                  'Kích hoạt tức thì sau khi quét QR PayOS',
                  'Đồng bộ quyền lợi trên cả Web và Mobile App',
                ];

          return Card(
            margin: const EdgeInsets.only(bottom: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(
                color: isHighlight ? MoreJobColors.brand : MoreJobColors.border,
                width: isHighlight ? 2 : 1,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          (p['name'] ?? code).toString(),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      if (p['badge'] != null)
                        StatusPill(
                          label: p['badge'].toString(),
                          color: MoreJobColors.brand,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _formatVnd(p['price'] ?? p['amount']),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: MoreJobColors.navy,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    (p['description'] ?? '').toString(),
                    style: const TextStyle(
                      fontSize: 13,
                      color: MoreJobColors.muted,
                    ),
                  ),
                  const Divider(height: 22),
                  ...features.map(
                    (f) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.check_circle,
                            size: 16,
                            color: MoreJobColors.green,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              f,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _busy ? null : () => _startCheckout(p),
                      icon: const Icon(Icons.qr_code_scanner, size: 18),
                      label: const Text('Thanh toán qua PayOS'),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 12),
        // Process row
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Quy trình thanh toán PayOS',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: MoreJobColors.ink),
              ),
              SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('01 Chọn gói/việc', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
                  Icon(Icons.arrow_forward, size: 12, color: MoreJobColors.muted),
                  Text('02 Quét QR PayOS', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
                  Icon(Icons.arrow_forward, size: 12, color: MoreJobColors.muted),
                  Text('03 Mở quyền lợi', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: MoreJobColors.green)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGroupCareerEventCard() {
    final plan=_plans.firstWhere((p)=>p['code']=='GROUP_CAREER_EVENT');
    final unitPrice=(plan['price'] as num).toInt();
    final total = _groupParticipants * unitPrice;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0A263A), Color(0xFF173E50)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF315563)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x250D2D3E),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.school_rounded, color: Color(0xFFF2CC8D), size: 16),
              ),
              const SizedBox(width: 8),
              const Text(
                'DÀNH CHO LỚP HỌC • WORKSHOP',
                style: TextStyle(
                  color: Color(0xFFF2CC8D),
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Trải nghiệm hướng nghiệp theo nhóm',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Khám phá nghề, tìm việc đúng ngành và luyện phỏng vấn AI trong một chương trình triển khai đồng bộ cho tập thể.',
            style: TextStyle(color: Color(0xFFBFD1D8), fontSize: 12.5, height: 1.4),
          ),
          const Divider(height: 24, color: Color(0xFF284C5C)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Số người tham gia:',
                style: TextStyle(color: Color(0xFFDCE8EB), fontSize: 13, fontWeight: FontWeight.w600),
              ),
              Text(
                '$_groupParticipants người (Tối thiểu $minGroupSize)',
                style: const TextStyle(color: Color(0xFFF5D39C), fontSize: 13, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          Slider(
            value: _groupParticipants.toDouble().clamp(minGroupSize.toDouble(), 300.0),
            min: minGroupSize.toDouble(),
            max: 300.0,
            divisions: 27,
            activeColor: const Color(0xFFF5D39C),
            inactiveColor: Colors.white24,
            label: '$_groupParticipants người (tối đa $maxGroupSize)',
            onChanged: (val) {
              setState(() => _groupParticipants = val.round().clamp(minGroupSize, maxGroupSize));
            },
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Tổng thanh toán:', style: TextStyle(color: Colors.white70, fontSize: 11.5)),
                    Text('${_formatVnd(unitPrice)}/người • trả 1 lần', style: TextStyle(color: Colors.white38, fontSize: 10)),
                  ],
                ),
                Text(
                  _formatVnd(total),
                  style: const TextStyle(
                    color: Color(0xFFF5D39C),
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF5D39C),
                foregroundColor: const Color(0xFF0A263A),
              ),
              onPressed: _busy
                  ? null
                  : () => _startCheckout(
                        {
                          'planCode': 'GROUP_CAREER_EVENT',
                          'name': 'Trải nghiệm hướng nghiệp theo nhóm',
                          'price': total,
                        },
                        participantCount: _groupParticipants,
                      ),
              icon: const Icon(Icons.arrow_forward_rounded, size: 16),
              label: const Text(
                'Thanh toán PayOS theo nhóm',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivePremiumTab(bool isProActive) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [MoreJobColors.navy, Color(0xFF1D4F91)],
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.workspace_premium,
                      color: MoreJobColors.brand, size: 28),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isProActive
                              ? 'Bạn đang sở hữu Gói Student AI Pro'
                              : 'Bạn đang dùng Tài khoản Cơ bản',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          isProActive
                              ? 'Thời hạn còn lại đến: ${_subscription?['endDate'] ?? _subscription?['endsAt'] ?? '30 ngày tới'}'
                              : 'Quyền lợi được kích hoạt theo từng gói đã thanh toán.',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Công cụ phân tích độ khớp CV & JD độc quyền (AI Match)',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
        const SizedBox(height: 6),
        const Text(
          'Chọn vị trí tuyển dụng để AI đối chiếu với CV của bạn và đưa ra chiến lược chỉnh sửa.',
          style: TextStyle(fontSize: 13, color: MoreJobColors.muted),
        ),
        const SizedBox(height: 12),
        if (_jobs.isNotEmpty) ...[
          DropdownButtonFormField<int>(
            initialValue: _selectedJobIdForAi, isExpanded:true,
            decoration: const InputDecoration(
              labelText: 'Chọn tin tuyển dụng cần phân tích',
            ),
            items: _jobs.map((j) {
              return DropdownMenuItem<int>(
                value: j['id'] as int?,
                child: Text(
                  '${j['title']} • ${j['companyName'] ?? ''}',
                  overflow: TextOverflow.ellipsis,
                ),
              );
            }).toList(),
            onChanged: (val) => setState(() => _selectedJobIdForAi = val),
          ),
          const SizedBox(height: 10),
          ElevatedButton.icon(
            onPressed: _busy ? null : _runAiJobMatchAnalysis,
            icon: const Icon(Icons.analytics_outlined),
            label: const Text('Phân tích độ tương thích CV-JD qua AI'),
          ),
        ],
        if (_jobMatchAnalysis != null) ...[
          const SizedBox(height: 16),
          Card(
            color: const Color(0xFFF8FAFC),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.auto_awesome,
                          color: MoreJobColors.brand, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Điểm tương thích: ${_jobMatchAnalysis!['score'] ?? '—'}%',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: MoreJobColors.navy,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  Text(
                    (_jobMatchAnalysis!['summary'] ??
                            _jobMatchAnalysis!['analysis'] ??
                            (_jobMatchAnalysis!['fitReasons'] as List? ?? []).join('\n'))
                        .toString(),
                    style: const TextStyle(fontSize: 13, height: 1.45),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildOrderTrackingTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Tra cứu & Xác minh Đơn hàng PayOS',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        const Text(
          'Nhập mã đơn hàng PayOS hoặc kiểm tra trạng thái đơn vừa thanh toán.',
          style: TextStyle(fontSize: 13, color: MoreJobColors.muted),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _orderIdCtrl,
                decoration: const InputDecoration(
                  labelText: 'Mã đơn hàng (Order ID / Code)',
                  prefixIcon: Icon(Icons.receipt_long),
                ),
              ),
            ),
            const SizedBox(width: 10),
            ElevatedButton(
              onPressed: _busy ? null : () => _checkOrderStatus(_orderIdCtrl.text),
              child: const Text('Tra cứu'),
            ),
          ],
        ),
        if (_currentOrder != null) ...[
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Đơn #${_currentOrder!['orderId'] ?? _currentOrder!['orderCode'] ?? _currentOrder!['id']}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      StatusPill(
                        label: (_currentOrder!['status'] ?? 'PENDING').toString(),
                        color: (_currentOrder!['status'] == 'PAID' ||
                                _currentOrder!['status'] == 'COMPLETED')
                            ? MoreJobColors.green
                            : MoreJobColors.brand,
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  Text('Gói: ${_currentOrder!['planCode'] ?? 'Dịch vụ MoreJob'}'),
                  const SizedBox(height: 4),
                  Text(
                    'Số tiền: ${_formatVnd(_currentOrder!['amount'] ?? _currentOrder!['price'] ?? 0)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: MoreJobColors.navy,
                    ),
                  ),
                  if (_currentOrder!['checkoutUrl'] != null) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final uri = Uri.tryParse(_currentOrder!['checkoutUrl'].toString());
                        if (uri != null) {
                          final orderId = _currentOrder!['orderId'] ??
                              _currentOrder!['orderCode'] ??
                              _currentOrder!['id'];
                          if (orderId != null) {
                            _pendingOrderId = orderId.toString();
                            _needsResumeCheck = true;
                          }
                          final launcher = widget.launchCheckoutUrl ??
                              (u) => launchUrl(u, mode: LaunchMode.externalApplication);
                          await launcher(uri);
                        }
                      },
                      icon: const Icon(Icons.open_in_new, size: 16),
                      label: const Text('Mở lại trang thanh toán PayOS'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
