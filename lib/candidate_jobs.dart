import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api.dart';
import 'billing_pages.dart';
import 'career_guide.dart';
import 'theme.dart';

Uri? candidateWebUri(dynamic value) {
  final uri = Uri.tryParse(value?.toString().trim() ?? '');
  return uri != null && ['http', 'https'].contains(uri.scheme) && uri.host.isNotEmpty
      ? uri : null;
}

Future<void> openCandidateLink(BuildContext context, dynamic value) async {
  final uri = candidateWebUri(value);
  try {
    if (uri == null || !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw const ApiException('Không mở được liên kết. Vui lòng thử lại.', 400);
    }
  } catch (error) {
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$error')));
  }
}

bool recruitmentExpired(Map<String, dynamic> job) {
  final date = DateTime.tryParse('${job['validThrough'] ?? ''}');
  return date != null && !date.isAfter(DateTime.now());
}

class RecruitmentCard extends StatelessWidget {
  const RecruitmentCard({super.key, required this.job});
  final Map<String, dynamic> job;

  @override
  Widget build(BuildContext context) {
    final source = candidateWebUri(job['sourceUrl']);
    final employer = candidateWebUri(job['employerApplyUrl']);
    final expired = recruitmentExpired(job);
    final identity = job['companyIdentity'];
    return Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${job['companyName'] ?? ''}', style: const TextStyle(color: MoreJobColors.brand, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text('${job['title'] ?? ''}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Text([job['location'], job['employmentType'], job['salaryText']].where((v) => v != null && '$v'.isNotEmpty).join(' · ')),
        if (job['matchingScore'] != null) ...[
          const SizedBox(height: 8),
          StatusPill(label: 'Khớp ${job['matchingScore']}%', color: MoreJobColors.green),
          if (job['evidenceCoverage'] != null) Text('Độ phủ dữ liệu: ${job['evidenceCoverage']}%'),
          for (final reason in (job['matchReasons'] as List? ?? [])) Padding(padding: const EdgeInsets.only(top: 6), child: Text('• $reason')),
        ],
        ExpansionTile(tilePadding: EdgeInsets.zero, title: const Text('Yêu cầu và thông tin tuyển dụng'), children: [
          Align(alignment: Alignment.centerLeft, child: SelectableText('${job['description'] ?? ''}')),
          for (final item in (job['requirements'] is List ? job['requirements'] as List : []))
            if (item is Map) ListTile(contentPadding: EdgeInsets.zero, title: Text('${item['label'] ?? ''}'), subtitle: Text('${item['text'] ?? ''}')),
          if (job['requiredSkills'] != null) ListTile(title: const Text('Kỹ năng'), subtitle: Text('${job['requiredSkills']}')),
          if (job['workHours'] != null) ListTile(title: const Text('Giờ làm'), subtitle: Text('${job['workHours']}')),
          if (job['contactEmail'] != null) ListTile(title: const Text('Email liên hệ'), subtitle: SelectableText('${job['contactEmail']}')),
          if (job['contactPhone'] != null) ListTile(title: const Text('Điện thoại'), subtitle: SelectableText('${job['contactPhone']}')),
          if (identity is Map) ListTile(title: Text('${identity['registeredName'] ?? ''}'), subtitle: Text('MST: ${identity['taxCode'] ?? ''}\n${identity['headquarters'] ?? ''}')),
          if (job['collectedAt'] != null) Text('Ngày thu thập: ${job['collectedAt']}'),
          if (job['validThrough'] != null) Text('Hạn tuyển: ${job['validThrough']}'),
          if (source != null) TextButton(onPressed: () => openCandidateLink(context, source), child: const Text('Đối chiếu tin gốc ↗')),
          if (candidateWebUri(job['companyWebsite']) != null) TextButton(onPressed: () => openCandidateLink(context, job['companyWebsite']), child: const Text('Website doanh nghiệp ↗')),
        ]),
        if (expired) const Text('Tin đã hết hạn.', style: TextStyle(color: MoreJobColors.danger))
        else if (employer != null || source != null) FilledButton.icon(
          onPressed: () => openCandidateLink(context, employer ?? source),
          icon: const Icon(Icons.open_in_new, size: 18),
          label: Text(employer != null ? 'Ứng tuyển trên website doanh nghiệp' : 'Xem tin gốc và cách ứng tuyển'),
        ),
      ],
    )));
  }
}

class CandidateJobsPage extends StatefulWidget {
  const CandidateJobsPage({super.key, required this.api, this.authenticated = true, this.onCreateCv, this.onInterview});
  final MoreJobApi api;
  final bool authenticated;
  final VoidCallback? onCreateCv;
  final ValueChanged<String>? onInterview;
  @override
  State<CandidateJobsPage> createState() => _CandidateJobsPageState();
}

class _CandidateJobsPageState extends State<CandidateJobsPage> {
  final _keyword = TextEditingController();
  final _scroll = ScrollController();
  final _location = TextEditingController();
  List<Map<String, dynamic>> _jobs = [], _cvs = [];
  Map<String, dynamic>? _batch;
  int _page = 0, _totalPages = 0, _total = 0;
  int? _cvId;
  bool _loading = true, _matching = false;
  String? _error, _cvError;
  int _loadVersion = 0;

  @override
  void initState() { super.initState(); _load(); if (widget.authenticated) _loadCvs(); }
  @override
  void dispose() { _scroll.dispose(); _keyword.dispose(); _location.dispose(); super.dispose(); }

  Future<void> _loadCvs() async {
    try {
      final data = await widget.api.get('/students/me/cvs', query: {'page':'0', 'size':'50'});
      if (!mounted) return;
      setState(() {
        _cvs = pageItems(data).where((cv) => cv['status'] == 'ACTIVE').toList();
        _cvId = _cvs.isEmpty ? null : (_cvs.first['id'] as num).toInt();
        _cvError = null;
      });
    } catch (e) { if (mounted) setState(() => _cvError = '$e'); }
  }

  Future<void> _load({int page = 0}) async {
    final version = ++_loadVersion;
    setState(() { _loading = true; _error = null; });
    try {
      final data = await widget.api.get('/recruitment-listings', authenticated: false, query: {
        'keyword': _keyword.text.trim(), 'location': _location.text.trim(), 'page':'$page', 'size':'12',
      });
      if (!mounted || version != _loadVersion) return;
      setState(() {
        _jobs = pageItems(data); _page = page;
        _totalPages = data is Map ? (data['totalPages'] as num? ?? 1).toInt() : 1;
        _total = data is Map ? (data['totalElements'] as num? ?? _jobs.length).toInt() : _jobs.length;
      });
      if(_scroll.hasClients) _scroll.jumpTo(0);
    } catch(e) { if (mounted && version == _loadVersion) setState(() => _error = '$e'); }
    finally { if (mounted && version == _loadVersion) setState(() => _loading = false); }
  }

  Future<void> _match() async {
    if (_cvId == null || _matching) return;
    setState(() => _matching = true);
    try {
      final data = await widget.api.post('/students/me/matches', body: {'cvId':_cvId, 'keyword':_keyword.text.trim(), 'location':_location.text.trim()});
      if (mounted) setState(() => _batch = Map<String,dynamic>.from(data as Map));
    } catch(e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e'))); }
    finally { if (mounted) setState(() => _matching = false); }
  }

  Future<void> _checkout() async {
    final id = _batch?['id'];
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => Scaffold(appBar: AppBar(title: const Text('Mở thêm kết quả')), body: BillingPricingPage(api:widget.api, activeMatchBatchId:(id as num).toInt()))));
    if (!mounted) return;
    try {
      final data = await widget.api.get('/students/me/matches/$id');
      if (mounted) setState(() => _batch = Map<String,dynamic>.from(data as Map));
    } catch(e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e'))); }
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(onRefresh: () => _load(page:_page), child: ListView(
    controller:_scroll, padding: const EdgeInsets.all(16), physics: const AlwaysScrollableScrollPhysics(), children: [
      const Text('Khám phá công việc phù hợp', style: TextStyle(fontWeight: FontWeight.w800, fontSize:22)),
      const SizedBox(height: 12),
      TextField(controller:_keyword, maxLength:100, decoration:const InputDecoration(labelText:'Vị trí / công ty', prefixIcon:Icon(Icons.search)), onSubmitted: (_) => _load()),
      TextField(controller:_location, maxLength:100, decoration:const InputDecoration(labelText:'Khu vực'), onSubmitted: (_) => _load()),
      Wrap(spacing:8, children:[
        FilledButton(onPressed:_loading ? null : () => _load(), child:const Text('Lọc tin')),
        TextButton(onPressed:() { _keyword.clear(); _location.clear(); _load(); }, child:const Text('Bỏ lọc')),
      ]),
      SingleChildScrollView(scrollDirection:Axis.horizontal, child:Row(children:[
        for(final term in ['thiết kế thời trang','thiết kế giày','marketing','IT']) Padding(padding:const EdgeInsets.only(right:8), child:ActionChip(label:Text(term), onPressed:() { _keyword.text=term; _load(); })),
      ])),
      if(widget.authenticated) Card(child:Padding(padding:const EdgeInsets.all(16), child:Column(crossAxisAlignment:CrossAxisAlignment.stretch, children:[
        const Text('So khớp CV với tin tuyển dụng', style:TextStyle(fontWeight:FontWeight.w800)),
        if(_cvError != null) TextButton(onPressed:_loadCvs, child:Text('Tải lại CV: $_cvError')),
        if(_cvs.isEmpty) const Text('Hãy tạo hoặc tải CV trước khi so khớp.')
        else DropdownButtonFormField<int>(initialValue:_cvId, isExpanded:true, decoration:const InputDecoration(labelText:'CV dùng để so khớp'), items:_cvs.map((cv) => DropdownMenuItem(value:(cv['id'] as num).toInt(), child:Text('${cv['title']}', overflow:TextOverflow.ellipsis))).toList(), onChanged:(v)=>setState(()=>_cvId=v)),
        Wrap(spacing:8, children:[
          FilledButton(onPressed:_cvId == null || _matching ? null : _match, child:Text(_matching ? 'Đang so khớp…':'Tìm việc theo CV')),
          TextButton(onPressed:widget.onCreateCv, child:const Text('Tạo / tải CV')),
          IconButton(tooltip:'Cập nhật danh sách CV', onPressed:_loadCvs, icon:const Icon(Icons.refresh)),
        ]),
      ]))),
      if(_batch != null) ...[
        Text('${_batch!['eligibleJobs'] ?? 0} việc có đủ dữ liệu đối chiếu', style:const TextStyle(fontWeight:FontWeight.w800, fontSize:18)),
        Text('Gói hiện tại: ${_batch!['accessTier'] ?? 'FREE'}'),
        const Text('Điểm khớp là tỷ lệ đối chiếu từ CV và tin tuyển dụng, không phải xác suất trúng tuyển. Yêu cầu không được nêu không được tính là đã đáp ứng.'),
        if((_batch!['jobs'] as List? ?? []).isEmpty) const Text('Chưa đủ dữ liệu để đề xuất. Thử từ khóa khác hoặc bổ sung CV.'),
        for(final job in (_batch!['jobs'] as List? ?? [])) RecruitmentCard(job:Map<String,dynamic>.from(job as Map)),
        if(_batch!['canBuyThree'] == true || _batch!['canBuyFive'] == true) OutlinedButton(onPressed:_checkout, child:const Text('Mở thêm kết quả qua PayOS')),
      ],
      const SizedBox(height:16),
      Text('$_total cơ hội theo bộ lọc hiện tại', style:const TextStyle(fontWeight:FontWeight.w800)),
      if(_loading) const LinearProgressIndicator(),
      if(_error != null) ...[Text('Chưa tải được tin tuyển dụng: $_error'), TextButton(onPressed:()=>_load(page:_page), child:const Text('Thử lại'))]
      else if(!_loading && _jobs.isEmpty) const Padding(padding:EdgeInsets.all(20), child:Text('Chưa có tin phù hợp. Thử từ khóa khác hoặc bỏ lọc.'))
      else for(final job in _jobs) RecruitmentCard(job:job),
      if(_totalPages > 0) Row(mainAxisAlignment:MainAxisAlignment.center, children:[
        IconButton(tooltip:'Trang trước', onPressed:_loading || _page==0 ? null : ()=>_load(page:_page-1), icon:const Icon(Icons.chevron_left)),
        Text('Trang ${_page+1} / $_totalPages'),
        IconButton(tooltip:'Trang sau', onPressed:_loading || _page+1>=_totalPages ? null : ()=>_load(page:_page+1), icon:const Icon(Icons.chevron_right)),
      ]),
      const SizedBox(height:16),
      CareerGuideSection(onSearchJobs:(term) { _keyword.text=term; _load(); }, onInterview:widget.onInterview ?? (_) {}),
    ],
  ));
}
