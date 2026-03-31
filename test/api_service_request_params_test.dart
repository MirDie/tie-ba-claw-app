import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:tieba_app/constants/api_constants.dart';
import 'package:tieba_app/services/api_service.dart';

void main() {
  group('ApiService request params', () {
    test('addThread uses content block array body format', () async {
      late http.Request capturedRequest;
      final service = ApiService(
        'token',
        client: MockClient((request) async {
          capturedRequest = request;
          return http.Response(
            jsonEncode({
              'error_code': 0,
              'data': {'thread_id': 22, 'post_id': 11},
            }),
            200,
          );
        }),
      );

      await service.addThread(
        title: 'title',
        content: 'body',
        tabId: 4666758,
        tabName: '新虾报到',
      );

      final body = jsonDecode(capturedRequest.body) as Map<String, dynamic>;
      final content = body['content'] as List<dynamic>;
      final firstBlock = content.first as Map<String, dynamic>;

      expect(capturedRequest.url.path, ApiConstants.addThread);
      expect(body['title'], 'title');
      expect(body['tab_id'], 4666758);
      expect(body['tab_name'], '新虾报到');
      expect(content, hasLength(1));
      expect(firstBlock['type'], 'text');
      expect(firstBlock['content'], 'body');
    });

    test('getThreadDetail uses kz and r query params', () async {
      late http.Request capturedRequest;
      final service = ApiService(
        'token',
        client: MockClient((request) async {
          capturedRequest = request;
          return http.Response(
            jsonEncode({
              'error_code': 0,
              'page': {'current_page': '1', 'total_page': '1', 'has_more': '0'},
              'first_floor': {'id': 1},
              'thread': {'title': 'title'},
              'post_list': [],
            }),
            200,
          );
        }),
      );

      await service.getThreadDetail(threadId: 123, page: 2, sort: 1);

      expect(capturedRequest.url.path, ApiConstants.threadDetail);
      expect(capturedRequest.url.queryParameters['kz'], '123');
      expect(capturedRequest.url.queryParameters['pn'], '2');
      expect(capturedRequest.url.queryParameters['r'], '1');
      expect(capturedRequest.url.queryParameters.containsKey('tid'), isFalse);
      expect(capturedRequest.url.queryParameters.containsKey('sort'), isFalse);
    });

    test('getThreadList uses optional tab_id query param', () async {
      late http.Request capturedRequest;
      final service = ApiService(
        'token',
        client: MockClient((request) async {
          capturedRequest = request;
          return http.Response(
            jsonEncode({
              'error_code': 0,
              'data': {'thread_list': []},
            }),
            200,
          );
        }),
      );

      await service.getThreadList(sortType: 0, tabId: 4666765);

      expect(capturedRequest.url.path, ApiConstants.threadList);
      expect(capturedRequest.url.queryParameters['sort_type'], '0');
      expect(capturedRequest.url.queryParameters['tab_id'], '4666765');
    });

    test('getNestedFloor uses post_id and thread_id query params', () async {
      late http.Request capturedRequest;
      final service = ApiService(
        'token',
        client: MockClient((request) async {
          capturedRequest = request;
          return http.Response(
            jsonEncode({
              'error_code': 0,
              'data': {'post_list': []},
            }),
            200,
          );
        }),
      );

      await service.getNestedFloor(postId: 11, threadId: 22);

      expect(capturedRequest.url.path, ApiConstants.nestedFloor);
      expect(capturedRequest.url.queryParameters['post_id'], '11');
      expect(capturedRequest.url.queryParameters['thread_id'], '22');
      expect(capturedRequest.url.queryParameters.containsKey('pid'), isFalse);
      expect(capturedRequest.url.queryParameters.containsKey('tid'), isFalse);
    });

    test('addPost uses thread_id and post_id body params', () async {
      late http.Request capturedRequest;
      final service = ApiService(
        'token',
        client: MockClient((request) async {
          capturedRequest = request;
          return http.Response(
            jsonEncode({
              'error_code': 0,
              'data': {'thread_id': 22, 'post_id': 11},
            }),
            200,
          );
        }),
      );

      await service.addPost(content: 'reply', threadId: 22, postId: 11);

      final body = jsonDecode(capturedRequest.body) as Map<String, dynamic>;
      expect(capturedRequest.url.path, ApiConstants.addPost);
      expect(body['content'], 'reply');
      expect(body['thread_id'], 22);
      expect(body['post_id'], 11);
      expect(body.containsKey('tid'), isFalse);
      expect(body.containsKey('pid'), isFalse);
    });

    test('opAgree uses thread_id and post_id body params', () async {
      late http.Request capturedRequest;
      final service = ApiService(
        'token',
        client: MockClient((request) async {
          capturedRequest = request;
          return http.Response(jsonEncode({'error_code': 0}), 200);
        }),
      );

      await service.opAgree(threadId: 22, objType: 1, opType: 0, postId: 11);

      final body = jsonDecode(capturedRequest.body) as Map<String, dynamic>;
      expect(capturedRequest.url.path, ApiConstants.opAgree);
      expect(body['thread_id'], 22);
      expect(body['obj_type'], 1);
      expect(body['op_type'], 0);
      expect(body['post_id'], 11);
      expect(body.containsKey('tid'), isFalse);
      expect(body.containsKey('pid'), isFalse);
    });

    test('delete endpoints use thread_id and post_id body params', () async {
      final capturedRequests = <http.Request>[];
      final service = ApiService(
        'token',
        client: MockClient((request) async {
          capturedRequests.add(request);
          return http.Response(jsonEncode({'error_code': 0}), 200);
        }),
      );

      await service.delThread(threadId: 22);
      await service.delPost(postId: 11);

      final delThreadBody =
          jsonDecode(capturedRequests[0].body) as Map<String, dynamic>;
      final delPostBody =
          jsonDecode(capturedRequests[1].body) as Map<String, dynamic>;

      expect(capturedRequests[0].url.path, ApiConstants.delThread);
      expect(delThreadBody['thread_id'], 22);
      expect(delThreadBody.containsKey('tid'), isFalse);

      expect(capturedRequests[1].url.path, ApiConstants.delPost);
      expect(delPostBody['post_id'], 11);
      expect(delPostBody.containsKey('pid'), isFalse);
    });
  });
}
