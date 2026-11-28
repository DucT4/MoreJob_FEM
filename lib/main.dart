import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';

import 'admin_pages.dart';
import 'ai_interview.dart';
import 'api.dart';
import 'billing_pages.dart';
import 'candidate_jobs.dart';
import 'candidate_activity.dart';
import 'cv_studio.dart';
import 'forgot_password.dart';
import 'student_pages.dart';
import 'theme.dart';
import 'utilities.dart';
import 'web_portal.dart';

void main() => runApp(const MoreJobApp());

final api = MoreJobApi();

class MoreJobApp extends StatefulWidget {
  const MoreJobApp({super.key});
  @override
  State<MoreJobApp> createState() => _MoreJobAppState();
}

class _MoreJobAppState extends State<MoreJobApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  late final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _linkSub;
  int? _pendingDeepLinkOrderId;
  bool _sessionReady = false;
  late Future<bool> session;

  @override
  void initState() {
    super.initState();
    session = _restoreSession();
    _initDeepLinks();
  }

  @override
  void dispose() {
    _linkSub?.cancel();
    super.dispose();
  }

  Future<bool> _restoreSession() async {
    final restored = await api.restore();
    if (!mounted) return restored;
    _sessionReady = restored;
    if (restored && _pendingDeepLinkOrderId != null) {
      _openPaymentResult(_pendingDeepLinkOrderId!);
    }
    return restored;
  }

  Future<void> _initDeepLinks() async {
    try {
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null && mounted) {
        _handleIncomingUri(initialUri);
      }
    } catch (_) {
      // Ignore on unsupported platforms or headless tests.
    }
    try {
      _linkSub = _appLinks.uriLinkStream.listen(
        (uri) {
          if (mounted) _handleIncomingUri(uri);
        },
        onError: (_) {},
      );
    } catch (_) {}
  }

  void _handleIncomingUri(Uri uri) {
    final orderId = parsePaymentResultLink(uri);
    if (orderId == null) return;
    if (_sessionReady && api.user != null) {
      _openPaymentResult(orderId);
    } else {
      _pendingDeepLinkOrderId = orderId;
    }
  }

  void _openPaymentResult(int orderId) {
    _pendingDeepLinkOrderId = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final nav = _navigatorKey.currentState;
      if (nav == null) return;
      nav.push(
        MaterialPageRoute<void>(
          builder: (_) => PaymentResultPage(
            api: api,
            orderId: orderId,
            onBackToPricing: () {
              nav.pushReplacement(
                MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                    appBar: AppBar(
                      title: const Text('Nâng cấp AI Pro & PayOS'),
                    ),
                    body: BillingPricingPage(api: api),
                  ),
                ),
              );
            },
          ),
        ),
      );
    });
  }

  void changed() {
    final loggedIn = api.user != null;
    setState(() {
      _sessionReady = loggedIn;
      session = Future.value(loggedIn);
    });
    if (loggedIn && _pendingDeepLinkOrderId != null) {
      _openPaymentResult(_pendingDeepLinkOrderId!);
    }
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        navigatorKey: _navigatorKey,
        title: 'MoreJob - Nền tảng Tuyển dụng & AI Career Copilot',
        debugShowCheckedModeBanner: false,
        theme: MoreJobTheme.lightTheme,
        home: FutureBuilder<bool>(
          future: session,
          builder: (context, snapshot) {
            if(snapshot.hasError) return Scaffold(body:Center(child:TextButton(onPressed:()=>setState(()=>session=_restoreSession()),child:const Text('Không khôi phục được phiên. Thử lại'))));
            if (!snapshot.hasData) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            if (!snapshot.data!) {
              return AuthPage(onLogin: changed);
            }
            if (api.isAdmin) {
              return AdminPortalPage(
                api: api,
                onLogout: () async {
                  await api.logout();
                  try {
                    await WebFeaturePage.clearWebSession();
                  } catch (_) {}
                  changed();
                },
              );
            }
            return HomePage(onLogout: changed);
          },
        ),
      );
}

void showError(BuildContext context, Object error) {
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error.toString()),
        backgroundColor: MoreJobColors.danger,
      ),
    );
  }
}

void showSuccess(BuildContext context, String message) {
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: MoreJobColors.navy,
      ),
    );
  }
}

// =============================================================================
// AUTH & PUBLIC LANDING / RECRUITMENT FEED + UTILITIES BEFORE LOGIN
// =============================================================================
class AuthPage extends StatefulWidget {
  const AuthPage({super.key, required this.onLogin, this.api});
  final VoidCallback onLogin;
  final MoreJobApi? api;
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  int _publicTab = 0; // 0: Đăng nhập/Đăng ký, 1: Việc làm công khai, 2: 9 Tiện ích
  bool _publicFeedVisited = false;
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  bool register = false;
  bool busy = false;

  MoreJobApi get _api => widget.api ?? api;

  @override
  void dispose() { name.dispose(); email.dispose(); password.dispose(); super.dispose(); }

  Future<void> submit() async {
    if (!email.text.contains('@') ||
        password.text.length < 6 ||
        (register && name.text.trim().isEmpty)) {
      showError(context, 'Kiểm tra họ tên, email và mật khẩu ít nhất 6 ký tự.');
      return;
    }
    setState(() => busy = true);
    try {
      if (register) {
        await _api.register(name.text.trim(), email.text.trim(), password.text);
      } else {
        await _api.login(email.text.trim(), password.text);
      }
      widget.onLogin();
    } catch (error) {
      if (mounted) showError(context, error);
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Row(
            children: [
              MoreJobLogoText(fontSize: 22),
              SizedBox(width: 10),
              StatusPill(label: 'AI Career Copilot', color: MoreJobColors.brand),
            ],
          ),
        ),
        body: IndexedStack(
          index: _publicTab,
          children: [
            _buildLoginCard(context),
            _publicFeedVisited
                ? _buildPublicRecruitmentFeed()
                : const SizedBox.shrink(),
            const UtilitiesHubPage(embedded: true),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _publicTab,
          onDestinationSelected: (idx) => setState(() {
            _publicTab = idx;
            if (idx == 1) _publicFeedVisited = true;
          }),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.login_rounded),
              label: 'Tài khoản',
            ),
            NavigationDestination(
              icon: Icon(Icons.work_outline_rounded),
              label: 'Việc làm',
            ),
            NavigationDestination(
              icon: Icon(Icons.grid_view_rounded),
              label: '9 Tiện ích',
            ),
          ],
        ),
      );

  Widget _buildLoginCard(BuildContext context) {
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [MoreJobColors.navy, Color(0xFF1A4F8B)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StatusPill(
                        label: 'Nền tảng việc làm thế hệ mới',
                        color: MoreJobColors.brand,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'Kết nối Sinh viên & Doanh nghiệp bằng AI Matching',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          height: 1.3,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Tạo CV chuẩn ATS, phân tích độ khớp JD, luyện phỏng vấn thử AI 1-1 và 9 bộ công cụ sự nghiệp miễn phí.',
                        style: TextStyle(color: Colors.white70, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          register
                              ? 'Đăng ký tài khoản Ứng viên'
                              : 'Đăng nhập vào MoreJob',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: MoreJobColors.ink,
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (register) ...[
                          TextField(
                            controller: name,
                            decoration: const InputDecoration(
                              labelText: 'Họ và tên',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        TextField(
                          controller: email,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Email (Ứng viên hoặc Admin)',
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: password,
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'Mật khẩu',
                            prefixIcon: Icon(Icons.lock_outline),
                          ),
                        ),
                        if (!register) ...[
                          const SizedBox(height: 6),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: busy
                                  ? null
                                  : () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) =>
                                              const ForgotPasswordPage(),
                                        ),
                                      );
                                    },
                              child: const Text('Quên mật khẩu?'),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ] else
                          const SizedBox(height: 18),
                        ElevatedButton(
                          onPressed: busy ? null : submit,
                          child: Text(
                            busy
                                ? 'Đang xử lý...'
                                : (register ? 'Tạo tài khoản ngay' : 'Đăng nhập'),
                          ),
                        ),
                        TextButton(
                          onPressed: busy
                              ? null
                              : () => setState(() => register = !register),
                          child: Text(
                            register
                                ? 'Đã có tài khoản? Đăng nhập'
                                : 'Chưa có tài khoản? Đăng ký ứng viên mới',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPublicRecruitmentFeed() => CandidateJobsPage(
    api: _api, authenticated: false,
    onInterview: (_) => setState(() => _publicTab = 0),
  );
}

// =============================================================================
// AUTHENTICATED STUDENT WORKSPACE (HOME PAGE)
// =============================================================================
class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.onLogout});
  final VoidCallback onLogout;
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int tab = 0;
  bool loading = true;

  // Core data
  List<dynamic> recommended = [];
  List<dynamic> saved = [];
  List<dynamic> cvs = [];
  List<dynamic> applications = [];
  Map<String, dynamic>? profile;
  int unread = 0;

  List<Map<String,dynamic>> interviews = [];
  String? loadError;

  @override
  void initState() { super.initState(); loadAll(); }

  Future<void> loadAll() async {
    if (!mounted) return;
    setState(() { loading = true; loadError = null; });
    try {
      final result = await Future.wait([
        Future.value(<dynamic>[]),
        api.getAllPages('/students/me/saved-jobs'),
        api.getAllPages('/students/me/cvs'),
        api.getAllPages('/students/me/applications'),
        api.get('/student-profiles/me'),
        api.getAllPages('/conversations/me'),
      ]);
      if (!mounted) return;
      recommended = pageItems(result[0]); saved = pageItems(result[1]);
      cvs = pageItems(result[2]); applications = pageItems(result[3]);
      profile = Map<String,dynamic>.from(result[4] as Map);
      unread=pageItems(result[5]).fold<int>(0,(total,c)=>total+(c['unreadCount'] as num? ?? 0).toInt());
      final allInterviews = await Future.wait(applications.map((app) async {
        final list = pageItems(await api.get('/students/me/applications/${app['id']}/interviews'));
        return list.map((item) => <String,dynamic>{'jobTitle':app['jobTitle'],'companyName':app['companyName'],...item}).toList();
      }));
      if (!mounted) return;
      interviews = allInterviews.expand((items) => items).toList();
    } catch(e) { if (mounted) loadError = '$e'; }
    if (mounted) setState(() => loading = false);
  }

  Future<void> _showJobDetailAndApplyModal(Map<String, dynamic> job) async {
    int? chosenCvId = cvs.isEmpty ? null : (cvs.first['id'] as num).toInt();
    final coverCtrl = TextEditingController();
    try {
      job = Map<String,dynamic>.from(await api.get('/jobs/${job['id']}') as Map);
    } catch(e) { if(mounted) showError(context,e); coverCtrl.dispose(); return; }
    if(!mounted) { coverCtrl.dispose(); return; }

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.8,
          maxChildSize: 0.94,
          minChildSize: 0.5,
          builder: (ctx, scrollCtrl) => ListView(
            controller: scrollCtrl,
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      (job['title'] ?? 'Vị trí tuyển dụng').toString(),
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.bookmark_add_outlined,
                        color: MoreJobColors.brand),
                    onPressed: () async {
                      try {
                        await api.post(
                          '/students/me/saved-jobs',
                          body: {'jobId': job['id']},
                        );
                        if (mounted) showSuccess(context, 'Đã lưu việc làm!');
                        await loadAll();
                      } catch (e) {
                        if (mounted) showError(context, e);
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 6),
              InkWell(
                onTap: () {
                  final compId = job['companyId'] ?? job['employerId'];
                  if (compId == null) return;
                  showCompanyProfileSheet(
                    context,
                    api: api,
                    companyId: compId,
                    fallbackCompanyName: job['companyName']?.toString(),
                  );
                },
                child: Row(
                  children: [
                    const Icon(Icons.business,
                        size: 16, color: MoreJobColors.brand),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${job['companyName'] ?? 'Doanh nghiệp đối tác'} (Xem hồ sơ công ty)',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: MoreJobColors.brand,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  StatusPill(
                    label: (job['location'] ?? 'Việt Nam').toString(),
                    color: MoreJobColors.navy,
                  ),
                  StatusPill(
                    label: (job['jobType'] ?? 'FULL_TIME').toString(),
                    color: MoreJobColors.green,
                  ),
                  if (job['salaryRange'] != null || job['salaryMax'] != null)
                    StatusPill(
                      label:
                          (job['salaryRange'] ?? '${job['salaryMax']} VND')
                              .toString(),
                      color: MoreJobColors.brand,
                    ),
                ],
              ),
              const Divider(height: 24),
              const Text(
                'Mô tả công việc (Job Description)',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
              ),
              const SizedBox(height: 6),
              Text(
                (job['description'] ?? 'Đang cập nhật mô tả chi tiết.')
                    .toString(),
                style: const TextStyle(fontSize: 13.5, height: 1.5),
              ),
              if (job['requirements'] != null) ...[
                const SizedBox(height: 14),
                const Text(
                  'Yêu cầu ứng viên',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
                const SizedBox(height: 6),
                Text(
                  job['requirements'].toString(),
                  style: const TextStyle(fontSize: 13.5, height: 1.5),
                ),
              ],
              const Divider(height: 28),
              const Text(
                'Nộp hồ sơ ứng tuyển ngay',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
              const SizedBox(height: 10),
              if (cvs.isNotEmpty)
                DropdownButtonFormField<int?>(
                  initialValue: chosenCvId,
                  decoration: const InputDecoration(
                    labelText: 'Chọn CV trong tủ hồ sơ của bạn',
                  ),
                  items: cvs.map((c) {
                    final id = c['id'] is int
                        ? c['id'] as int
                        : int.tryParse('${c['id']}');
                    return DropdownMenuItem<int?>(
                      value: id,
                      child: Text(
                        (c['title'] ?? c['fileName'] ?? 'CV #$id').toString(),
                      ),
                    );
                  }).toList(),
                  onChanged: (v) => setModalState(() => chosenCvId = v),
                ),
              const SizedBox(height: 10),
              TextField(
                controller: coverCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Thư giới thiệu ngắn gọn (Cover Letter)',
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: () async {
                  final coverLetter = coverCtrl.text.trim();
                  Navigator.pop(ctx);
                  try {
                    await api.post(
                      '/students/me/applications',
                      body: {
                        'jobId': job['id'],
                        'cvId': ?chosenCvId,
                        if (coverLetter.isNotEmpty) 'coverLetter': coverLetter,
                      },
                    );
                    if (mounted) {
                      showSuccess(context, 'Đã nộp đơn ứng tuyển thành công!');
                    }
                    await loadAll();
                  } catch (e) {
                    if (mounted) showError(context, e);
                  }
                },
                icon: const Icon(Icons.send_rounded),
                label: const Text('Xác nhận Ứng tuyển'),
              ),
            ],
          ),
        ),
      ),
    );
    coverCtrl.dispose();
  }

  void _openNotificationsSheet() => _openAuxiliaryPage(
    'Cập nhật tuyển dụng', CandidateActivityPage(api: api),
  );

  void _openAuxiliaryPage(String title, Widget page) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(title)),
          body: page,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      // 0: Student Dashboard
      StudentDashboardView(
        profile: profile,
        cvs: cvs,
        applications: applications,
        savedJobs: saved,
        recommendedJobs: recommended,
        interviews: interviews,
        onNavigateJobs: () => setState(() => tab = 1),
        onNavigateCvStudio: () => setState(() => tab = 2),
        onNavigateApplications: () => setState(() => tab = 3),
        onNavigateAiInterview: () => _openAuxiliaryPage(
          'Phỏng vấn thử AI 1-1',
          AiInterviewPage(api: api),
        ),
        onSelectJob: _showJobDetailAndApplyModal,
      ),
      // 1: Recruitment Feed + CV Match Batches
      CandidateJobsPage(api: api, onCreateCv: () => setState(() => tab = 2),
        onInterview: (position) => _openAuxiliaryPage('Phỏng vấn AI', AiInterviewPage(api: api, initialPosition: position))),
      // 2: Full CV Studio
      CvStudioPage(
        api: api,
        initialProfile: profile,
        onOpenCheckoutTemplateUnlock: () => _openAuxiliaryPage(
          'Nâng cấp & Mở khóa Pro',
          BillingPricingPage(api: api),
        ),
      ),
      // 3: Applications Kanban + Weekly Schedule
      ApplicationsAndScheduleView(
        api: api,
        applications: applications,
        onRefreshApplications: loadAll,
      ),
      // 4: 9 Career Utilities Hub
      const UtilitiesHubPage(embedded: true),
      // 5: Student Profile + Skills + Onboarding
      StudentProfileEnhancedView(
        api: api,
        initialProfile: profile,
        onProfileUpdated: loadAll,
        onNavigateJobs: () => setState(() => tab = 1),
        onNavigateCvStudio: () => setState(() => tab = 2),
        onNavigateAiInterview: () => _openAuxiliaryPage(
          'Phỏng vấn thử AI 1-1',
          AiInterviewPage(api: api),
        ),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const MoreJobLogoText(fontSize: 21),
        actions: [
          IconButton(
            tooltip: 'Tin nhắn với Nhà tuyển dụng',
            onPressed: () => _openAuxiliaryPage(
              'Tin nhắn & Hội thoại',
              ConversationsView(api: api),
            ),
            icon: const Icon(Icons.forum_outlined),
          ),
          IconButton(
            tooltip: 'Cập nhật tuyển dụng',
            onPressed: _openNotificationsSheet,
            icon: Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread'),
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
          IconButton(
            tooltip: 'Gói Pro & Thanh toán PayOS',
            onPressed: () => _openAuxiliaryPage(
              'Nâng cấp AI Pro & PayOS',
              BillingPricingPage(
                api: api,
              ),
            ),
            icon: const Icon(
              Icons.workspace_premium,
              color: MoreJobColors.brand,
            ),
          ),
        ],
      ),
      drawer: _buildAppDrawer(),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : loadError != null ? Center(child: Padding(padding: const EdgeInsets.all(20), child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('Chưa tải đủ dữ liệu: $loadError'),
              FilledButton(onPressed: loadAll, child: const Text('Thử lại')),
              TextButton(onPressed: () => setState(() => loadError = null), child: const Text('Tiếp tục với dữ liệu đã tải')),
            ]))) : pages[tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (idx) => setState(() => tab = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Tổng quan',
          ),
          NavigationDestination(
            icon: Icon(Icons.work_outline),
            selectedIcon: Icon(Icons.work_rounded),
            label: 'Việc làm',
          ),
          NavigationDestination(
            icon: Icon(Icons.description_outlined),
            selectedIcon: Icon(Icons.description_rounded),
            label: 'CV Studio',
          ),
          NavigationDestination(
            icon: Icon(Icons.view_kanban_outlined),
            selectedIcon: Icon(Icons.view_kanban_rounded),
            label: 'Ứng tuyển',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'Tiện ích',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Hồ sơ',
          ),
        ],
      ),
    );
  }

  Widget _buildAppDrawer() {
    final fullName = (profile?['fullName'] ?? api.user?['fullName'] ?? 'Ứng viên')
        .toString();
    final emailStr =
        (profile?['email'] ?? api.user?['email'] ?? '').toString();

    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              color: MoreJobColors.navy,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const MoreJobLogoText(fontSize: 22, darkBackground: true),
                  const SizedBox(height: 12),
                  Text(
                    fullName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    emailStr,
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.menu_book_rounded,
                  color: MoreJobColors.brand),
              title: const Text('Cẩm nang nghề nghiệp (8 ngành)'),
              subtitle: const Text('Kỹ năng, cơ hội & định hướng việc làm'),
              onTap: () {
                Navigator.pop(context);
                setState(() => tab = 1);
              },
            ),
            ListTile(
              leading: const Icon(Icons.record_voice_over,
                  color: MoreJobColors.brand),
              title: const Text('Phỏng vấn thử AI (AI Mock Interview)'),
              onTap: () {
                Navigator.pop(context);
                _openAuxiliaryPage(
                  'Phỏng vấn thử AI 1-1',
                  AiInterviewPage(api: api),
                );
              },
            ),
            ListTile(
              leading:
                  const Icon(Icons.forum_outlined, color: MoreJobColors.navy),
              title: const Text('Tin nhắn với Nhà tuyển dụng'),
              onTap: () {
                Navigator.pop(context);
                _openAuxiliaryPage(
                  'Tin nhắn & Hội thoại',
                  ConversationsView(api: api),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.workspace_premium,
                  color: MoreJobColors.brand),
              title: const Text('Bảng giá AI Pro & Thanh toán PayOS'),
              onTap: () {
                Navigator.pop(context);
                _openAuxiliaryPage(
                  'Bảng giá & Nâng cấp AI Pro',
                  BillingPricingPage(api: api),
                );
              },
            ),
            ListTile(leading: const Icon(Icons.calendar_month), title: const Text('Lịch phỏng vấn'), onTap: () { Navigator.pop(context); _openAuxiliaryPage('Lịch phỏng vấn', CandidateInterviewsPage(api: api)); }),
            ListTile(leading: const Icon(Icons.bookmark_outline), title: const Text('Việc làm đã lưu'), onTap: () { Navigator.pop(context); _openAuxiliaryPage('Việc làm đã lưu', SavedJobsPage(api: api, onSelectJob: _showJobDetailAndApplyModal)); }),
            ListTile(
              leading: const Icon(Icons.language, color: MoreJobColors.green),
              title: const Text('Cổng Web Đồng bộ (Web Portal Hub)'),
              onTap: () {
                Navigator.pop(context);
                _openAuxiliaryPage(
                  'Cổng Web MoreJob',
                  WebPortalHub(session: api),
                );
              },
            ),
            const Divider(),
            ListTile(
              leading:
                  const Icon(Icons.logout, color: MoreJobColors.danger),
              title: const Text(
                'Đăng xuất',
                style: TextStyle(color: MoreJobColors.danger),
              ),
              onTap: () async {
                Navigator.pop(context);
                await api.logout();
                try {
                  await WebFeaturePage.clearWebSession();
                } catch (_) {}
                widget.onLogout();
              },
            ),
          ],
        ),
      ),
    );
  }

}
