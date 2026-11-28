import 'package:flutter/material.dart';
import 'api.dart';
import 'billing_pages.dart';
import 'web_portal.dart';

class AiInterviewPage extends StatefulWidget {
  const AiInterviewPage({super.key, required this.api, this.initialPosition, this.initialJobId});
  final MoreJobApi api;
  final String? initialPosition;
  final int? initialJobId;
  @override
  State<AiInterviewPage> createState() => _AiInterviewPageState();
}

class _AiInterviewPageState extends State<AiInterviewPage> {
  late final _position = TextEditingController(text: widget.initialPosition ?? '');
  final _answer = TextEditingController();
  List<Map<String,dynamic>> _history = [];
  Map<String,dynamic>? _session;
  bool _busy = false, _consent = false, _hasMore = false;
  String? _error, _pendingRequestId, _pendingText;
  int _page = 0;
  @override
  void initState() { super.initState(); _loadHistory(); }
  @override
  void dispose() { _position.dispose(); _answer.dispose(); super.dispose(); }

  Future<void> _loadHistory({int page=0}) async {
    try {
      final data=await widget.api.get('/ai-interviews',query:{'page':'$page','size':'10'});
      if(!mounted) return;
      setState(() { _history=page==0 ? pageItems(data) : [..._history,...pageItems(data)]; _page=page; _hasMore=data is Map && data['last']==false; _error=null; });
    } catch(e) { if(mounted) setState(()=>_error='$e'); }
  }
  Future<void> _run(Future<void> Function() action) async {
    if(_busy) return;
    setState(() { _busy=true; _error=null; });
    try { await action(); }
    catch(e) { if(mounted) setState(()=>_error='$e'); }
    finally { if(mounted) setState(()=>_busy=false); }
  }
  Future<void> _start() => _run(() async {
    final data=await widget.api.post('/ai-interviews',body:{'position':_position.text.trim(),'consent':_consent,if(widget.initialJobId!=null) 'sourcedJobId':widget.initialJobId});
    if(!mounted) return;
    final start=Map<String,dynamic>.from(data as Map);
    final id=start['sessionId'];
    if(id==null) throw const ApiException('Máy chủ chưa trả mã phiên.',502);
    setState(()=>_session={'id':id,'position':start['position'],'status':'ACTIVE','turns':[if(start['firstQuestion']!=null) {'speaker':'INTERVIEWER','text':start['firstQuestion']}]});
    final detail=await widget.api.get('/ai-interviews/$id');
    if(mounted) setState(()=>_session=Map<String,dynamic>.from(detail as Map));
  });
  Future<void> _send() => _run(() async {
    final text=_answer.text.trim();
    if(text.isEmpty || _session==null) return;
    if(text!=_pendingText) { _pendingText=text; _pendingRequestId='mobile_${DateTime.now().microsecondsSinceEpoch}'; }
    final data=await widget.api.post('/ai-interviews/${_session!['id']}/answer',body:{'requestId':_pendingRequestId,'text':text});
    if(!mounted) return;
    setState(()=>_session=Map<String,dynamic>.from(data as Map));
    _answer.clear(); _pendingText=null; _pendingRequestId=null;
  });
  Future<void> _report() async {
    final data=await widget.api.post('/ai-interviews/${_session!['id']}/report');
    if(mounted) setState(()=>_session=Map<String,dynamic>.from(data as Map));
  }
  Future<void> _end() => _run(() async {
    final id=_session!['id'];
    final ended=await widget.api.post('/ai-interviews/$id/end',body:{'turns':[]});
    if(!mounted) return;
    setState(()=>_session=Map<String,dynamic>.from(ended as Map));
    await _report(); await _loadHistory();
  });
  Future<void> _openVoice() async {
    final path=Uri(path:'/users/ai-interview',queryParameters:{if(_position.text.trim().isNotEmpty) 'position':_position.text.trim()}).toString();
    await Navigator.of(context).push(MaterialPageRoute(builder:(_)=>WebFeaturePage(feature:WebFeature('Phỏng vấn AI bằng giọng nói',path,Icons.mic),session:widget.api)));
    if(mounted) _loadHistory();
  }
  @override
  Widget build(BuildContext context) {
    final session=_session;
    final report=session?['report'];
    final status='${session?['status'] ?? ''}';
    final ended=['COMPLETED','REPORT_FAILED','ENDED','EVALUATING','REPORT_PENDING','CONNECTION_FAILED'].contains(status);
    return ListView(padding:const EdgeInsets.all(16),children:[
      const Text('Phỏng vấn thử AI (AI Mock Interview)',style:TextStyle(fontSize:22,fontWeight:FontWeight.w800)),
      const Text('PHỎNG VẤN THỬ VỚI AI TRỰC TIẾP'),
      const SizedBox(height:12),
      TextField(controller:_position,enabled:!_busy && session==null,maxLength:500,decoration:const InputDecoration(labelText:'Vị trí muốn luyện phỏng vấn')),
      const Text('Luyện bằng chữ trong app hoặc mở phiên giọng nói với camera xem trước. Phiên web sử dụng đăng nhập riêng.'),
      Wrap(spacing:8,children:[
        OutlinedButton.icon(onPressed:_busy || session!=null ? null : _openVoice,icon:const Icon(Icons.mic),label:const Text('Phỏng vấn bằng giọng nói')),
        TextButton(onPressed:() async { await Navigator.of(context).push(MaterialPageRoute(builder:(_)=>Scaffold(appBar:AppBar(title:const Text('1 lượt phỏng vấn AI')),body:BillingPricingPage(api:widget.api)))); },child:const Text('1 lượt phỏng vấn AI')),
      ]),
      if(session==null) ...[
        CheckboxListTile(contentPadding:EdgeInsets.zero,value:_consent,onChanged:_busy ? null : (v)=>setState(()=>_consent=v??false),title:const Text('Tôi đồng ý xử lý dữ liệu phỏng vấn và lưu transcript.')),
        FilledButton(onPressed:!_consent || _busy ? null : _start,child:const Text('Bắt đầu luyện bằng chữ')),
      ],
      if(_busy) const LinearProgressIndicator(),
      if(_error!=null) Padding(padding:const EdgeInsets.symmetric(vertical:12),child:Text(_error!,style:TextStyle(color:Theme.of(context).colorScheme.error))),
      if(session!=null) ...[
        Text('Phiên #${session['id']} · ${session['position'] ?? ''} · $status'),
        for(final turn in session['turns'] as List? ?? []) if(turn is Map) Card(child:ListTile(title:Text(turn['speaker']=='CANDIDATE'?'Bạn':'AI'),subtitle:SelectableText('${turn['text'] ?? ''}'))),
        if(!ended) ...[
          TextField(controller:_answer,maxLength:4000,minLines:2,maxLines:6,decoration:const InputDecoration(labelText:'Câu trả lời của bạn')),
          Wrap(spacing:8,children:[FilledButton(onPressed:_busy ? null : _send,child:const Text('Gửi câu trả lời')),OutlinedButton(onPressed:_busy ? null : _end,child:const Text('Kết thúc & Chấm điểm'))]),
        ] else if(report==null) OutlinedButton(onPressed:_busy ? null : ()=>_run(_report),child:const Text('Tạo / thử lại báo cáo')),
        if(report is Map) ...[
          const Text('Báo cáo phỏng vấn',style:TextStyle(fontSize:20,fontWeight:FontWeight.w800)),
          Text(report['overallScore']==null?'Chưa đủ dữ liệu chấm điểm':'Điểm tổng: ${report['overallScore']}/100'),
          SelectableText('${report['overallComment'] ?? ''}'),
          for(final criterion in report['criteria'] as List? ?? []) if(criterion is Map) ListTile(title:Text('${criterion['name']} · ${criterion['score'] ?? '—'}'),subtitle:Text('${criterion['evidence'] ?? ''}')),
          const Text('Điểm mạnh',style:TextStyle(fontWeight:FontWeight.w800)),
          for(final item in report['strengths'] as List? ?? []) Text('• $item'),
          const Text('Cần cải thiện',style:TextStyle(fontWeight:FontWeight.w800)),
          for(final item in report['improvements'] as List? ?? []) Text('• $item'),
          for(final item in report['suggestedAnswers'] as List? ?? []) if(item is Map) ExpansionTile(title:Text('${item['question']}'),children:[SelectableText('${item['betterAnswer']}'),Text('${item['explanation']}')]),
        ],
        TextButton(onPressed:_busy ? null : ()=>_run(() async { final data=await widget.api.get('/ai-interviews/${session['id']}'); if(mounted) setState(()=>_session=Map<String,dynamic>.from(data as Map)); }),child:const Text('Cập nhật phiên')),
        if(ended) TextButton(onPressed:_busy ? null : ()=>setState(()=>_session=null),child:const Text('Luyện phiên mới')),
      ],
      const Divider(),
      Row(children:[const Expanded(child:Text('Lịch sử phỏng vấn',style:TextStyle(fontSize:18,fontWeight:FontWeight.w800))),IconButton(onPressed:_busy ? null : ()=>_loadHistory(),icon:const Icon(Icons.refresh))]),
      if(_history.isEmpty) const Text('Chưa có phiên phỏng vấn.'),
      for(final item in _history) ListTile(title:Text('${item['position'] ?? 'Phiên #${item['id']}'}'),subtitle:Text('${item['startedAt'] ?? ''} · ${item['status'] ?? ''}'),onTap:_busy ? null : ()=>_run(() async { final data=await widget.api.get('/ai-interviews/${item['id']}'); if(mounted) setState(()=>_session=Map<String,dynamic>.from(data as Map)); })),
      if(_hasMore) TextButton(onPressed:()=>_loadHistory(page:_page+1),child:const Text('Tải thêm lịch sử')),
    ]);
  }
}
