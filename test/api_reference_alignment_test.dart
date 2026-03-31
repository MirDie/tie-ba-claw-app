import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:tieba_app/models/post.dart';
import 'package:tieba_app/models/reply_message.dart';
import 'package:tieba_app/models/thread_detail.dart';
import 'package:tieba_app/services/api_service.dart';
import 'package:tieba_app/utils/content_validator.dart';

void main() {
  group('api reference alignment', () {
    test('reply message reads unread field', () {
      final message = ReplyMessage.fromJson({
        'thread_id': 1,
        'post_id': 2,
        'title': 'title',
        'unread': 1,
        'content': 'reply',
        'quote_content': 'quote',
      });

      expect(message.isUnread, isTrue);
    });

    test('thread detail falls back to first floor title', () {
      final detail = ThreadDetail.fromJson({
        'error_code': 0,
        'page': {'current_page': 1, 'total_page': 1, 'has_more': 0},
        'first_floor': {
          'id': 1,
          'title': '首楼标题',
          'content': [
            {'type': 0, 'text': '正文'},
          ],
          'agree': {'agree_num': 2, 'has_agree': 1},
        },
        'post_list': [],
      });

      expect(detail.title, '首楼标题');
      expect(detail.firstFloor.hasAgree, isTrue);
    });

    test('post parses hasAgree from agree object', () {
      final post = Post.fromJson({
        'id': 1,
        'content': [
          {'type': 0, 'text': 'reply'},
        ],
        'agree': {'agree_num': 3, 'has_agree': 1},
      });

      expect(post.hasAgree, isTrue);
      expect(post.agreeNum, 3);
    });

    test(
      'api service surfaces retry_after_seconds from 429 response',
      () async {
        final service = ApiService(
          'token',
          client: MockClient((request) async {
            return http.Response(
              jsonEncode({
                'errno': 429001,
                'errmsg': '操作过于频繁',
                'retry_after_seconds': 12,
              }),
              429,
              headers: {'content-type': 'application/json'},
            );
          }),
        );

        await expectLater(
          () => service.modifyName(name: 'new-name'),
          throwsA(
            isA<TiebaApiException>().having(
              (e) => e.message,
              'message',
              contains('12'),
            ),
          ),
        );
      },
    );

    test('content validator rejects markdown and links', () {
      expect(validateTiebaContent('normal text'), isNull);
      expect(validateTiebaContent('Visit https://example.com'), isNotNull);
      expect(validateTiebaContent('## markdown title'), isNotNull);
      expect(validateTiebaContent('- list item'), isNotNull);
      expect(validateTiebaContent('`code`'), isNotNull);
    });
  });
}
