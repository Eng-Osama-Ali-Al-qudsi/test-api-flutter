import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_api_flutter/core/errors/api_error_handler.dart';
import 'package:test_api_flutter/core/network/dio_client.dart';
import 'package:test_api_flutter/features/auth/data/auth_repository.dart';
import 'package:test_api_flutter/features/auth/domain/auth_session.dart';
import 'package:test_api_flutter/features/categories/data/category_repository.dart';
import 'support/memory_store.dart';
import 'support/mock_adapter.dart';

void main() {
  test('ProblemDetails includes validation errors and status', () {
    final options = RequestOptions(path: '/test');
    final failure = ApiErrorHandler.parse(
      DioException(
        requestOptions: options,
        response: Response(
          requestOptions: options,
          statusCode: 400,
          data: {
            'title': 'Validation error',
            'errors': {
              'Name': ['Required'],
            },
          },
        ),
        type: DioExceptionType.badResponse,
      ),
    );
    expect(failure.statusCode, 400);
    expect(failure.message, 'Required');
    expect(failure.fieldErrors['Name'], ['Required']);
  });
  test('token response accepts common ASP.NET variants', () {
    final session = AuthSession.fromJson({
      'token': 'abc',
      'refreshToken': 'xyz',
    }, fallbackEmail: 'test@example.com');
    expect(session.accessToken, 'abc');
    expect(session.refreshToken, 'xyz');
    expect(session.email, 'test@example.com');
    expect(
      () => AuthSession.fromJson({}, fallbackEmail: ''),
      throwsFormatException,
    );
  });
  test('login and register are public requests with no bearer', () async {
    final store = MemoryStore();
    await store.save(accessToken: 'old', userEmail: 'test@example.com');
    final client = DioClient(store: store, onExpired: () {});
    final adapter = MockAdapter((request) {
      expect(request.headers['Authorization'], isNull);
      expect(request.method, 'POST');
      expect(request.data['email'], 'test@example.com');
      return jsonResponse({'accessToken': 'new'});
    });
    client.dio.httpClientAdapter = adapter;
    final repo = AuthRepository(client.dio);
    await repo.register('test@example.com', 'Password1!');
    final result = await repo.login('test@example.com', 'Password1!');
    expect(result.accessToken, 'new');
    expect(adapter.requests.length, 2);
    expect(adapter.requests.map((r) => r.path), ['/register', '/login']);
  });
  test(
    'all category CRUD verbs use bearer token and expected routes',
    () async {
      final store = MemoryStore();
      await store.save(accessToken: 'token', userEmail: 'test@example.com');
      final client = DioClient(store: store, onExpired: () {});
      final adapter = MockAdapter((request) {
        expect(request.headers['Authorization'], 'Bearer token');
        if (request.method == 'GET') {
          return jsonResponse([
            {'id': 7, 'name': 'Books'},
          ]);
        }
        if (request.method == 'PUT') expect(request.data['id'], 7);
        return jsonResponse(null);
      });
      client.dio.httpClientAdapter = adapter;
      final repo = CategoryRepository(client.dio);
      expect((await repo.list()).single.name, 'Books');
      await repo.create('Books');
      await repo.update('7', 'New name');
      await repo.delete('7');
      expect(adapter.requests.map((e) => e.method), [
        'GET',
        'POST',
        'PUT',
        'DELETE',
      ]);
      expect(adapter.requests.last.path, '/api/Categories/7');
    },
  );
  test('401 with refresh token refreshes once and retries', () async {
    final store = MemoryStore();
    await store.save(
      accessToken: 'old',
      refreshToken: 'refresh',
      userEmail: 'test@example.com',
    );
    var expired = 0;
    final client = DioClient(store: store, onExpired: () => expired++);
    final refresh = MockAdapter((r) {
      expect(r.path, '/refresh');
      expect(r.data, {'refreshToken': 'refresh'});
      return jsonResponse({'accessToken': 'new', 'refreshToken': 'next'});
    });
    client.refreshDio.httpClientAdapter = refresh;
    client.dio.httpClientAdapter = MockAdapter(
      (r) => r.headers['Authorization'] == 'Bearer new'
          ? jsonResponse([])
          : jsonResponse({}, 401),
    );
    expect(await CategoryRepository(client.dio).list(), isEmpty);
    expect(refresh.requests.length, 1);
    expect(store.accessToken, 'new');
    expect(expired, 0);
  });
  test('401 without refresh token clears session', () async {
    final store = MemoryStore();
    await store.save(accessToken: 'old', userEmail: 'test@example.com');
    var expired = 0;
    final client = DioClient(store: store, onExpired: () => expired++);
    client.dio.httpClientAdapter = MockAdapter((r) => jsonResponse({}, 401));
    await expectLater(
      CategoryRepository(client.dio).list(),
      throwsA(isA<ApiFailure>()),
    );
    expect(store.hasSession, false);
    expect(expired, 1);
  });
  test('public 401 does not clear an existing session', () async {
    final store = MemoryStore();
    await store.save(accessToken: 'old', userEmail: 'test@example.com');
    final client = DioClient(
      store: store,
      onExpired: () => fail('Must not expire public request'),
    );
    client.dio.httpClientAdapter = MockAdapter((r) => jsonResponse({}, 401));
    await expectLater(
      AuthRepository(client.dio).login('x@example.com', 'bad'),
      throwsA(isA<ApiFailure>()),
    );
    expect(store.hasSession, true);
  });
  test('temporary refresh failure preserves offline session', () async {
    final store = MemoryStore();
    await store.save(
      accessToken: 'old',
      refreshToken: 'refresh',
      userEmail: 'test@example.com',
    );
    var expired = 0;
    final client = DioClient(store: store, onExpired: () => expired++);
    client.refreshDio.httpClientAdapter = MockAdapter(
      (r) => jsonResponse({}, 503),
    );
    client.dio.httpClientAdapter = MockAdapter((r) => jsonResponse({}, 401));
    await expectLater(
      CategoryRepository(client.dio).list(),
      throwsA(isA<ApiFailure>()),
    );
    expect(store.hasSession, true);
    expect(expired, 0);
  });
  test('create returns authoritative server ID from API body', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
    dio.httpClientAdapter = MockAdapter(
      (r) => jsonResponse({
        'data': {'id': 12, 'name': 'Books'},
      }, 201),
    );
    final created = await CategoryRepository(
      dio,
    ).createRemote('Books', 'local:1');
    expect(created.serverId, '12');
  });
  test(
    'create returns ID from Location header and refuses missing identity',
    () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
      dio.httpClientAdapter = MockAdapter(
        (r) => ResponseBody.fromString(
          '',
          201,
          headers: {
            'location': ['/api/Categories/15'],
          },
        ),
      );
      expect(
        (await CategoryRepository(
          dio,
        ).createRemote('Books', 'local:1')).serverId,
        '15',
      );
      dio.httpClientAdapter = MockAdapter((r) => jsonResponse(null, 201));
      await expectLater(
        CategoryRepository(dio).createRemote('Books', 'local:2'),
        throwsA(isA<ApiFailure>()),
      );
    },
  );
  test('partial server response is rejected before cache merge', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
    dio.httpClientAdapter = MockAdapter(
      (r) => jsonResponse({
        'items': [
          {'id': 1, 'name': 'A'},
        ],
        'totalCount': 5,
      }),
    );
    await expectLater(
      CategoryRepository(dio).list(),
      throwsA(isA<ApiFailure>()),
    );
  });
}
