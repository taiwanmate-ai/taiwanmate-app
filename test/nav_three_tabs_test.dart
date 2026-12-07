/// Tai co cau 07/12/2026: thanh dieu huong TINH GON con 3 tab Học · Luyện nói · Cá nhân (feature_flags.dart), KHONG xoa code.
///
/// Mac dinh (khong --dart-define):
///   1. dung 3 tab, dung thu tu, nhan "Luyện nói" (truoc la "AI Chat");
///   2. StatefulShellRoute co dung 3 branch: /learn, /chat, /profile (goBranch(index) khong lech tab);
///   3. '/home', '/translate', '/live', '/tools' KHONG nam trong thanh dieu huong, chi con la route chuyen huong
///      sang tab Học -> moi go('/home') cu (dang nhap, onboarding, nut "Ve trang chu"...) mo tab Học, khong loi.
/// Chay lai voi --dart-define=TM_HOME_TAB=true --dart-define=TM_TRANSLATE_TAB=true --dart-define=TM_LIVE_TAB=true
/// --dart-define=TM_TOOLS_TAB=true: 7 tab hien lai dung vi tri (test 2 tu kiem theo co).
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:chinesemate/app/router/app_router.dart';
import 'package:chinesemate/core/constants/feature_flags.dart';
import 'package:chinesemate/shared/widgets/main_shell.dart';

const _byLabel = {'Home': '/home', 'Dịch': '/translate', 'Học': '/learn', 'Luyện nói': '/chat', 'Live': '/live', 'Công cụ': '/tools', 'Cá nhân': '/profile', 'Cộng đồng': '/community'};
const _anyDefine = bool.hasEnvironment('TM_HOME_TAB') || bool.hasEnvironment('TM_TRANSLATE_TAB') || bool.hasEnvironment('TM_LIVE_TAB') || bool.hasEnvironment('TM_TOOLS_TAB');

StatefulShellRoute _shell() => appRouter.configuration.routes.whereType<StatefulShellRoute>().single;
List<String> _shellPaths() => [for (final b in _shell().branches) (b.routes.first as GoRoute).path];
List<GoRoute> _redirectRoutes() => appRouter.configuration.routes.whereType<GoRoute>().where((r) => r.redirect != null).toList();

void main() {
  test('mac dinh: dung 3 tab Hoc · Luyen noi · Ca nhan, dung thu tu', () {
    if (_anyDefine) return;
    expect(buildMainShellNavItems().map((i) => i.label).toList(), ['Học', 'Luyện nói', 'Cá nhân']);
    expect(_shellPaths(), ['/learn', '/chat', '/profile']);
    expect(kStartTabPath, '/learn');
    expect(kHiddenTabPaths, ['/home', '/translate', '/live', '/tools']);
  });

  test('so branch == so tab, tab i mo dung route (goBranch(index) khong lech)', () {
    final items = buildMainShellNavItems();
    final paths = _shellPaths();
    expect(paths.length, items.length);
    for (var i = 0; i < items.length; i++) {
      expect(paths[i], _byLabel[items[i].label], reason: 'tab $i "${items[i].label}"');
    }
    expect(items.any((i) => i.label == 'AI Chat'), isFalse, reason: 'nhan doi thanh "Luyện nói"');
  });

  test('tab an: KHONG co trong thanh dieu huong, chi con route chuyen huong', () {
    final shell = _shellPaths();
    final redirects = _redirectRoutes().map((r) => r.path).toSet();
    for (final p in kHiddenTabPaths) {
      expect(shell, isNot(contains(p)));
      expect(redirects, contains(p));
    }
  });

  testWidgets('go(duong dan tab an) -> mo tab Hoc (dung route that cua appRouter)', (tester) async {
    if (kHiddenTabPaths.isEmpty) return;
    final router = GoRouter(initialLocation: '/start', routes: [
      GoRoute(path: '/start', builder: (c, s) => const Text('START')),
      ..._redirectRoutes(),
      GoRoute(path: kStartTabPath, builder: (c, s) => const Text('TAB_HOC')),
    ]);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    for (final p in kHiddenTabPaths) {
      router.go('/start');
      await tester.pumpAndSettle();
      router.go(p);
      await tester.pumpAndSettle();
      expect(find.text('TAB_HOC'), findsOneWidget, reason: '$p phai mo tab Học');
    }
  });
}
