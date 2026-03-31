import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tieba_app/main.dart';

void main() {
  const targetPlatforms = <TargetPlatform>{
    TargetPlatform.android,
    TargetPlatform.iOS,
    TargetPlatform.macOS,
    TargetPlatform.linux,
    TargetPlatform.windows,
  };

  testWidgets(
    'all supported material platforms use SourceHanSansSC',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});

      await tester.pumpWidget(const TiebaApp());

      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      final buttonTextStyle = app.theme?.filledButtonTheme.style?.textStyle
          ?.resolve(<WidgetState>{});

      expect(app.theme?.textTheme.titleMedium?.fontFamily, 'SourceHanSansSC');
      expect(app.theme?.textTheme.bodyMedium?.fontFamily, 'SourceHanSansSC');
      expect(buttonTextStyle?.fontFamily, 'SourceHanSansSC');
    },
    variant: TargetPlatformVariant(targetPlatforms),
  );

  testWidgets('app uses custom scroll behavior', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const TiebaApp());

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.scrollBehavior, isNotNull);
    expect(app.scrollBehavior, isNot(const MaterialScrollBehavior()));
  });
}
