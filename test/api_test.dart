import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:more_job_fem/api.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('rejects empty HTTP error responses', () async {
    final api = MoreJobApi(
      client: MockClient((request) async => http.Response('', 503)),
    );
    await expectLater(
      api.get('/jobs'),
      throwsA(isA<ApiException>().having((e) => e.status, 'status', 503)),
    );
  });

  test('accepts successful responses without a body', () async {
    final api = MoreJobApi(
      client: MockClient((request) async => http.Response('', 204)),
    );
    expect(await api.delete('/jobs/1'), isNull);
  });

  test('failed refresh clears session without recursive logout', () async {
    FlutterSecureStorage.setMockInitialValues({
      'access_token': 'expired',
      'refresh_token': 'invalid',
    });
    final calls = <String>[];
    final api = MoreJobApi(client: MockClient((request) async {
      calls.add(request.url.path);
      if (calls.length > 4) fail('Authentication entered a retry loop');
      return http.Response('{"success":false,"message":"Expired"}', 401);
    }));
    expect(await api.restore(), isFalse);
    expect(api.isAuthenticated, isFalse);
    expect(api.accessToken, isNull);
    expect(calls.where((path) => path.endsWith('/auth/refresh')).length, 1);
    expect(calls.where((path) => path.endsWith('/auth/logout')).length, 1);
    expect(await const FlutterSecureStorage().read(key: 'refresh_token'), isNull);
  });

  test('unwraps a paginated API response', () async {
    final api = MoreJobApi(
      client: MockClient((request) async {
        expect(request.url.path, '/api/v1/jobs');
        expect(request.url.queryParameters['page'], '1');
        return http.Response(
          '{"success":true,"data":{"content":[],"page":1,"totalPages":2,"last":true}}',
          200,
        );
      }),
    );
    final data = await api.get('/jobs', query: {'page': '1'});
    expect(data['page'], 1);
    expect(data['last'], true);
  });

  test('uses backend error message', () async {
    final api = MoreJobApi(
      client: MockClient(
        (request) async => http.Response(
          '{"success":false,"message":"Tin đã đủ người"}',
          409,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      ),
    );
    await expectLater(
      api.get('/jobs/1'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.message,
          'message',
          'Tin đã đủ người',
        ),
      ),
    );
  });
}
