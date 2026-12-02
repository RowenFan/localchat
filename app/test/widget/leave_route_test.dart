import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/util/ui/leave_route.dart';

void main() {
  Future<BuildContext> pushSecond(WidgetTester tester, NavigatorState navigator) async {
    late BuildContext secondContext;
    unawaited(
      navigator.push(
        MaterialPageRoute<void>(
          builder: (context) {
            secondContext = context;
            return const Text('second');
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    return secondContext;
  }

  testWidgets('leaving twice (button and post-frame rebuild) pops only the own route', (tester) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(MaterialApp(navigatorKey: navigatorKey, home: const Text('home')));
    final second = await pushSecond(tester, navigatorKey.currentState!);

    leaveRoute(second);
    // The page is still mounted during its exit animation and asks again.
    await tester.pump();
    leaveRoute(second);
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget, reason: 'the root route must survive a repeated leave');
    expect(find.text('second'), findsNothing);
  });

  testWidgets('a route covered by another one is removed without popping the top', (tester) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(MaterialApp(navigatorKey: navigatorKey, home: const Text('home')));
    final second = await pushSecond(tester, navigatorKey.currentState!);
    unawaited(navigatorKey.currentState!.push(MaterialPageRoute<void>(builder: (_) => const Text('third'))));
    await tester.pumpAndSettle();

    leaveRoute(second);
    await tester.pumpAndSettle();

    expect(find.text('third'), findsOneWidget);
    navigatorKey.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
  });
}
