// CTO 08/12 — phan 3 thu vien ngu phap (app): danh sach + loc + chi tiet (card dung chung) + luyen tap + khoa VIP.
import 'package:chinesemate/core/launch/account_profile.dart';
import 'package:chinesemate/features/grammar_library/grammar_library_screen.dart';
import 'package:chinesemate/features/lesson_v2/lesson_v2_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Api implements LessonV2Api {
  @override
  Future<void> playAudio(Map<String, dynamic>? a) async {}
  @override
  Future<Map<String, dynamic>> fetchSession(String unitId) => throw UnimplementedError();
  @override
  Future<Map<String, dynamic>> submitAnswers(String unitId, Map<String, dynamic> body) => throw UnimplementedError();
  @override
  Future<void> reportQuestion(String questionId, {String? reason}) async {}
  @override
  Future<Map<String, dynamic>> submitGame(int matched, int misses) => throw UnimplementedError();
}

Map<String, dynamic> pt(String id, String title, {String level = 'A1', String cat = 'expressions', bool locked = false, bool learned = false, int stage = 1}) => {
      'id': id, 'language': 'zh', 'level': level, 'stage': stage, 'stage_no': stage, 'category': cat, 'title': title, 'formula': 'A + $title',
      'function': 'Chức năng của $title', 'free': !locked, 'locked': locked, 'learned': learned,
      'learn_in': {'unit_id': 'u-$id', 'stage_no': stage, 'n': 3, 'title': 'Bài $title', 'level': level}, 'sources': [],
    };

final groups = [
  {'id': 'expressions', 'title': 'Cách nói thường dùng', 'parent': null},
  {'id': 'comparison', 'title': 'So sánh', 'parent': null},
  {'id': 'comparison_bi', 'title': '比', 'parent': 'comparison'},
];

final listData = {
  'language': 'zh', 'enabled': true, 'groups': groups,
  'points': [
    pt('zh:s1u1p0', '是', learned: true),
    pt('zh:s1u2p0', '的'),
    pt('zh:s2u7p0', '比', cat: 'comparison_bi', locked: true, stage: 2),
    pt('zh:s7u1p0', '了', level: 'A2', locked: true, stage: 7),
  ],
};

Map<String, dynamic> q(String id, String right) => {
      'id': id, 'kind': 'pick_grammatical', 'word_id': null, 'reportable': false,
      'payload': {'prompt': 'Chọn câu đúng ngữ pháp', 'stem': {'type': 'text', 'text': 'Câu nào đúng?'},
        'options': [{'id': 'a', 'text': right}, {'id': 'b', 'text': 'sai 1'}, {'id': 'c', 'text': 'sai 2'}], 'answer': 'a', 'explain': 'ok'},
    };

Future<void> pumpLib(WidgetTester t, GrammarFetch fetch) async {
  t.view.physicalSize = const Size(900, 2400);
  t.view.devicePixelRatio = 1.5;
  addTearDown(t.view.reset);
  await t.pumpWidget(ProviderScope(child: MaterialApp(home: GrammarLibraryScreen(api: GrammarLibraryApi(fetchForTest: fetch), lessonApi: _Api()))));
  await t.pumpAndSettle();
}

void main() {
  test('filterPoints: cap, nhom (gom nhom con), tim kiem', () {
    final pts = (listData['points'] as List).cast<Map<String, dynamic>>();
    expect(filterPoints(pts, groups).length, 4);
    expect(filterPoints(pts, groups, level: 'A2').map((p) => p['id']), ['zh:s7u1p0']);
    expect(filterPoints(pts, groups, group: 'comparison').map((p) => p['id']), ['zh:s2u7p0']);
    expect(filterPoints(pts, groups, query: 'chức năng của 的').map((p) => p['id']), ['zh:s1u2p0']);
    expect(filterPoints(pts, groups, query: 'không có'), isEmpty);
  });

  testWidgets('Danh sach: dem, ✓ da hoc, "Hoc trong", khoa VIP, loc + tim', (t) async {
    await pumpLib(t, (path) async => listData);
    expect(find.text('4 điểm ngữ pháp'), findsOneWidget);
    expect(find.text('✓ Đã học'), findsOneWidget);
    expect(find.text('Học trong Chặng 1 · Bài 3'), findsOneWidget);
    expect(find.byKey(const Key('gl_lock')), findsNWidgets(2));
    await t.tap(find.byKey(const Key('gl_level_A2')));
    await t.pumpAndSettle();
    expect(find.text('1 điểm ngữ pháp'), findsOneWidget);
    await t.tap(find.byKey(const Key('gl_level_all')));
    await t.tap(find.byKey(const Key('gl_group_comparison')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('gl_item_zh:s2u7p0')), findsOneWidget);
    await t.tap(find.byKey(const Key('gl_group_all')));
    await t.enterText(find.byKey(const Key('gl_search')), 'xyz');
    await t.pumpAndSettle();
    expect(find.byKey(const Key('gl_empty')), findsOneWidget);
  });

  testWidgets('Chi tiet: card 6 phan dung chung + luyen tap (sai -> quay lai 1 lan, diem = dung lan dau)', (t) async {
    final calls = <String>[];
    await pumpLib(t, (path) async {
      calls.add(path);
      if (path == '/grammar/zh') return listData;
      return {
        ...pt('zh:s1u2p0', '的'),
        'structures': {'formula': 'A 的 B', 'examples': [{'zh': '我的書', 'vi': 'sách của tôi'}]},
        'negation': {'rule': 'không có', 'examples': []}, 'questions': {'rule': '誰的?', 'examples': []},
        'usage_contrasts': [], 'mistakes': [{'wrong': '我書的', 'right': '我的書', 'why': 'thứ tự'}],
        'practice': [q('gl:1', 'đúng 1'), q('gl:2', 'đúng 2')],
      };
    });
    await t.tap(find.byKey(const Key('gl_item_zh:s1u2p0')));
    await t.pumpAndSettle();
    expect(calls.last, '/grammar/zh/${Uri.encodeComponent('zh:s1u2p0')}');
    expect(find.byKey(const Key('gp0_structure')), findsOneWidget);
    expect(find.byKey(const Key('gp0_mistakes')), findsOneWidget);
    expect(find.text('Học trong Chặng 1 · Bài 3'), findsOneWidget);
    expect(find.byKey(const Key('gl_open_lesson')), findsOneWidget);
    await t.tap(find.byKey(const Key('gl_practice')));
    await t.pumpAndSettle();
    expect(find.text('1/2'), findsOneWidget);
    await t.tap(find.byKey(const Key('lesson_opt_b'))); // sai
    await t.pumpAndSettle();
    expect(find.text('Câu này sẽ quay lại sau ít câu nữa.'), findsOneWidget);
    await t.tap(find.byKey(const Key('lesson_next_btn')));
    await t.pumpAndSettle();
    expect(find.text('2/3'), findsOneWidget); // cau sai quay lai cuoi hang
    await t.tap(find.byKey(const Key('lesson_opt_a')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('lesson_next_btn')));
    await t.pumpAndSettle();
    expect(find.text('3/3'), findsOneWidget);
    await t.tap(find.byKey(const Key('lesson_opt_b'))); // lan hoi lai van sai -> khong quay lai nua, khong hua
    await t.pumpAndSettle();
    expect(find.text('Câu này sẽ quay lại sau ít câu nữa.'), findsNothing);
    await t.tap(find.byKey(const Key('lesson_next_btn')));
    await t.pumpAndSettle();
    expect(find.text('Đúng 1/2'), findsOneWidget);
  });

  testWidgets('Loi tai -> nut thu lai', (t) async {
    var fail = true;
    await pumpLib(t, (path) async {
      if (fail) throw Exception('mang');
      return listData;
    });
    expect(find.byKey(const Key('gl_retry')), findsOneWidget);
    fail = false;
    await t.tap(find.byKey(const Key('gl_retry')));
    await t.pumpAndSettle();
    expect(find.text('4 điểm ngữ pháp'), findsOneWidget);
  });

  test('Loi vao tab Hoc chi hien khi co grammar_library', () {
    AccountProfile.setMe({'features': {'grammar_library': false}});
    expect(AccountProfile.feature('grammar_library'), isFalse);
    AccountProfile.setMe({'features': {'grammar_library': true}});
    expect(AccountProfile.feature('grammar_library'), isTrue);
    AccountProfile.clear();
  });
}
