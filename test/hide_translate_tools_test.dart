/// Tai co cau 07/12/2026: AN tab "Dịch" va tab "Công cụ" bang co luc build (feature_flags.dart), KHONG xoa code.
///
/// Mac dinh (khong --dart-define): ca 2 co tat ->
///   1. thanh dieu huong khong co 'Dịch' / 'Công cụ';
///   2. appRouter KHONG dang ky '/translate', '/tools' (man hinh khong bao gio mount, khong goi API);
///   3. so branch cua StatefulShellRoute == so item thanh dieu huong (goBranch(index) khong lech tab).
/// Chay lai voi --dart-define=TM_TRANSLATE_TAB=true --dart-define=TM_TOOLS_TAB=true: 2 tab hien lai dung vi tri.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:chinesemate/app/router/app_router.dart';
import 'package:chinesemate/core/constants/feature_flags.dart';
import 'package:chinesemate/shared/widgets/main_shell.dart';

List<String> _allPaths(List<RouteBase> routes) {
  final out = <String>[];
  for (final r in routes) {
    if (r is GoRoute) out.add(r.path);
    if (r is StatefulShellRoute) {
      for (final b in r.branches) {
        out.addAll(_allPaths(b.routes));
      }
    }
    out.addAll(_allPaths(r.routes));
  }
  return out;
}

StatefulShellRoute _shell() => appRouter.configuration.routes.whereType<StatefulShellRoute>().single;

void main() {
  test('mac dinh (khong --dart-define): ca 2 co tat', () {
    if (const bool.hasEnvironment('TM_TRANSLATE_TAB') || const bool.hasEnvironment('TM_TOOLS_TAB')) return;
    expect(kTranslateTabEnabled, isFalse);
    expect(kToolsTabEnabled, isFalse);
  });

  test('thanh dieu huong chi co tab Dich / Cong cu khi co bat', () {
    final labels = buildMainShellNavItems().map((i) => i.label).toList();
    expect(labels.contains('Dịch'), kTranslateTabEnabled);
    expect(labels.contains('Công cụ'), kToolsTabEnabled);
  });

  test('router chi dang ky /translate, /tools khi co bat', () {
    final paths = _allPaths(appRouter.configuration.routes);
    expect(paths.contains('/translate'), kTranslateTabEnabled);
    expect(paths.contains('/tools'), kToolsTabEnabled);
    for (final p in ['/home', '/learn', '/chat', '/live', '/profile']) {
      expect(paths, contains(p), reason: 'tab $p phai con');
    }
  });

  test('so branch == so tab va dung thu tu (goBranch(index) khong lech)', () {
    final items = buildMainShellNavItems();
    final branches = _shell().branches;
    expect(branches.length, items.length);
    const byLabel = {'Home': '/home', 'Dịch': '/translate', 'Học': '/learn', 'AI Chat': '/chat', 'Live': '/live', 'Công cụ': '/tools', 'Cá nhân': '/profile', 'Cộng đồng': '/community'};
    for (var i = 0; i < items.length; i++) {
      final first = branches[i].routes.first as GoRoute;
      expect(first.path, byLabel[items[i].label], reason: 'tab $i "${items[i].label}" phai mo dung route');
    }
  });
}
