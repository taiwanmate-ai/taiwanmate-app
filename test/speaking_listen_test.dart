// CTO 08/12 — phan 4 Noi theo ban ra mat: 1x/0,75x, mau <-> minh, "May nghe duoc" (khong cham diem), hoi dong y truoc lan gui dau, tre em/ngoai co khong co nut.
import 'package:chinesemate/features/lesson_v2/lesson_v2_api.dart';
import 'package:chinesemate/features/lesson_v2/situation/situation_steps.dart';
import 'package:chinesemate/features/lesson_v2/situation/speaking_listen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Api implements LessonV2Api {
  final played = <Map<String, dynamic>>[];
  @override
  Future<void> playAudio(Map<String, dynamic>? a) async => played.add(Map<String, dynamic>.from(a ?? const {}));
  @override
  Future<Map<String, dynamic>> fetchSession(String unitId) => throw UnimplementedError();
  @override
  Future<Map<String, dynamic>> submitAnswers(String unitId, Map<String, dynamic> body) => throw UnimplementedError();
  @override
  Future<void> reportQuestion(String questionId, {String? reason}) async {}
  @override
  Future<Map<String, dynamic>> submitGame(int matched, int misses) => throw UnimplementedError();
}

class _Listen implements SpeakingListenApi {
  final bool enabled;
  final calls = <Map<String, dynamic>>[];
  Object? fail;
  _Listen(this.enabled);
  @override
  Future<Map<String, dynamic>> status() async => {'enabled': enabled, 'limit': 15, 'remaining': 15};
  @override
  Future<Map<String, dynamic>> transcribe({required String unitId, required int line, required String base64Audio, required String mime}) async {
    calls.add({'unit': unitId, 'line': line, 'audio': base64Audio});
    if (fail != null) throw fail!;
    return {
      'status': 'heard', 'heard_text': '我想住房子', 'heard_pinyin': 'wǒ xiǎng zhù fáng zi', 'same': false, 'extra': [],
      'tokens': [
        {'char': '我', 'state': 'ok'}, {'char': '想', 'state': 'ok'}, {'char': '租', 'state': 'diff'}, {'char': '房', 'state': 'ok'}, {'char': '子', 'state': 'tone'},
      ],
    };
  }
}

class _Consent implements VoiceConsentStore {
  bool value;
  _Consent(this.value);
  @override
  Future<bool> get() async => value;
  @override
  Future<void> set() async => value = true;
}

final step = {
  'type': 'speaking',
  'privacy': 'Không chấm điểm; bản ghi chỉ ở trên thiết bị của bạn, không tải lên.',
  'lines': [
    {'zh': '我想租房子。', 'pinyin': 'wǒ xiǎng zū fángzi', 'vi': 'Tôi muốn thuê nhà.', 'audio': {'type': 'audio', 'url': '/a.mp3', 'text': '我想租房子。'}},
    {'zh': '房租多少錢？', 'pinyin': '', 'vi': '', 'audio': {'type': 'audio', 'url': '/b.mp3', 'text': '房租多少錢？'}},
  ],
};

Future<_Api> pump(WidgetTester t, {required _Listen listen, required _Consent consent, String? unitId = 'u1', String? take = 'QUJD'}) async {
  t.view.physicalSize = const Size(900, 1800);
  t.view.devicePixelRatio = 1.5;
  addTearDown(t.view.reset);
  final api = _Api();
  await t.pumpWidget(MaterialApp(home: Scaffold(body: Padding(padding: const EdgeInsets.all(16), child: SpeakingStep(
      step: step, api: api, onFinished: () {}, unitId: unitId, listen: listen, consent: consent, debugTake: take, forceListenCheck: true)))));
  await t.pumpAndSettle();
  return api;
}

void main() {
  testWidgets('Toc do 0,75x ap cho nghe mau', (t) async {
    final api = await pump(t, listen: _Listen(false), consent: _Consent(false));
    await t.tap(find.byKey(const Key('speaking_listen')));
    await t.tap(find.byKey(const Key('speaking_rate_075')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('speaking_listen')));
    await t.pumpAndSettle();
    expect(api.played.map((a) => a['rate']), [1.0, 0.75]);
    expect(api.played.last['url'], '/a.mp3');
  });

  testWidgets('Ngoai co / tre em (server enabled=false): khong co nut May nghe, giu cau quyen rieng tu cu', (t) async {
    await pump(t, listen: _Listen(false), consent: _Consent(false));
    expect(find.byKey(const Key('speaking_machine')), findsNothing);
    expect(find.text('Không chấm điểm; bản ghi chỉ ở trên thiết bị của bạn, không tải lên.'), findsOneWidget);
    expect(find.byKey(const Key('speaking_alternate')), findsOneWidget);
  });

  testWidgets('Hoi dong y truoc lan gui dau; tu choi -> khong gui', (t) async {
    final listen = _Listen(true);
    final consent = _Consent(false);
    await pump(t, listen: listen, consent: consent);
    expect(find.textContaining('chỉ gửi đi khi bạn bấm'), findsOneWidget);
    await t.tap(find.byKey(const Key('speaking_machine')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('speaking_consent_text')), findsOneWidget);
    await t.tap(find.byKey(const Key('speaking_consent_no')));
    await t.pumpAndSettle();
    expect(listen.calls, isEmpty);
    expect(consent.value, isFalse);
    await t.tap(find.byKey(const Key('speaking_machine')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('speaking_consent_yes')));
    await t.pumpAndSettle();
    expect(consent.value, isTrue);
    expect(listen.calls.single, {'unit': 'u1', 'line': 0, 'audio': 'QUJD'});   // gui (bai, so thu tu cau) — khong gui cau mau
    expect(find.byKey(const Key('speaking_heard_text')), findsOneWidget);
    expect(find.byKey(const Key('speaking_tok_2_diff')), findsOneWidget);
    expect(find.byKey(const Key('speaking_tok_4_tone')), findsOneWidget);
    expect(find.textContaining('không phải điểm'), findsOneWidget);
    // lan 2: da dong y -> khong hoi lai
    await t.tap(find.byKey(const Key('speaking_machine')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('speaking_consent_text')), findsNothing);
    expect(listen.calls.length, 2);
  });

  testWidgets('Het luot / loi -> bao than thien, bai van di tiep', (t) async {
    final listen = _Listen(true)..fail = SpeakingListenError('Hôm nay bạn đã dùng hết 15 lượt máy nghe. Bạn vẫn ghi âm và nghe lại được.');
    var done = false;
    t.view.physicalSize = const Size(900, 1800);
    t.view.devicePixelRatio = 1.5;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(home: Scaffold(body: SpeakingStep(step: step, api: _Api(), onFinished: () => done = true, unitId: 'u1', listen: listen,
        consent: _Consent(true), debugTake: 'QUJD', forceListenCheck: true))));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('speaking_machine')));
    await t.pumpAndSettle();
    expect(find.textContaining('hết 15 lượt'), findsOneWidget);
    await t.tap(find.byKey(const Key('speaking_next')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('speaking_next')));
    await t.pumpAndSettle();
    expect(done, isTrue);
  });

  testWidgets('Chua ghi am -> nut Mau<->minh va May nghe tat', (t) async {
    await pump(t, listen: _Listen(true), consent: _Consent(true), take: null);
    expect(t.widget<OutlinedButton>(find.byKey(const Key('speaking_alternate'))).onPressed, isNull);
    expect(t.widget<OutlinedButton>(find.byKey(const Key('speaking_machine'))).onPressed, isNull);
  });

  testWidgets('Khong biet bai (unitId null) -> khong hoi server, khong co nut', (t) async {
    await pump(t, listen: _Listen(true), consent: _Consent(true), unitId: null);
    expect(find.byKey(const Key('speaking_machine')), findsNothing);
  });
}
