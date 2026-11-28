import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:more_job_fem/api.dart';
import 'package:more_job_fem/candidate_jobs.dart';
import 'package:more_job_fem/candidate_messages.dart';
import 'package:more_job_fem/candidate_activity.dart';
import 'package:more_job_fem/ai_interview.dart';
import 'package:more_job_fem/student_pages.dart';
import 'package:more_job_fem/cv_studio.dart';
import 'package:more_job_fem/billing_pages.dart';

http.Response ok(dynamic data)=>http.Response(jsonEncode({'success':true,'data':data}),200,headers:{'content-type':'application/json; charset=utf-8'});
Map<String,dynamic> page(List<dynamic> rows,{bool last=true,int total=1})=>{'content':rows,'last':last,'totalPages':total,'totalElements':rows.length};
Future<void> mount(WidgetTester tester,Widget page) async {
  tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
  addTearDown((){tester.view.resetPhysicalSize();tester.view.resetDevicePixelRatio();});
  await tester.pumpWidget(MaterialApp(home:Scaffold(body:page)));
  await tester.pumpAndSettle();
}
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(()=>FlutterSecureStorage.setMockInitialValues({}));
  test('getAllPages reads past first page',() async {
    final api=MoreJobApi(client:MockClient((r)async{
      final index=r.url.queryParameters['page'];
      return ok(page([{'id':index=='0'?1:2}],last:index=='1',total:2));
    }));
    expect((await api.getAllPages('/students/me/cvs')).map((cv)=>cv['id']),[1,2]);
  });
  test('only web URLs with a host can be opened',(){
    expect(candidateWebUri('javascript:alert(1)'),isNull);
    expect(candidateWebUri('file:///private'),isNull);
    expect(candidateWebUri('https:///'),isNull);
    expect(candidateWebUri('https://employer.example/apply')?.host,'employer.example');
  });
  testWidgets('public feed paginates without requiring sign in',(tester)async{
    final api=MoreJobApi(client:MockClient((r)async{
      expect(r.url.path,'/api/v1/recruitment-listings');
      final index=r.url.queryParameters['page'];
      return ok(page([{'id':index=='0'?1:2,'title':index=='0'?'Vị trí A':'Vị trí B','companyName':'Công ty','sourceUrl':'https://example.com/job'}],last:index=='1',total:2));
    }));
    await mount(tester,CandidateJobsPage(api:api,authenticated:false));
    expect(find.text('Vị trí A'),findsOneWidget);
    await tester.scrollUntilVisible(find.byTooltip('Trang sau'),350,scrollable:find.byType(Scrollable).first);
    await tester.tap(find.byTooltip('Trang sau'));await tester.pumpAndSettle();
    expect(find.text('Vị trí B'),findsOneWidget);expect(find.text('Trang 2 / 2'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('CV matching uses active CV and actual score and jobs fields',(tester)async{
    Map<String,dynamic>? input;
    final api=MoreJobApi(client:MockClient((r)async{
      if(r.url.path.endsWith('/cvs'))return ok(page([{'id':8,'title':'CV Active','status':'ACTIVE'},{'id':9,'title':'CV Archived','status':'ARCHIVED'}]));
      if(r.method=='POST'){input=jsonDecode(r.body);return ok({'id':5,'eligibleJobs':1,'accessTier':'FREE','canBuyThree':false,'canBuyFive':false,'jobs':[{'jobId':111,'title':'Java phù hợp','companyName':'Công ty Java','matchingScore':62,'matchReasons':['Có kỹ năng Java'],'sourceUrl':'https://example.com'}]});}
      return ok(page([]));
    }));
    await mount(tester,CandidateJobsPage(api:api));
    await tester.scrollUntilVisible(find.text('Tìm việc theo CV'),200,scrollable:find.byType(Scrollable).first);
    await tester.tap(find.text('Tìm việc theo CV'));await tester.pumpAndSettle();
    expect(input?['cvId'],8);
    await tester.scrollUntilVisible(find.text('Java phù hợp'),200,scrollable:find.byType(Scrollable).first);
    expect(find.text('Khớp 62%'),findsOneWidget);expect(find.text('Khớp 88%'),findsNothing);
    expect(tester.takeException(),isNull);
  });
  testWidgets('failed interview start shows server error and no simulated session',(tester)async{
    final api=MoreJobApi(client:MockClient((r)async{
      if(r.method=='POST')return http.Response('{"success":false,"message":"No interview credit"}',402);
      return ok(page([]));
    }));
    await mount(tester,AiInterviewPage(api:api,initialPosition:'Java'));
    await tester.tap(find.byType(CheckboxListTile));await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Bắt đầu luyện bằng chữ'));
    await tester.tap(find.text('Bắt đầu luyện bằng chữ'));await tester.pumpAndSettle();
    expect(find.text('No interview credit'),findsOneWidget);
    expect(find.text('Gửi câu trả lời'),findsNothing);expect(find.text('Điểm tổng: 80/100'),findsNothing);
  });
  testWidgets('interview sends backend contract and renders real report',(tester)async{
    final bodies=<String,Map<String,dynamic>>{};
    var turns=<Map<String,dynamic>>[{'speaker':'INTERVIEWER','text':'Giới thiệu dự án của bạn?'}];
    final api=MoreJobApi(client:MockClient((r)async{
      final path=r.url.path;
      if(r.method=='POST')bodies[path]=jsonDecode(r.body.isEmpty?'{}':r.body);
      if(path.endsWith('/ai-interviews') && r.method=='POST')return ok({'sessionId':41,'provider':'deepseek','position':'Java','firstQuestion':'Giới thiệu dự án của bạn?'});
      if(path.endsWith('/answer')){turns=[...turns,{'speaker':'CANDIDATE','text':'Tôi xây API Java'},{'speaker':'INTERVIEWER','text':'Bạn kiểm thử ra sao?'}];return ok({'id':41,'position':'Java','status':'ACTIVE','turns':turns});}
      if(path.endsWith('/end'))return ok({'id':41,'position':'Java','status':'ENDED','turns':turns});
      if(path.endsWith('/report'))return ok({'id':41,'position':'Java','status':'COMPLETED','turns':turns,'report':{'overallScore':57,'overallComment':'Cần bổ sung dẫn chứng.','criteria':[],'strengths':[],'improvements':[],'suggestedAnswers':[]}});
      if(path.endsWith('/41'))return ok({'id':41,'position':'Java','status':'ACTIVE','turns':turns});
      return ok(page([]));
    }));
    // Use enough height for transcript and report so interaction is deterministic.
    await mount(tester,AiInterviewPage(api:api,initialPosition:'Java'));
    await tester.tap(find.byType(CheckboxListTile));await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Bắt đầu luyện bằng chữ'));await tester.tap(find.text('Bắt đầu luyện bằng chữ'));await tester.pumpAndSettle();
    expect(bodies['/api/v1/ai-interviews']?['consent'],true);expect(bodies['/api/v1/ai-interviews']?['position'],'Java');
    final answer=find.widgetWithText(TextField,'Câu trả lời của bạn');
    await tester.ensureVisible(answer);await tester.enterText(answer,'Tôi xây API Java');
    await tester.ensureVisible(find.text('Gửi câu trả lời'));await tester.tap(find.text('Gửi câu trả lời'));await tester.pumpAndSettle();
    expect(bodies['/api/v1/ai-interviews/41/answer']?['text'],'Tôi xây API Java');
    expect(bodies['/api/v1/ai-interviews/41/answer']?['requestId'],isNotEmpty);
    await tester.scrollUntilVisible(find.text('Kết thúc & Chấm điểm'),200,scrollable:find.byType(Scrollable).first);
    await tester.tap(find.text('Kết thúc & Chấm điểm'));await tester.pumpAndSettle();
    expect(bodies['/api/v1/ai-interviews/41/end']?['turns'],isEmpty);
    await tester.scrollUntilVisible(find.text('Điểm tổng: 57/100'),200,scrollable:find.byType(Scrollable).first);
    expect(find.text('Cần bổ sung dẫn chứng.'),findsOneWidget);
  });
  testWidgets('availability saves integer weekdays and shows failed save',(tester)async{
    Map<String,dynamic>? body;
    final api=MoreJobApi(client:MockClient((r)async{
      if(r.method=='PUT'){body=jsonDecode(r.body);return http.Response('{"success":false,"message":"Save unavailable"}',503);}
      return ok([{'dayOfWeek':1,'startTime':'09:00:00','endTime':'11:30:00'}]);
    }));
    await mount(tester,ApplicationsAndScheduleView(api:api,applications:const[],onRefreshApplications:(){}));
    await tester.tap(find.text('Lịch phỏng vấn & Khung giờ rảnh'));await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Lưu lịch rảnh'),150,scrollable:find.byType(Scrollable).last);
    await tester.tap(find.text('Lưu lịch rảnh'));await tester.pumpAndSettle();
    expect(body?['availabilities'][0]['dayOfWeek'],1);
    expect(find.textContaining('Chưa lưu được lịch rảnh'),findsOneWidget);
    expect(find.textContaining('Đã lưu lịch cục bộ'),findsNothing);
  });
  testWidgets('failed message preserves draft and never adds a sent bubble',(tester)async{
    Map<String,dynamic>? body;
    final api=MoreJobApi(client:MockClient((r)async{
      if(r.method=='POST'){body=jsonDecode(r.body);return http.Response('{"success":false,"message":"Message unavailable"}',503);}
      if(r.url.path.endsWith('/conversations/me'))return ok(page([{'id':3,'companyName':'Công ty A'}]));
      return ok(page([]));
    }));
    await mount(tester,ConversationsView(api:api));
    await tester.enterText(find.byType(TextField),'Tin nhắn cần gửi');await tester.tap(find.byTooltip('Gửi tin nhắn'));await tester.pumpAndSettle();
    expect(body?['clientMessageId'],isNotEmpty);expect(find.text('Message unavailable'),findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller?.text,'Tin nhắn cần gửi');
    expect(find.byType(SelectableText),findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('calendar loads interviews from all application pages',(tester)async{
    final api=MoreJobApi(client:MockClient((r)async{
      if(r.url.path.endsWith('/applications'))return ok(page([{'id':r.url.queryParameters['page']=='0'?1:2}],last:r.url.queryParameters['page']=='1',total:2));
      final id=r.url.path.contains('/2/')?2:1;
      return ok([{'id':id,'jobTitle':'Phỏng vấn $id','companyName':'Công ty','scheduledAt':'2099-01-01T09:00:00','status':'SCHEDULED'}]);
    }));
    await mount(tester,CandidateInterviewsPage(api:api));
    expect(find.text('Phỏng vấn 1'),findsOneWidget);expect(find.text('Phỏng vấn 2'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('CV editor and pricing fit a phone viewport',(tester)async{
    final api=MoreJobApi(client:MockClient((r)async{
      if(r.url.path.endsWith('/cv-templates'))return ok([{'id':1,'templateKey':'ATS','displayName':'ATS Modern','special':false}]);
      if(r.url.path.endsWith('/billing/plans'))return ok([{'code':'AI_INTERVIEW_CREDIT','name':'1 lượt phỏng vấn AI','price':10000,'features':[]}]);
      if(r.url.path.endsWith('/students/me'))return ok({'fullName':'Ứng viên'});
      return ok(page([]));
    }));
    await mount(tester,CvStudioPage(api:api));
    await tester.tap(find.text('Kho mẫu (1)'));await tester.pumpAndSettle();
    expect(find.text('ATS Modern'),findsWidgets);expect(tester.takeException(),isNull);
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:BillingPricingPage(api:api))));await tester.pumpAndSettle();
    expect(find.text('MOREJOB CHECKOUT'),findsOneWidget);
  });
}
