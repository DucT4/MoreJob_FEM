import 'dart:async';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'api.dart';

class ConversationsView extends StatefulWidget {
  const ConversationsView({super.key,required this.api});
  final MoreJobApi api;
  @override
  State<ConversationsView> createState()=>_ConversationsViewState();
}
class _ConversationsViewState extends State<ConversationsView> with WidgetsBindingObserver {
  final _input=TextEditingController();
  final _scroll=ScrollController();
  Timer? _timer;
  List<Map<String,dynamic>> _conversations=[], _messages=[];
  Map<String,dynamic>? _active;
  bool _loading=true, _sending=false, _polling=false, _foreground=true;
  String? _error, _pendingId, _pendingText;
  @override
  void initState(){super.initState();WidgetsBinding.instance.addObserver(this);_load();_timer=Timer.periodic(const Duration(seconds:5),(_)=>_poll());}
  @override
  void dispose(){WidgetsBinding.instance.removeObserver(this);_timer?.cancel();_input.dispose();_scroll.dispose();super.dispose();}
  @override
  void didChangeAppLifecycleState(AppLifecycleState state){_foreground=state==AppLifecycleState.resumed;if(_foreground)_poll();}
  void _fail(Object error){if(mounted)setState(()=>_error='$error');}
  Future<void> _load() async {
    try {
      final rows=await widget.api.getAllPages('/conversations/me');
      if(!mounted)return;
      setState((){_conversations=rows;_error=null;});
      if(_active==null && rows.isNotEmpty)await _select(rows.first);
    }catch(e){_fail(e);}
    finally{if(mounted)setState(()=>_loading=false);}
  }
  Future<void> _select(Map<String,dynamic> item) async {
    setState((){_active=item;_messages=[];_error=null;});
    await _loadMessages();
  }
  Future<void> _loadMessages() async {
    final id=_active?['id'];if(id==null)return;
    // Backend message pages are ascending; read all pages to include recent replies.
    final messages=await widget.api.getAllPages('/conversations/$id/messages');
    if(!mounted || _active?['id']!=id)return;
    messages.sort((a,b)=>'${a['createdAt']}'.compareTo('${b['createdAt']}'));
    final nearBottom=!_scroll.hasClients || _scroll.position.extentAfter<100;
    setState(()=>_messages=messages);
    if(nearBottom)WidgetsBinding.instance.addPostFrameCallback((_){if(mounted && _scroll.hasClients)_scroll.jumpTo(_scroll.position.maxScrollExtent);});
    await widget.api.patch('/conversations/$id/read');
  }
  Future<void> _poll() async {
    if(_polling || !_foreground || !mounted || _sending)return;
    _polling=true;
    try{await _load();if(_active!=null)await _loadMessages();}catch(e){_fail(e);}finally{_polling=false;}
  }
  Future<void> _send() async {
    final text=_input.text.trim();if(text.isEmpty || _active==null || _sending)return;
    if(_pendingText!=text){_pendingText=text;_pendingId='mobile_${DateTime.now().microsecondsSinceEpoch}';}
    final id=_active!['id'];
    setState((){_sending=true;_error=null;});
    try {
      await widget.api.post('/conversations/$id/messages',body:{'clientMessageId':_pendingId,'content':text});
      if(!mounted)return;
      if(_input.text.trim()==text)_input.clear();
      _pendingId=null;_pendingText=null;
      if(_active?['id']==id)await _loadMessages();
    }catch(e){_fail(e);}
    finally{if(mounted)setState(()=>_sending=false);}
  }
  Future<void> _attach() async {
    final id=_active?['id'];if(id==null || _sending)return;
    final file=await FilePicker.pickFile();if(file==null || !mounted)return;
    setState(()=>_sending=true);
    try{await widget.api.sendConversationAttachment(conversationId:(id as num).toInt(),clientMessageId:'file_${DateTime.now().microsecondsSinceEpoch}',file:file);if(mounted && _active?['id']==id)await _loadMessages();}
    catch(e){_fail(e);}finally{if(mounted)setState(()=>_sending=false);}
  }
  Future<void> _download(Map<String,dynamic> message) async {
    try {
      final bytes=await widget.api.downloadBytes('/conversations/${message['conversationId'] ?? _active?['id']}/messages/${message['id']}/attachment');
      if(!mounted)return;
      final name='${message['attachment']?['fileName'] ?? 'attachment'}'.split(RegExp(r'[/\\]')).last;
      await FilePicker.saveFile(dialogTitle:'Lưu tệp đính kèm',fileName:name,bytes:bytes);
    }catch(e){_fail(e);}
  }
  @override
  Widget build(BuildContext context){
    if(_loading)return const Center(child:CircularProgressIndicator());
    return Column(children:[
      if(_error!=null) MaterialBanner(content:Text('$_error'),actions:[TextButton(onPressed:_poll,child:const Text('Thử lại'))]),
      if(_conversations.isEmpty) Expanded(child:Center(child:Column(mainAxisSize:MainAxisSize.min,children:[const Text('Chưa có hội thoại với nhà tuyển dụng.'),TextButton(onPressed:_load,child:const Text('Làm mới'))])))
      else ...[
        SizedBox(height:64,child:ListView(scrollDirection:Axis.horizontal,padding:const EdgeInsets.all(8),children:[for(final c in _conversations)Padding(padding:const EdgeInsets.only(right:8),child:ChoiceChip(selected:_active?['id']==c['id'],label:Text('${c['companyName'] ?? c['employerName'] ?? c['title'] ?? 'Hội thoại #${c['id']}'}${(c['unreadCount'] as num? ?? 0)>0 ? ' (${c['unreadCount']})' : ''}'),onSelected:_sending?null:(_)=>_select(c).catchError((Object e)=>_fail(e))))])),
        Expanded(child:ListView(controller:_scroll,padding:const EdgeInsets.all(12),children:[
          for(final m in _messages)Align(alignment:m['senderUserId']==widget.api.user?['id']?Alignment.centerRight:Alignment.centerLeft,child:Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text('${m['senderName'] ?? ''}',style:const TextStyle(fontWeight:FontWeight.w700)),
            if('${m['content']??''}'.isNotEmpty)SelectableText('${m['content']}'),
            if(m['attachment'] is Map)TextButton.icon(onPressed:()=>_download(m),icon:const Icon(Icons.download),label:Text('${m['attachment']['fileName']}')),
            Text('${m['createdAt'] ?? ''}${m['read']==true?' · Đã đọc':''}',style:Theme.of(context).textTheme.bodySmall),
          ])))),
        ])),
        SafeArea(top:false,child:Padding(padding:const EdgeInsets.all(8),child:Row(children:[
          IconButton(tooltip:'Gửi tệp đính kèm',onPressed:_sending?null:_attach,icon:const Icon(Icons.attach_file)),
          Expanded(child:TextField(controller:_input,minLines:1,maxLines:4,decoration:const InputDecoration(hintText:'Nhập tin nhắn…'))),
          IconButton(tooltip:'Gửi tin nhắn',onPressed:_sending?null:_send,icon:const Icon(Icons.send)),
        ]))),
      ],
    ]);
  }
}
