import 'package:file_picker/file_picker.dart';
export 'candidate_messages.dart';
import 'package:flutter/material.dart';

import 'api.dart';
import 'theme.dart';
import 'utilities.dart';

// =============================================================================
// 1. STUDENT DASHBOARD VIEW
// =============================================================================
class StudentDashboardView extends StatelessWidget {
  final Map<String, dynamic>? profile;
  final List<dynamic> cvs;
  final List<dynamic> applications;
  final List<dynamic> savedJobs;
  final List<dynamic> recommendedJobs;
  final List<dynamic> interviews;
  final VoidCallback onNavigateJobs;
  final VoidCallback onNavigateCvStudio;
  final VoidCallback onNavigateApplications;
  final VoidCallback onNavigateAiInterview;
  final void Function(Map<String, dynamic> job) onSelectJob;

  const StudentDashboardView({
    super.key,
    required this.profile,
    required this.cvs,
    required this.applications,
    required this.savedJobs,
    required this.recommendedJobs,
    required this.interviews,
    required this.onNavigateJobs,
    required this.onNavigateCvStudio,
    required this.onNavigateApplications,
    required this.onNavigateAiInterview,
    required this.onSelectJob,
  });

  @override
  Widget build(BuildContext context) {
    final name = (profile?['fullName'] ?? 'Ứng viên MoreJob').toString();
    final major =
        (profile?['major'] ?? 'Sinh viên & Người tìm việc').toString();
    final uni = (profile?['university'] ?? '').toString();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Hero Welcome Card matching web StudentDashboard
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [MoreJobColors.navy, Color(0xFF1A4F8B)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: MoreJobColors.brand,
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : 'M',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Xin chào, $name 👋',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          uni.isNotEmpty ? '$major • $uni' : major,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton.icon(
                    onPressed: onNavigateJobs,
                    icon: const Icon(Icons.bolt, size: 16),
                    label: const Text('So khớp CV & Tìm việc'),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white38),
                    ),
                    onPressed: onNavigateCvStudio,
                    icon: const Icon(Icons.description_outlined, size: 16),
                    label: const Text('CV Studio'),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white38),
                    ),
                    onPressed: onNavigateAiInterview,
                    icon: const Icon(Icons.record_voice_over, size: 16),
                    label: const Text('Phỏng vấn AI'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // 4 KPI Cards
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.65,
          children: [
            _buildKpiTile(
              label: 'Đơn ứng tuyển',
              value: '${applications.length}',
              icon: Icons.send_rounded,
              color: MoreJobColors.brand,
              onTap: onNavigateApplications,
            ),
            _buildKpiTile(
              label: 'CV trong tủ',
              value: '${cvs.length}',
              icon: Icons.description_rounded,
              color: MoreJobColors.navy,
              onTap: onNavigateCvStudio,
            ),
            _buildKpiTile(
              label: 'Việc đã lưu',
              value: '${savedJobs.length}',
              icon: Icons.bookmark_rounded,
              color: MoreJobColors.green,
              onTap: onNavigateJobs,
            ),
            _buildKpiTile(
              label: 'Lịch phỏng vấn',
              value: '${interviews.length}',
              icon: Icons.event_available_rounded,
              color: const Color(0xFF8B5CF6),
              onTap: onNavigateApplications,
            ),
          ],
        ),
        const SizedBox(height: 16),
        // 30-day Activity Mini Chart
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Tần suất ứng tuyển & Tương tác hồ sơ',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    StatusPill(
                      label: '30 ngày qua',
                      color: MoreJobColors.navy,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 104,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: List.generate(7, (idx) {
                      final heights = [26.0, 42.0, 35.0, 58.0, 48.0, 72.0, 64.0];
                      final labels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
                      return Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Container(
                              width: 20,
                              height: heights[idx],
                              decoration: BoxDecoration(
                                color: idx >= 5
                                    ? MoreJobColors.brand
                                    : MoreJobColors.navy.withValues(alpha: 0.75),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              labels[idx],
                              style: const TextStyle(
                                fontSize: 11,
                                color: MoreJobColors.muted,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        // Recommended Jobs Section
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Việc làm AI gợi ý phù hợp nhất',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            TextButton(
              onPressed: onNavigateJobs,
              child: const Text('Xem tất cả'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (recommendedJobs.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Hãy cập nhật kỹ năng và tải CV để nhận gợi ý việc làm chính xác hơn.',
                style: TextStyle(color: MoreJobColors.muted),
              ),
            ),
          )
        else
          ...recommendedJobs.take(5).map((item) {
            final job = item as Map<String, dynamic>;
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                contentPadding: const EdgeInsets.all(14),
                leading: CircleAvatar(
                  backgroundColor: MoreJobColors.brandSoft,
                  child: const Icon(Icons.work_outline,
                      color: MoreJobColors.brand),
                ),
                title: Text(
                  (job['title'] ?? 'Vị trí tuyển dụng').toString(),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${job['companyName'] ?? 'Doanh nghiệp'} • ${job['location'] ?? 'Việt Nam'}',
                ),
                trailing: const StatusPill(
                  label: 'AI Match',
                  color: MoreJobColors.green,
                ),
                onTap: () => onSelectJob(job),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildKpiTile({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: MoreJobColors.border),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: MoreJobColors.ink,
                    ),
                  ),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      color: MoreJobColors.muted,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// 2. COMPANY PROFILE SHEET / MODAL
// =============================================================================
Future<void> showCompanyProfileSheet(
  BuildContext context, {
  required MoreJobApi api,
  required dynamic companyId,
  String? fallbackCompanyName,
}) async {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _CompanyProfileSheetContent(
      api: api,
      companyId: companyId,
      fallbackCompanyName: fallbackCompanyName,
    ),
  );
}

class _CompanyProfileSheetContent extends StatefulWidget {
  final MoreJobApi api;
  final dynamic companyId;
  final String? fallbackCompanyName;

  const _CompanyProfileSheetContent({
    required this.api,
    required this.companyId,
    this.fallbackCompanyName,
  });

  @override
  State<_CompanyProfileSheetContent> createState() =>
      _CompanyProfileSheetContentState();
}

class _CompanyProfileSheetContentState
    extends State<_CompanyProfileSheetContent> {
  bool _loading = true;
  bool _following = false;
  Map<String, dynamic>? _company;
  List<dynamic> _companyJobs = [];

  @override
  void initState() {
    super.initState();
    _loadCompany();
  }

  Future<void> _loadCompany() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        widget.api
            .get('/companies/${widget.companyId}/profile')
            .catchError((_) => null),
        widget.api
            .get('/companies/${widget.companyId}/jobs')
            .catchError((_) => []),
      ]);
      if (results[0] is Map<String, dynamic>) {
        _company = results[0] as Map<String, dynamic>;
        _following = _company!['following'] == true ||
            _company!['isFollowing'] == true;
      }
      _companyJobs = MoreJobApi.pageItems(results[1]);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleFollow() async {
    try {
      if (_following) {
        await widget.api.delete('/companies/${widget.companyId}/follow');
        setState(() => _following = false);
      } else {
        await widget.api.post('/companies/${widget.companyId}/follow');
        setState(() => _following = true);
      }
    } catch (e) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Chưa cập nhật theo dõi: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = (_company?['companyName'] ??
            _company?['name'] ??
            widget.fallbackCompanyName ??
            'Doanh nghiệp đối tác')
        .toString();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.92,
      minChildSize: 0.5,
      builder: (context, scrollCtrl) {
        if (_loading) {
          return const Center(child: CircularProgressIndicator());
        }
        return ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: MoreJobColors.panel,
                  child: Text(
                    name.isNotEmpty ? name[0].toUpperCase() : 'C',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 22,
                      color: MoreJobColors.navy,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_company?['industry'] ?? 'Đa ngành'} • Quy mô: ${_company?['companySize'] ?? '100-500 nhân sự'}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: MoreJobColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        _following ? MoreJobColors.navy : MoreJobColors.brand,
                  ),
                  onPressed: _toggleFollow,
                  icon: Icon(
                    _following ? Icons.check : Icons.add,
                    size: 16,
                  ),
                  label: Text(_following ? 'Đang theo dõi' : 'Theo dõi'),
                ),
              ],
            ),
            const Divider(height: 28),
            const Text(
              'Giới thiệu doanh nghiệp',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 8),
            Text(
              (_company?['description'] ??
                      _company?['overview'] ??
                      'Doanh nghiệp đối tác tuyển dụng chính thức trên hệ sinh thái MoreJob.')
                  .toString(),
              style: const TextStyle(fontSize: 13.5, height: 1.5),
            ),
            if (_company?['website'] != null) ...[
              const SizedBox(height: 10),
              Text(
                'Website: ${_company!['website']}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: MoreJobColors.brand,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 18),
            Text(
              'Vị trí đang tuyển dụng (${_companyJobs.length})',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 8),
            if (_companyJobs.isEmpty)
              const Text(
                'Hiện chưa có thêm vị trí mở công khai.',
                style: TextStyle(color: MoreJobColors.muted),
              )
            else
              ..._companyJobs.map((j) {
                final job = j as Map<String, dynamic>;
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    title: Text(
                      (job['title'] ?? 'Vị trí tuyển dụng').toString(),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${job['location'] ?? 'Việt Nam'} • ${job['jobType'] ?? 'FULL_TIME'}',
                    ),
                  ),
                );
              }),
          ],
        );
      },
    );
  }
}

// =============================================================================
// 3. APPLICATIONS KANBAN & INTERVIEWS + WEEKLY AVAILABILITY SCHEDULE
// =============================================================================
class ApplicationsAndScheduleView extends StatefulWidget {
  final MoreJobApi api;
  final List<dynamic> applications;
  final VoidCallback onRefreshApplications;

  const ApplicationsAndScheduleView({
    super.key,
    required this.api,
    required this.applications,
    required this.onRefreshApplications,
  });

  @override
  State<ApplicationsAndScheduleView> createState() =>
      _ApplicationsAndScheduleViewState();
}

class _ApplicationsAndScheduleViewState
    extends State<ApplicationsAndScheduleView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _stageFilter = 'ALL';
  List<Map<String, String>> _availabilities = [];
  bool _loadingSchedule = false;

  String _selectedDay = '1';
  String _startTime = '09:00';
  String _endTime = '11:30';

  static const _daysOfWeek = [
    {'code': '1', 'label': 'Thứ Hai'},
    {'code': '2', 'label': 'Thứ Ba'},
    {'code': '3', 'label': 'Thứ Tư'},
    {'code': '4', 'label': 'Thứ Năm'},
    {'code': '5', 'label': 'Thứ Sáu'},
    {'code': '6', 'label': 'Thứ Bảy'},
    {'code': '7', 'label': 'Chủ Nhật'},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadAvailability();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAvailability() async {
    setState(() => _loadingSchedule = true);
    try {
      final res = await widget.api.get('/students/me/availability');
      final list = res is Map && res['availabilities'] is List
          ? res['availabilities'] as List
          : MoreJobApi.pageItems(res);
      _availabilities = list.map((item) {
        final m = item as Map;
        return {
          'dayOfWeek': (m['dayOfWeek'] ?? '1').toString(),
          'startTime': (m['startTime'] ?? '09:00').toString().substring(0,5),
          'endTime': (m['endTime'] ?? '11:30').toString().substring(0,5),
        };
      }).toList();
    } catch (e) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Không tải được lịch rảnh: $e')));
    } finally {
      if (mounted) setState(() => _loadingSchedule = false);
    }
  }

  Future<void> _saveAvailability() async {
    try {
      await widget.api.put(
        '/students/me/availability',
        body: {'availabilities': _availabilities.map((slot) => {...slot, 'dayOfWeek': int.parse(slot['dayOfWeek']!)}).toList()},
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã lưu lịch rảnh phỏng vấn hàng tuần!'),
          backgroundColor: MoreJobColors.navy,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Chưa lưu được lịch rảnh: $e'),
          backgroundColor: MoreJobColors.navy,
        ),
      );
    }
  }

  bool _matchesStage(Map<String, dynamic> app) {
    if (_stageFilter == 'ALL') return true;
    final st = (app['status'] ?? 'APPLIED').toString().toUpperCase();
    if (_stageFilter == 'APPLIED') {
      return st == 'APPLIED' || st == 'PENDING' || st == 'SUBMITTED';
    }
    if (_stageFilter == 'REVIEWING') {
      return st == 'VIEWED' || st == 'REVIEWING' || st == 'SHORTLISTED';
    }
    if (_stageFilter == 'INTERVIEW') {
      return st == 'INTERVIEW' || st == 'ACCEPTED' || st == 'HIRED' || st == 'OFFERED';
    }
    if (_stageFilter == 'CLOSED') {
      return st == 'REJECTED' || st == 'CANCELLED' || st == 'WITHDRAWN';
    }
    return true;
  }

  Future<void> _openApplicationDetail(Map<String, dynamic> app) async {
    final appId = app['id'];
    try { app=Map<String,dynamic>.from(await widget.api.get('/students/me/applications/$appId') as Map); }
    catch(e) { if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('$e'))); return; }
    List<dynamic> appInterviews = [];
    if (appId != null) {
      try {
        final res = await widget.api
            .get('/students/me/applications/$appId/interviews');
        appInterviews = MoreJobApi.pageItems(res);
      } catch (_) {}
    }
    if (!mounted) return;
    final reasonCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      (app['jobTitle'] ??
                              app['job']?['title'] ??
                              'Đơn ứng tuyển #$appId')
                          .toString(),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  StatusPill(
                    label: (app['status'] ?? 'APPLIED').toString(),
                    color: MoreJobColors.brand,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Doanh nghiệp: ${app['companyName'] ?? app['job']?['companyName'] ?? 'N/A'}',
                style: const TextStyle(color: MoreJobColors.muted),
              ),
              if ((app['coverLetter'] ?? '').toString().isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'Thư giới thiệu (Cover Letter):',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(app['coverLetter'].toString()),
              ],
              const Divider(height: 24),
              Text(
                'Lịch phỏng vấn của đơn này (${appInterviews.length})',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              if (appInterviews.isEmpty)
                const Text(
                  'Chưa có lịch phỏng vấn được ấn định cho đơn này.',
                  style: TextStyle(color: MoreJobColors.muted, fontSize: 13),
                )
              else
                ...appInterviews.map((iv) {
                  final m = iv as Map<String, dynamic>;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.videocam_outlined,
                        color: MoreJobColors.brand),
                    title: Text(
                      (m['scheduledAt'] ?? m['interviewTime'] ?? 'Lịch hẹn')
                          .toString(),
                    ),
                    subtitle: Text(
                      'Hình thức: ${m['type'] ?? m['format'] ?? 'Online'} • ${m['meetingLink'] ?? m['location'] ?? ''}',
                    ),
                  );
                }),
              if (app['status'] != 'CANCELLED' &&
                  app['status'] != 'WITHDRAWN' &&
                  appId != null) ...[
                const Divider(height: 24),
                TextField(
                  controller: reasonCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Lý do rút đơn ứng tuyển (Tùy chọn)',
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      try {
                        await widget.api.patch(
                          '/students/me/applications/$appId/cancel',
                          body: {
                            if (reasonCtrl.text.trim().isNotEmpty)
                              'reason': reasonCtrl.text.trim(),
                          },
                        );
                        widget.onRefreshApplications();
                      } catch (e) {
                        if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('$e')));
                      }
                    },
                    icon: const Icon(Icons.cancel_outlined,
                        color: MoreJobColors.danger),
                    label: const Text(
                      'Rút hồ sơ ứng tuyển',
                      style: TextStyle(color: MoreJobColors.danger),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.applications
        .where((e) => _matchesStage(e as Map<String, dynamic>))
        .toList();

    return Column(
      children: [
        Container(
          color: Colors.white,
          child: TabBar(
            controller: _tabController,
            labelColor: MoreJobColors.brand,
            unselectedLabelColor: MoreJobColors.muted,
            indicatorColor: MoreJobColors.brand,
            tabs: [
              Tab(text: 'Kanban Ứng tuyển (${widget.applications.length})'),
              const Tab(text: 'Lịch phỏng vấn & Khung giờ rảnh'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              // Tab 1: Kanban Applications
              Column(
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Row(
                      children: [
                        _buildStageChip('ALL', 'Tất cả'),
                        _buildStageChip('APPLIED', 'Đã nộp'),
                        _buildStageChip('REVIEWING', 'NTD đang xem'),
                        _buildStageChip('INTERVIEW', 'Phỏng vấn / Offer'),
                        _buildStageChip('CLOSED', 'Đã đóng / Rút'),
                      ],
                    ),
                  ),
                  Expanded(
                    child: filtered.isEmpty
                        ? const Center(
                            child: Text('Không có đơn ứng tuyển ở trạng thái này.'),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final app =
                                  filtered[index] as Map<String, dynamic>;
                              final status =
                                  (app['status'] ?? 'APPLIED').toString();
                              return Card(
                                margin: const EdgeInsets.only(bottom: 12),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.all(14),
                                  leading: const CircleAvatar(
                                    backgroundColor: MoreJobColors.panel,
                                    child: Icon(Icons.assignment_turned_in,
                                        color: MoreJobColors.navy),
                                  ),
                                  title: Text(
                                    (app['jobTitle'] ??
                                            app['job']?['title'] ??
                                            'Đơn #${app['id']}')
                                        .toString(),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700),
                                  ),
                                  subtitle: Text(
                                    '${app['companyName'] ?? app['job']?['companyName'] ?? 'Doanh nghiệp'} • Nộp: ${app['appliedAt'] ?? app['createdAt'] ?? 'Mới nộp'}',
                                  ),
                                  trailing: StatusPill(
                                    label: status,
                                    color: status == 'CANCELLED' ||
                                            status == 'REJECTED'
                                        ? MoreJobColors.danger
                                        : MoreJobColors.brand,
                                  ),
                                  onTap: () => _openApplicationDetail(app),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
              // Tab 2: Weekly Availability Schedule
              _loadingSchedule
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Đăng ký khung giờ rảnh phỏng vấn hàng tuần',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Nhà tuyển dụng sẽ dựa trên lịch rảnh này để đặt lịch phỏng vấn phù hợp với lịch học của bạn.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: MoreJobColors.muted,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                DropdownButtonFormField<String>(
                                  initialValue: _selectedDay,
                                  decoration: const InputDecoration(
                                    labelText: 'Thứ trong tuần',
                                  ),
                                  items: _daysOfWeek
                                      .map(
                                        (d) => DropdownMenuItem(
                                          value: d['code'],
                                          child: Text(d['label']!),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (v) => setState(
                                      () => _selectedDay = v ?? '1'),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: DropdownButtonFormField<String>(
                                        initialValue: _startTime,
                                        decoration: const InputDecoration(
                                            labelText: 'Từ giờ'),
                                        items: const [
                                          DropdownMenuItem(
                                              value: '08:00',
                                              child: Text('08:00')),
                                          DropdownMenuItem(
                                              value: '09:00',
                                              child: Text('09:00')),
                                          DropdownMenuItem(
                                              value: '13:30',
                                              child: Text('13:30')),
                                          DropdownMenuItem(
                                              value: '14:00',
                                              child: Text('14:00')),
                                          DropdownMenuItem(
                                              value: '18:30',
                                              child: Text('18:30')),
                                        ],
                                        onChanged: (v) => setState(
                                            () => _startTime = v ?? '09:00'),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: DropdownButtonFormField<String>(
                                        initialValue: _endTime,
                                        decoration: const InputDecoration(
                                            labelText: 'Đến giờ'),
                                        items: const [
                                          DropdownMenuItem(
                                              value: '11:30',
                                              child: Text('11:30')),
                                          DropdownMenuItem(
                                              value: '12:00',
                                              child: Text('12:00')),
                                          DropdownMenuItem(
                                              value: '17:00',
                                              child: Text('17:00')),
                                          DropdownMenuItem(
                                              value: '18:00',
                                              child: Text('18:00')),
                                          DropdownMenuItem(
                                              value: '21:00',
                                              child: Text('21:00')),
                                        ],
                                        onChanged: (v) => setState(
                                            () => _endTime = v ?? '11:30'),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    OutlinedButton.icon(
                                      onPressed: () {
                                        if(_startTime.compareTo(_endTime)>=0) {
                                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Giờ kết thúc phải sau giờ bắt đầu.'))); return;
                                        }
                                        if(_availabilities.any((slot)=>slot['dayOfWeek']==_selectedDay && _startTime.compareTo(slot['endTime']!)<0 && _endTime.compareTo(slot['startTime']!)>0)) {
                                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Khung giờ bị trùng với lịch đã thêm.'))); return;
                                        }
                                        setState(() {
                                          _availabilities.add({
                                            'dayOfWeek': _selectedDay,
                                            'startTime': _startTime,
                                            'endTime': _endTime,
                                          });
                                        });
                                      },
                                      icon: const Icon(Icons.add, size: 16),
                                      label: const Text('Thêm ca rảnh'),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        onPressed: _saveAvailability,
                                        icon: const Icon(Icons.save, size: 16),
                                        label: const Text('Lưu lịch rảnh'),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        ..._availabilities.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final slot = entry.value;
                          final dayLabel = _daysOfWeek.firstWhere(
                            (d) => d['code'] == slot['dayOfWeek'],
                            orElse: () => {'label': slot['dayOfWeek'] ?? ''},
                          )['label'];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: const Icon(Icons.access_time_filled,
                                  color: MoreJobColors.brand),
                              title: Text(
                                '$dayLabel: ${slot['startTime']} - ${slot['endTime']}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700),
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline,
                                    color: MoreJobColors.danger),
                                onPressed: () {
                                  setState(() => _availabilities.removeAt(idx));
                                },
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStageChip(String code, String label) {
    final selected = _stageFilter == code;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        selectedColor: MoreJobColors.brandSoft,
        labelStyle: TextStyle(
          fontWeight: FontWeight.w700,
          color: selected ? MoreJobColors.brandStrong : MoreJobColors.ink,
        ),
        onSelected: (_) => setState(() => _stageFilter = code),
      ),
    );
  }
}

// =============================================================================
// 4. MESSAGES / CONVERSATIONS VIEW (WITH QUICK REPLIES & ATTACHMENTS)
// =============================================================================
// =============================================================================
// 5. STUDENT PROFILE + AVATAR UPLOAD + SKILLS + 4-STEP ONBOARDING WIZARD
// =============================================================================
class StudentProfileEnhancedView extends StatefulWidget {
  final MoreJobApi api;
  final Map<String, dynamic>? initialProfile;
  final VoidCallback onProfileUpdated;
  final VoidCallback? onNavigateJobs;
  final VoidCallback? onNavigateCvStudio;
  final VoidCallback? onNavigateAiInterview;

  const StudentProfileEnhancedView({
    super.key,
    required this.api,
    this.initialProfile,
    required this.onProfileUpdated,
    this.onNavigateJobs,
    this.onNavigateCvStudio,
    this.onNavigateAiInterview,
  });

  @override
  State<StudentProfileEnhancedView> createState() =>
      _StudentProfileEnhancedViewState();
}

class _StudentProfileEnhancedViewState
    extends State<StudentProfileEnhancedView> {
  bool _busy = false;

  // Web parity Candidate Profile fields (/student-profiles/me)
  late TextEditingController _desiredPositionCtrl;
  late TextEditingController _desiredIndustryCtrl;
  late TextEditingController _cityCtrl;
  late TextEditingController _preferredDistrictCtrl;
  late TextEditingController _employmentTypeCtrl;
  late TextEditingController _priorityCriteriaCtrl;
  late TextEditingController _expectedSalaryCtrl;
  late TextEditingController _skillsTextCtrl;
  late TextEditingController _workExpCtrl;

  // Personal info & student legacy fields (/students/me)
  late TextEditingController _fullNameCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _uniCtrl;
  late TextEditingController _majorCtrl;
  late TextEditingController _bioCtrl;
  late TextEditingController _gpaCtrl;
  late TextEditingController _gradYearCtrl;
  late TextEditingController _linkedinCtrl;
  late TextEditingController _githubCtrl;
  late TextEditingController _portfolioCtrl;
  late TextEditingController _locationsCtrl;
  bool _openToWork = true;
  String? _avatarUrl;

  List<Map<String, String>> _skills = [];
  final _newSkillCtrl = TextEditingController();
  String _newSkillLevel = 'ADVANCED';

  @override
  void initState() {
    super.initState();
    final p = widget.initialProfile ?? {};

    _desiredPositionCtrl = TextEditingController(
      text: (p['desiredPosition'] ?? p['major'] ?? '').toString(),
    );
    _desiredIndustryCtrl = TextEditingController(
      text: (p['desiredIndustry'] ?? '').toString(),
    );
    _cityCtrl = TextEditingController(
      text: (p['city'] ?? p['preferredLocations'] ?? 'Hồ Chí Minh').toString(),
    );
    _preferredDistrictCtrl = TextEditingController(
      text: (p['preferredDistrict'] ?? '').toString(),
    );
    _employmentTypeCtrl = TextEditingController(
      text: (p['employmentType'] ?? 'Full-time').toString(),
    );
    _priorityCriteriaCtrl = TextEditingController(
      text: (p['priorityCriteria'] ?? '').toString(),
    );
    _expectedSalaryCtrl = TextEditingController(
      text: (p['expectedSalary'] != null) ? p['expectedSalary'].toString() : '',
    );
    _skillsTextCtrl = TextEditingController(
      text: (p['skillsText'] ?? '').toString(),
    );
    _workExpCtrl = TextEditingController(
      text: (p['workExperienceSummary'] ?? p['bio'] ?? '').toString(),
    );

    _fullNameCtrl =
        TextEditingController(text: (p['fullName'] ?? '').toString());
    _phoneCtrl = TextEditingController(text: (p['phone'] ?? '').toString());
    _uniCtrl = TextEditingController(text: (p['university'] ?? '').toString());
    _majorCtrl = TextEditingController(text: (p['major'] ?? '').toString());
    _bioCtrl = TextEditingController(text: (p['bio'] ?? '').toString());
    _gpaCtrl = TextEditingController(text: (p['gpa'] ?? '').toString());
    _gradYearCtrl =
        TextEditingController(text: (p['academicYear'] ?? '').toString());
    _linkedinCtrl =
        TextEditingController(text: (p['linkedinUrl'] ?? (p['socialLinks']?.toString().split('\n').first ?? '')).toString());
    _githubCtrl =
        TextEditingController(text: (p['githubUrl'] ?? ((p['socialLinks']?.toString().split('\n').length ?? 0)>1 ? p['socialLinks'].toString().split('\n')[1] : '')).toString());
    _portfolioCtrl =
        TextEditingController(text: (p['portfolioUrl'] ?? '').toString());
    _locationsCtrl =
        TextEditingController(text: (p['preferredLocations'] ?? '').toString());
    _openToWork = p['availableForWork'] != false;
    _avatarUrl = p['avatarUrl']?.toString();

    _loadStudentProfile();
    _loadSkills();
  }

  @override
  void dispose() {
    _desiredPositionCtrl.dispose();
    _desiredIndustryCtrl.dispose();
    _cityCtrl.dispose();
    _preferredDistrictCtrl.dispose();
    _employmentTypeCtrl.dispose();
    _priorityCriteriaCtrl.dispose();
    _expectedSalaryCtrl.dispose();
    _skillsTextCtrl.dispose();
    _workExpCtrl.dispose();

    _fullNameCtrl.dispose();
    _phoneCtrl.dispose();
    _uniCtrl.dispose();
    _majorCtrl.dispose();
    _bioCtrl.dispose();
    _gpaCtrl.dispose();
    _gradYearCtrl.dispose();
    _linkedinCtrl.dispose();
    _githubCtrl.dispose();
    _portfolioCtrl.dispose();
    _locationsCtrl.dispose();
    _newSkillCtrl.dispose();
    super.dispose();
  }

  int get _completedChecksCount {
    int count = 0;
    if (_desiredPositionCtrl.text.trim().isNotEmpty) count++;
    if (_desiredIndustryCtrl.text.trim().isNotEmpty) count++;
    if (_cityCtrl.text.trim().isNotEmpty) count++;
    if (_preferredDistrictCtrl.text.trim().isNotEmpty) count++;
    if (_employmentTypeCtrl.text.trim().isNotEmpty) count++;
    if (_skillsTextCtrl.text.trim().isNotEmpty) count++;
    if (_workExpCtrl.text.trim().isNotEmpty) count++;
    return count;
  }

  int get _profileProgressPercentage {
    return (_completedChecksCount * 100 ~/ 7).clamp(0, 100);
  }

  Future<void> _loadStudentProfile() async {
    try {
      final res = await widget.api.get('/student-profiles/me');
      if (res is Map<String, dynamic> && mounted) {
        setState(() {
          if (_desiredPositionCtrl.text.isEmpty && res['desiredPosition'] != null) {
            _desiredPositionCtrl.text = res['desiredPosition'].toString();
          }
          if (_desiredIndustryCtrl.text.isEmpty && res['desiredIndustry'] != null) {
            _desiredIndustryCtrl.text = res['desiredIndustry'].toString();
          }
          if (_cityCtrl.text.isEmpty && res['city'] != null) {
            _cityCtrl.text = res['city'].toString();
          }
          if (_preferredDistrictCtrl.text.isEmpty && res['preferredDistrict'] != null) {
            _preferredDistrictCtrl.text = res['preferredDistrict'].toString();
          }
          if (_employmentTypeCtrl.text.isEmpty && res['employmentType'] != null) {
            _employmentTypeCtrl.text = res['employmentType'].toString();
          }
          if (_priorityCriteriaCtrl.text.isEmpty && res['priorityCriteria'] != null) {
            _priorityCriteriaCtrl.text = res['priorityCriteria'].toString();
          }
          if (_expectedSalaryCtrl.text.isEmpty && res['expectedSalary'] != null) {
            _expectedSalaryCtrl.text = res['expectedSalary'].toString();
          }
          if (_skillsTextCtrl.text.isEmpty && res['skillsText'] != null) {
            _skillsTextCtrl.text = res['skillsText'].toString();
          }
          if (_workExpCtrl.text.isEmpty && res['workExperienceSummary'] != null) {
            _workExpCtrl.text = res['workExperienceSummary'].toString();
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _loadSkills() async {
    try {
      final res = await widget.api.get('/students/me/skills');
      final items = res is Map && res['skills'] is List
          ? res['skills'] as List
          : MoreJobApi.pageItems(res);
      if (mounted) {
        setState(() {
          _skills = items.map((s) {
            if (s is Map) {
              return {
                'name': (s['name'] ?? s['skillName'] ?? '').toString(),
                'level':
                    (s['level'] ?? s['proficiency'] ?? 'ADVANCED').toString(),
              };
            }
            return {'name': s.toString(), 'level': 'ADVANCED'};
          }).toList();
        });
      }
    } catch (_) {}
  }

  Future<void> _uploadAvatar() async {
    final file = await FilePicker.pickFile(
      type: FileType.image,
    );
    if (file == null) return;

    setState(() => _busy = true);
    try {
      final uploadedUrl = await widget.api.uploadAvatar(file);
      setState(() {
        _avatarUrl = uploadedUrl;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã tải ảnh đại diện mới!')),
        );
      }
      widget.onProfileUpdated();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi tải ảnh: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveProfileAndSkills() async {
    setState(() => _busy = true);
    try {
      await widget.api.patch('/student-profiles/me', body:{
            'desiredPosition': _desiredPositionCtrl.text.trim(),
            'desiredIndustry': _desiredIndustryCtrl.text.trim(),
            'city': _cityCtrl.text.trim(),
            'preferredDistrict': _preferredDistrictCtrl.text.trim(),
            'employmentType': _employmentTypeCtrl.text.trim(),
            'priorityCriteria': _priorityCriteriaCtrl.text.trim(),
            if (int.tryParse(_expectedSalaryCtrl.text.trim()) != null)
              'expectedSalary': int.parse(_expectedSalaryCtrl.text.trim()),
            'skillsText': _skillsTextCtrl.text.trim(),
            'workExperienceSummary': _workExpCtrl.text.trim(),
          'phone': _phoneCtrl.text.trim(),
          'university': _uniCtrl.text.trim(),
          'major': _majorCtrl.text.trim(),
          'bio': _bioCtrl.text.trim(),
          if (double.tryParse(_gpaCtrl.text.trim()) != null)
            'gpa': double.parse(_gpaCtrl.text.trim()),
          if (int.tryParse(_gradYearCtrl.text.trim()) != null)
            'academicYear': int.parse(_gradYearCtrl.text.trim()),
          'socialLinks':[_linkedinCtrl.text.trim(),_githubCtrl.text.trim()].where((v)=>v.isNotEmpty).join('\n'),
          'portfolioUrl': _portfolioCtrl.text.trim(),
                    'availableForWork': _openToWork,
          if (_avatarUrl != null) 'avatarUrl': _avatarUrl,
      });

      // 3. Sync /students/me/skills
        await widget.api.put(
          '/students/me/skills',
          body: {'skills': _skills.map((s)=>s['name']).where((s)=>s!=null && s.isNotEmpty).toList()},
        );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã cập nhật Hồ sơ & Kỹ năng thành công!'),
            backgroundColor: MoreJobColors.navy,
          ),
        );
      }
      widget.onProfileUpdated();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi lưu hồ sơ: $e'),
            backgroundColor: MoreJobColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openOnboardingWizard() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _OnboardingWizardSheet(
        api: widget.api,
        initialMajor: _majorCtrl.text,
        initialUni: _uniCtrl.text,
        initialLocations: _locationsCtrl.text,
        onCompleted: () {
          widget.onProfileUpdated();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final progress = _profileProgressPercentage;
    final name = _fullNameCtrl.text.isEmpty
        ? 'Ứng viên MoreJob'
        : _fullNameCtrl.text;
    final targetPosition = _desiredPositionCtrl.text.trim().isEmpty
        ? 'Thêm vị trí bạn muốn theo đuổi'
        : _desiredPositionCtrl.text.trim();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Page Title & Header
        const Text(
          'KHÔNG GIAN CỦA BẠN',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
            color: MoreJobColors.brand,
          ),
        ),
        const SizedBox(height: 2),
        const Text(
          'Hồ sơ cá nhân',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: MoreJobColors.ink,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Kể câu chuyện của bạn. Định hình cơ hội tiếp theo.',
          style: TextStyle(fontSize: 13, color: MoreJobColors.muted),
        ),
        const SizedBox(height: 14),

        // Hero Card matching CandidateProfileHero
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: MoreJobColors.cardBorder),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0C0F3560),
                blurRadius: 14,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top decorative banner
              Container(
                height: 90,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF0F172A), Color(0xFF1E3A5F), Color(0xFF4C1D95)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(21)),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.stars_rounded, color: Colors.white, size: 14),
                          SizedBox(width: 4),
                          Text(
                            'Chương tiếp theo của bạn',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Text(
                      'Mỗi kỹ năng mở ra một khả năng.',
                      style: TextStyle(color: Colors.white70, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        GestureDetector(
                          onTap: _busy ? null : _uploadAvatar,
                          child: CircleAvatar(
                            radius: 34,
                            backgroundColor: MoreJobColors.brandSoft,
                            backgroundImage: _avatarUrl != null
                                ? NetworkImage(_avatarUrl!)
                                : null,
                            child: _avatarUrl == null
                                ? const Icon(
                                    Icons.camera_alt_outlined,
                                    color: MoreJobColors.brand,
                                    size: 28,
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 19,
                                  color: MoreJobColors.ink,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                targetPosition,
                                style: const TextStyle(
                                  color: MoreJobColors.brand,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      children: [
                        if (_cityCtrl.text.trim().isNotEmpty)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.location_on_outlined, size: 14, color: MoreJobColors.muted),
                              const SizedBox(width: 4),
                              Text(_cityCtrl.text.trim(), style: const TextStyle(fontSize: 12, color: MoreJobColors.muted)),
                            ],
                          ),
                        if (_uniCtrl.text.trim().isNotEmpty)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.school_outlined, size: 14, color: MoreJobColors.muted),
                              const SizedBox(width: 4),
                              Text(_uniCtrl.text.trim(), style: const TextStyle(fontSize: 12, color: MoreJobColors.muted)),
                            ],
                          ),
                      ],
                    ),
                    const Divider(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Switch(
                              value: _openToWork,
                              activeThumbColor: MoreJobColors.green,
                              onChanged: (v) => setState(() => _openToWork = v),
                            ),
                            const Text(
                              'Open To Work',
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            side: const BorderSide(color: MoreJobColors.brand),
                            foregroundColor: MoreJobColors.brand,
                          ),
                          onPressed: _openOnboardingWizard,
                          icon: const Icon(Icons.auto_fix_high, size: 14),
                          label: const Text('Onboarding 4 bước', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Candidate Profile Summary & Progress Card matching CandidateProfileSummary
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: MoreJobColors.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Tiến độ hoàn thiện hồ sơ',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: MoreJobColors.ink),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: MoreJobColors.brandSoft,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '$progress%',
                      style: const TextStyle(
                        color: MoreJobColors.brand,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Đã điền $_completedChecksCount/7 mục gợi ý. Tiến độ này giúp hồ sơ bạn nổi bật hơn trong kết quả matching.',
                style: const TextStyle(fontSize: 12, color: MoreJobColors.muted),
              ),
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: (progress / 100).clamp(0.0, 1.0),
                minHeight: 8,
                borderRadius: BorderRadius.circular(99),
                backgroundColor: const Color(0xFFF1F5F9),
                color: MoreJobColors.brand,
              ),
              const SizedBox(height: 14),
              // Checklist
              _buildProgressCheckItem('Vị trí muốn tìm', _desiredPositionCtrl.text.trim().isNotEmpty),
              _buildProgressCheckItem('Lĩnh vực mong muốn', _desiredIndustryCtrl.text.trim().isNotEmpty),
              _buildProgressCheckItem('Thành phố muốn làm việc', _cityCtrl.text.trim().isNotEmpty),
              _buildProgressCheckItem('Khu vực ưu tiên', _preferredDistrictCtrl.text.trim().isNotEmpty),
              _buildProgressCheckItem('Hình thức làm việc', _employmentTypeCtrl.text.trim().isNotEmpty),
              _buildProgressCheckItem('Kỹ năng hiện có', _skillsTextCtrl.text.trim().isNotEmpty),
              _buildProgressCheckItem('Kinh nghiệm & dự án', _workExpCtrl.text.trim().isNotEmpty),
              const Divider(height: 22),
              const Text(
                'Tiếp tục hành trình của bạn:',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: MoreJobColors.ink),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        side: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      onPressed: widget.onNavigateCvStudio,
                      child: const Text('CV Studio', style: TextStyle(fontSize: 11.5, color: MoreJobColors.ink)),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        side: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      onPressed: widget.onNavigateJobs,
                      child: const Text('Tìm việc', style: TextStyle(fontSize: 11.5, color: MoreJobColors.ink)),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        side: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      onPressed: widget.onNavigateAiInterview,
                      child: const Text('Phỏng vấn AI', style: TextStyle(fontSize: 11.5, color: MoreJobColors.ink)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Form Section 1: Định hướng nghề nghiệp
        _buildFormSection(
          title: 'Định hướng nghề nghiệp',
          subtitle: 'Bạn muốn làm gì và ở đâu? Bắt đầu từ điều mình quan tâm.',
          icon: Icons.track_changes_rounded,
          children: [
            TextField(
              controller: _desiredPositionCtrl,
              decoration: const InputDecoration(
                labelText: 'Vị trí muốn tìm',
                hintText: 'Ví dụ: Thiết kế thời trang, Frontend Developer...',
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _desiredIndustryCtrl,
              decoration: const InputDecoration(
                labelText: 'Lĩnh vực mong muốn',
                hintText: 'Thời trang, công nghệ thông tin, kinh doanh...',
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _cityCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Thành phố làm việc',
                      hintText: 'Hồ Chí Minh, Hà Nội...',
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _preferredDistrictCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Khu vực / Quận ưu tiên',
                      hintText: 'Thủ Đức, Quận 1...',
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Form Section 2: Thế mạnh của bạn
        _buildFormSection(
          title: 'Thế mạnh của bạn',
          subtitle: 'Kỹ năng, dự án và trải nghiệm làm nên dấu ấn riêng của bạn.',
          icon: Icons.stars_rounded,
          children: [
            TextField(
              controller: _skillsTextCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Kỹ năng hiện có',
                hintText: 'Chuyên môn, công cụ, ngoại ngữ... phân cách bằng dấu phẩy',
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _workExpCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Kinh nghiệm thực tế & dự án',
                hintText: 'Chia sẻ công việc, đồ án hoặc dự án: bạn đã làm gì và kết quả ra sao?',
              ),
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Form Section 3: Công việc theo cách của bạn
        _buildFormSection(
          title: 'Công việc theo cách của bạn',
          subtitle: 'Thêm mong muốn để có cơ sở đối chiếu với cơ hội tuyển dụng.',
          icon: Icons.business_center_outlined,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _employmentTypeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Hình thức làm việc',
                      hintText: 'Full-time, Part-time, Remote...',
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _expectedSalaryCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Mức lương (VNĐ/tháng)',
                      hintText: '10000000',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _priorityCriteriaCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Điều bạn ưu tiên',
                hintText: 'Môi trường học hỏi, lộ trình thăng tiến, giờ giấc linh hoạt...',
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Form Section 4: Thông tin cá nhân & Học vấn
        _buildFormSection(
          title: 'Thông tin cá nhân & Học vấn',
          subtitle: 'Thông tin liên hệ và quá trình đào tạo.',
          icon: Icons.school_outlined,
          children: [
            TextField(
              controller: _fullNameCtrl, readOnly:true,
              decoration: const InputDecoration(labelText: 'Họ và tên tài khoản'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _phoneCtrl,
              decoration: const InputDecoration(labelText: 'Số điện thoại'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _uniCtrl,
              decoration: const InputDecoration(labelText: 'Trường Đại học / Cao đẳng'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _majorCtrl,
              decoration: const InputDecoration(labelText: 'Chuyên ngành'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _gpaCtrl,
                    decoration: const InputDecoration(labelText: 'GPA (Hệ 4.0)'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _gradYearCtrl,
                    decoration: const InputDecoration(labelText: 'Niên khóa'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _linkedinCtrl,
              decoration: const InputDecoration(labelText: 'LinkedIn URL'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _githubCtrl,
              decoration: const InputDecoration(labelText: 'GitHub URL'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _portfolioCtrl,
              decoration: const InputDecoration(labelText: 'Portfolio URL'),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Form Section 5: Thẻ kỹ năng chuyên môn (/students/me/skills)
        _buildFormSection(
          title: 'Kỹ năng chuyên môn',
          subtitle: 'Khai báo các kỹ năng và mức độ thành thạo để AI đối chiếu JD.',
          icon: Icons.military_tech_outlined,
          children: [
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _newSkillCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Thêm kỹ năng (VD: Flutter, Spring Boot)',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _newSkillLevel, isExpanded:true,
                    decoration: const InputDecoration(labelText: 'Mức độ'),
                    items: const [
                      DropdownMenuItem(value: 'BEGINNER', child: Text('Cơ bản')),
                      DropdownMenuItem(value: 'INTERMEDIATE', child: Text('Khá')),
                      DropdownMenuItem(value: 'ADVANCED', child: Text('Thành thạo')),
                    ],
                    onChanged: (v) =>
                        setState(() => _newSkillLevel = v ?? 'ADVANCED'),
                  ),
                ),
                IconButton(
                  onPressed: () {
                    final name = _newSkillCtrl.text.trim();
                    if (name.isEmpty) return;
                    setState(() {
                      _skills.add({'name': name, 'level': _newSkillLevel});
                      _newSkillCtrl.clear();
                    });
                  },
                  icon: const Icon(Icons.add_circle, color: MoreJobColors.brand),
                ),
              ],
            ),
            if (_skills.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _skills.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final s = entry.value;
                  return Chip(
                    label: Text('${s['name']} (${s['level']})'),
                    onDeleted: () => setState(() => _skills.removeAt(idx)),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
        const SizedBox(height: 16),

        // Save Button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: _busy ? null : _saveProfileAndSkills,
            icon: const Icon(Icons.save_outlined),
            label: Text(
              _busy ? 'Đang lưu hồ sơ...' : 'Lưu toàn bộ Hồ sơ & Kỹ năng',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Candidate Profile Tools matching web CandidateProfileTools
        _buildCandidateProfileTools(context),
        const SizedBox(height: 30),
      ],
    );
  }

  Widget _buildProgressCheckItem(String label, bool completed) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(
            completed ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 16,
            color: completed ? MoreJobColors.green : const Color(0xFFCBD5E1),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: completed ? FontWeight.w700 : FontWeight.w500,
              color: completed ? MoreJobColors.ink : MoreJobColors.muted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormSection({
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: MoreJobColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: MoreJobColors.brandSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: MoreJobColors.brand, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: MoreJobColors.ink,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 11.5, color: MoreJobColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          ...children,
        ],
      ),
    );
  }

  Widget _buildCandidateProfileTools(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: MoreJobColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: MoreJobColors.brandSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.build_rounded, color: MoreJobColors.brand, size: 20),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'BỘ CÔNG CỤ CỦA BẠN',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                        color: MoreJobColors.brand,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Khám phá bản thân & chuẩn bị ứng tuyển',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: MoreJobColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Trắc nghiệm tính cách, tính lương và tiện ích nghề nghiệp ngay từ hồ sơ cá nhân.',
            style: TextStyle(fontSize: 12.5, color: MoreJobColors.muted),
          ),
          const SizedBox(height: 14),
          ...utilityTools.map((tool) {
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: Color(0xFFF1F5F9)),
              ),
              color: const Color(0xFFF8FAFC),
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Icon(tool.icon, color: MoreJobColors.brand, size: 20),
                ),
                title: Text(
                  tool.label,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  tool.description,
                  style: const TextStyle(fontSize: 11, color: MoreJobColors.muted),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 13, color: MoreJobColors.muted),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => UtilityDetailPage(tool: tool)),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _OnboardingWizardSheet extends StatefulWidget {
  final MoreJobApi api;
  final String initialMajor;
  final String initialUni;
  final String initialLocations;
  final VoidCallback onCompleted;

  const _OnboardingWizardSheet({
    required this.api,
    required this.initialMajor,
    required this.initialUni,
    required this.initialLocations,
    required this.onCompleted,
  });

  @override
  State<_OnboardingWizardSheet> createState() => _OnboardingWizardSheetState();
}

class _OnboardingWizardSheetState extends State<_OnboardingWizardSheet> {
  int _step = 0;
  late TextEditingController _roleCtrl;
  late TextEditingController _uniCtrl;
  late TextEditingController _locCtrl;
  String _jobType = 'FULL_TIME';
  bool _submitting = false;
  bool _termsAccepted = false;

  @override
  void initState() {
    super.initState();
    _roleCtrl = TextEditingController(
      text: widget.initialMajor.isEmpty
          ? 'Fresher Software Engineer'
          : widget.initialMajor,
    );
    _uniCtrl = TextEditingController(text: widget.initialUni);
    _locCtrl = TextEditingController(
      text: widget.initialLocations.isEmpty ? 'TP.HCM' : widget.initialLocations,
    );
  }

  @override
  void dispose() {
    _roleCtrl.dispose();
    _uniCtrl.dispose();
    _locCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitOnboarding() async {
    if(!_termsAccepted) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Vui lòng đồng ý điều khoản sử dụng.'))); return; }
    setState(() => _submitting = true);
    try {
      await widget.api.post(
        '/student-profiles/onboarding',
        body: {
          'major': _roleCtrl.text.trim(),
          'university': _uniCtrl.text.trim(),
          'city': _locCtrl.text.trim(),
          'desiredPosition': _roleCtrl.text.trim(),
          'employmentType': _jobType,
          'termsAccepted': _termsAccepted,
          'openToWork': true,
        },
      );
      widget.onCompleted();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Chưa hoàn tất thiết lập: $e')));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Thiết lập Hồ sơ Nhanh (4 Bước)',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
              ),
              StatusPill(
                label: 'Bước ${_step + 1}/4',
                color: MoreJobColors.brand,
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_step == 0)
            TextField(
              controller: _roleCtrl,
              decoration: const InputDecoration(
                labelText: 'Bước 1: Chuyên ngành / Vị trí mục tiêu của bạn',
              ),
            )
          else if (_step == 1)
            TextField(
              controller: _uniCtrl,
              decoration: const InputDecoration(
                labelText: 'Bước 2: Trường Đại học / Học viện theo học',
              ),
            )
          else if (_step == 2)
            DropdownButtonFormField<String>(
              initialValue: _jobType,
              decoration: const InputDecoration(
                labelText: 'Bước 3: Hình thức làm việc mong muốn',
              ),
              items: const [
                DropdownMenuItem(
                    value: 'FULL_TIME', child: Text('Toàn thời gian (Full-time)')),
                DropdownMenuItem(
                    value: 'INTERNSHIP', child: Text('Thực tập sinh (Internship)')),
                DropdownMenuItem(
                    value: 'PART_TIME', child: Text('Bán thời gian (Part-time)')),
              ],
              onChanged: (v) => setState(() => _jobType = v ?? 'FULL_TIME'),
            )
          else
            TextField(
              controller: _locCtrl,
              decoration: const InputDecoration(
                labelText: 'Bước 4: Thành phố làm việc ưu tiên',
              ),
            ),
          if(_step==3) CheckboxListTile(value:_termsAccepted,onChanged:(v)=>setState(()=>_termsAccepted=v??false),title:const Text('Tôi đồng ý điều khoản sử dụng và xử lý dữ liệu hồ sơ.')),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (_step > 0)
                OutlinedButton(
                  onPressed: () => setState(() => _step--),
                  child: const Text('Quay lại'),
                )
              else
                const SizedBox.shrink(),
              ElevatedButton(
                onPressed: _submitting
                    ? null
                    : () {
                        if (_step < 3) {
                          setState(() => _step++);
                        } else {
                          _submitOnboarding();
                        }
                      },
                child: Text(_step < 3 ? 'Tiếp theo' : 'Hoàn tất Onboarding'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
