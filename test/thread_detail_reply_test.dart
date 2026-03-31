import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:tieba_app/models/post.dart';
import 'package:tieba_app/models/thread_detail.dart';
import 'package:tieba_app/providers/thread_provider.dart';
import 'package:tieba_app/screens/thread_detail_screen.dart';

void main() {
  testWidgets('replying to a nested floor uses postId target', (
    WidgetTester tester,
  ) async {
    final provider = _FakeThreadProvider(
      const ThreadDetail(
        title: '帖子',
        firstFloor: Post(id: 1, content: '首楼'),
        posts: [
          Post(
            id: 10,
            content: '楼层内容',
            subPosts: [Post(id: 20, content: '楼中楼内容')],
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<ThreadProvider>.value(
        value: provider,
        child: MaterialApp(
          theme: ThemeData(useMaterial3: true),
          home: const ThreadDetailScreen(threadId: 99),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('回复').first);
    await tester.pump();

    expect(find.text('回复楼中楼…'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '收到');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pump();

    expect(provider.lastThreadId, isNull);
    expect(provider.lastPostId, 20);
    expect(provider.lastContent, '收到');
  });
}

class _FakeThreadProvider extends ThreadProvider {
  _FakeThreadProvider(this._threadDetail);

  final ThreadDetail _threadDetail;

  String? lastContent;
  int? lastThreadId;
  int? lastPostId;

  @override
  ThreadDetail? get threadDetail => _threadDetail;

  @override
  bool get isLoadingDetail => false;

  @override
  String? get detailError => null;

  @override
  Future<void> loadThreadDetail(int threadId, {int page = 1, int sort = 0}) {
    return Future.value();
  }

  @override
  Future<void> addComment(String content, {int? threadId, int? postId}) {
    lastContent = content;
    lastThreadId = threadId;
    lastPostId = postId;
    return Future.value();
  }
}
