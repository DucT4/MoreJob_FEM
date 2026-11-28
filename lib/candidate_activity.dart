import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'api.dart';
import 'candidate_jobs.dart';
import 'student_pages.dart';

Future<List<Map<String,dynamic>>> candidateInterviews(MoreJobApi api) async {
  final apps=await api.getAllPages('/students/me/applications');
  final result=<Map<String,dynamic>>[];
  // Bound concurrent requests by loading each application's schedule in order.
  for(final app in apps) {
    final rows=pageItems(await api.get('/students/me/applications/${app['id']}/interviews'));
    result.addAll(rows.map((row)=><String,dynamic>{'jobTitle':app['jobTitle'],'companyName':app['companyName'],...row}));
  }
  result.sort((a,b)=>'${a['scheduledAt'] ?? ''}'.compareTo('${b['scheduledAt'] ?? ''}'));
  return result;
}

String candidateDate(dynamic value) {
  final date=DateTime.tryParse('$value')?.toLocal();
  if(date==null) return 'Chưa có thời gian';
  String two(int v)=>v.toString().padLeft(2,'0');
  return '${two(date.day)}/${two(date.month)}/${date.year} ${two(date.hour)}:${two(date.minute)}';
}

class CandidateInterviewsPage extends StatefulWidget {
  const CandidateInterviewsPage({super.key,required this.api});
  final MoreJobApi api;
  @override
  State<CandidateInterviewsPage> createState()=>_CandidateInterviewsPageState();
}
class _CandidateInterviewsPageState extends State<CandidateInterviewsPage> {
  late Future<List<Map<String,dynamic>>> _data=candidateInterviews(widget.api);
  bool _past=false;
  Future<void> _reload() async { final pending=candidateInterviews(widget.api); setState(()=>_data=pending); await pending; }
  @override
  Widget build(BuildContext context)=>FutureBuilder(future:_data,builder:(context,snapshot){
    if(snapshot.connectionState!=ConnectionState.done) return const Center(child:CircularProgressIndicator());
    if(snapshot.hasError) return Center(child:TextButton(onPressed:_reload,child:Text('Không tải được lịch. Thử lại: ${snapshot.error}')));
    final rows=(snapshot.data??[]).where((i){
      final date=DateTime.tryParse('${i['scheduledAt']}');
      final past=i['status']=='CANCELLED' || i['status']=='COMPLETED' || (date!=null && date.isBefore(DateTime.now()));
      return _past==past;
    }).toList();
    return RefreshIndicator(onRefresh:_reload,child:ListView(physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.all(16),children:[
      const Text('Lịch phỏng vấn',style:TextStyle(fontSize:22,fontWeight:FontWeight.w800)),
      Wrap(spacing:8,children:[ChoiceChip(label:const Text('Sắp tới'),selected:!_past,onSelected:(_)=>setState(()=>_past=false)),ChoiceChip(label:const Text('Đã qua / Đã hủy'),selected:_past,onSelected:(_)=>setState(()=>_past=true))]),
      if(rows.isEmpty) const Padding(padding:EdgeInsets.all(24),child:Text('Chưa có lịch phỏng vấn trong mục này.')),
      for(final item in rows) Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('${item['jobTitle'] ?? 'Phỏng vấn'}',style:const TextStyle(fontWeight:FontWeight.w800,fontSize:18)),
        Text('${item['companyName'] ?? ''}'),Text(candidateDate(item['scheduledAt'])),
        Text('${item['durationMinutes'] ?? '—'} phút · ${item['interviewType'] ?? ''} · ${item['status'] ?? ''}'),
        if(item['location']!=null) SelectableText('Địa điểm: ${item['location']}'),
        if(item['note']!=null) SelectableText('${item['note']}'),
        if(candidateWebUri(item['meetingUrl'])!=null && !_past) FilledButton.icon(onPressed:()=>openCandidateLink(context,item['meetingUrl']),icon:const Icon(Icons.videocam),label:const Text('Tham gia phỏng vấn')),
        if(item['companyId']!=null) TextButton(onPressed:()=>showCompanyProfileSheet(context,api:widget.api,companyId:item['companyId'],fallbackCompanyName:item['companyName']?.toString()),child:const Text('Hồ sơ công ty')),
      ]))),
    ]));
  });
}

class SavedJobsPage extends StatefulWidget {
  const SavedJobsPage({super.key,required this.api,required this.onSelectJob});
  final MoreJobApi api;
  final ValueChanged<Map<String,dynamic>> onSelectJob;
  @override
  State<SavedJobsPage> createState()=>_SavedJobsPageState();
}
class _SavedJobsPageState extends State<SavedJobsPage> {
  late Future<List<Map<String,dynamic>>> _data=widget.api.getAllPages('/students/me/saved-jobs');
  bool _busy=false;
  Future<void> _reload() async { final data=widget.api.getAllPages('/students/me/saved-jobs'); setState(()=>_data=data); await data; }
  @override
  Widget build(BuildContext context)=>FutureBuilder(future:_data,builder:(context,snapshot){
    if(snapshot.connectionState!=ConnectionState.done) return const Center(child:CircularProgressIndicator());
    if(snapshot.hasError) return Center(child:TextButton(onPressed:_reload,child:Text('Tải lại việc đã lưu: ${snapshot.error}')));
    final rows=snapshot.data??[];
    return RefreshIndicator(onRefresh:_reload,child:ListView(physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.all(16),children:[
      if(rows.isEmpty) const Padding(padding:EdgeInsets.all(24),child:Text('Chưa có việc làm đã lưu.')),
      for(final item in rows) Card(child:ListTile(title:Text('${item['job']?['title'] ?? 'Việc làm #${item['jobId']}'}'),subtitle:Text('${item['job']?['companyName'] ?? ''}'),onTap:()=>widget.onSelectJob(Map<String,dynamic>.from(item['job'] as Map? ?? {'id':item['jobId']})),trailing:IconButton(tooltip:'Bỏ lưu',icon:const Icon(Icons.bookmark_remove_outlined),onPressed:_busy?null:() async {
        setState(()=>_busy=true);
        try { await widget.api.delete('/students/me/saved-jobs/${item['jobId']}'); if(mounted) await _reload(); }
        catch(e) { if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('$e'))); }
        finally { if(mounted) setState(()=>_busy=false); }
      }))),
    ]));
  });
}

class CandidateActivityPage extends StatefulWidget {
  const CandidateActivityPage({super.key,required this.api});
  final MoreJobApi api;
  @override
  State<CandidateActivityPage> createState()=>_CandidateActivityPageState();
}
class _CandidateActivityPageState extends State<CandidateActivityPage> {
  final _read=<String>{};
  List<Map<String,dynamic>> _events=[];
  bool _loading=true, _unreadOnly=false;
  String? _error;
  final _storage=const FlutterSecureStorage();
  String get _key=>'candidate_activity_read_${widget.api.user?['id'] ?? 'me'}';
  @override
  void initState(){super.initState();_load();}
  Future<void> _load() async {
    setState((){_loading=true;_error=null;});
    try {
      final read=await _storage.read(key:_key);
      final apps=await widget.api.getAllPages('/students/me/applications');
      final conversations=await widget.api.getAllPages('/conversations/me');
      final events=<Map<String,dynamic>>[
        for(final app in apps) {'key':'application_${app['id']}_${app['status']}','title':'${app['jobTitle']}','body':'${app['companyName']} · Trạng thái: ${app['status']}','date':app['updatedAt']??app['createdAt'],'type':'applications'},
        for(final c in conversations) if((c['unreadCount'] as num? ?? 0)>0) {'key':'conversation_${c['id']}_${c['lastMessageAt']}_${c['unreadCount']}','title':'Tin nhắn tuyển dụng','body':'${c['companyName'] ?? c['title'] ?? 'Hội thoại'} · ${c['unreadCount']} tin chưa đọc','date':c['lastMessageAt'],'type':'messages'},
      ];
      for(final app in apps) {
        for(final i in pageItems(await widget.api.get('/students/me/applications/${app['id']}/interviews'))) {
          events.add({'key':'interview_${i['id']}_${i['scheduledAt']}_${i['status']}','title':'Lịch phỏng vấn: ${i['jobTitle'] ?? app['jobTitle']}','body':'${i['companyName'] ?? app['companyName']} · ${candidateDate(i['scheduledAt'])} · ${i['status']}','date':i['updatedAt']??i['scheduledAt'],'type':'interviews'});
        }
      }
      events.sort((a,b)=>'${b['date']??''}'.compareTo('${a['date']??''}'));
      if(!mounted)return;
      setState((){_events=events;_read.addAll((read??'').split('\n'));});
    }catch(e){if(mounted)setState(()=>_error='$e');}
    finally{if(mounted)setState(()=>_loading=false);}
  }
  Future<void> _mark(Iterable<String> keys) async {
    final next={..._read,...keys};
    await _storage.write(key:_key,value:next.join('\n'));
    if(mounted)setState((){_read.clear();_read.addAll(next);});
  }
  @override
  Widget build(BuildContext context)=>RefreshIndicator(onRefresh:_load,child:ListView(physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.all(16),children:[
    const Text('Cập nhật tuyển dụng',style:TextStyle(fontSize:22,fontWeight:FontWeight.w800)),
    const Text('Tổng hợp từ đơn ứng tuyển, lịch phỏng vấn và hội thoại của bạn. Trạng thái đã xem được lưu trên thiết bị này.'),
    SwitchListTile(title:const Text('Chỉ hiện chưa xem'),value:_unreadOnly,onChanged:(v)=>setState(()=>_unreadOnly=v)),
    TextButton(onPressed:()=>_mark(_events.map((e)=>'${e['key']}')),child:const Text('Đánh dấu đã xem tất cả')),
    if(_loading)const LinearProgressIndicator(),
    if(_error!=null)TextButton(onPressed:_load,child:Text('Thử lại: $_error')),
    if(!_loading && _error==null && _events.isEmpty)const Text('Chưa có cập nhật tuyển dụng.'),
    for(final e in _events.where((e)=>!_unreadOnly || !_read.contains(e['key']))) Card(child:ListTile(
      leading:Icon(_read.contains(e['key'])?Icons.notifications_none:Icons.notifications_active),
      title:Text('${e['title']}'),subtitle:Text('${e['body']}'),onTap:() async {
        await _mark(['${e['key']}']);
        if(!context.mounted)return;
        final Widget page=e['type']=='messages'?ConversationsView(api:widget.api):e['type']=='interviews'?CandidateInterviewsPage(api:widget.api):ApplicationsAndScheduleView(api:widget.api,applications:await widget.api.getAllPages('/students/me/applications'),onRefreshApplications:_load);
        if(!context.mounted)return;
        Navigator.of(context).push(MaterialPageRoute(builder:(_)=>Scaffold(appBar:AppBar(title:Text('${e['title']}')),body:page)));
      },
    )),
  ]));
}
