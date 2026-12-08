import 'package:flutter/material.dart';
import 'package:chinesemate/features/lesson_v2/lesson_v2_api.dart';
import 'package:chinesemate/features/lesson_v2/question_card.dart';
import 'package:chinesemate/features/lesson_v2/situation/tone_text.dart';

/// The 1 diem ngu phap 6 phan (chuc nang, cau truc, phu dinh, cau hoi, cap de nham, loi nguoi Viet).
/// DUNG CHUNG: buoc ngu phap trong bai tinh huong + thu vien ngu phap (CTO 08/12) — sua 1 cho, 2 noi cung doi.
class GrammarPointCard extends StatelessWidget {
  final int index;
  final Map<String, dynamic> point;
  final LessonV2Api api;
  /// Nhan nho phia tren tieu de; mac dinh "Diem chinh"/"Diem phu" theo [index].
  final String? label;
  const GrammarPointCard({super.key, required this.index, required this.point, required this.api, this.label});

  Widget _audioIcon(LessonV2Api api, dynamic audio, {double size = 22}) => IconButton(
        visualDensity: VisualDensity.compact,
        iconSize: size,
        onPressed: audio == null ? null : () => api.playAudio(audio is Map ? Map<String, dynamic>.from(audio) : null),
        icon: const Icon(Icons.volume_up_rounded, color: kLessonPurple),
      );

  Widget _ex(Map e, Map<String, dynamic> audioBy, {bool wrong = false}) {
    final zh = (e['zh'] ?? e['right'] ?? e['wrong'] ?? '') as String;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(zh, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: wrong ? kLessonRed : kLessonDark, decoration: wrong ? TextDecoration.lineThrough : null)),
          if ((e['pinyin'] as String?)?.isNotEmpty == true) PinyinText(e['pinyin'] as String, fontSize: 13),
          if ((e['vi'] as String?)?.isNotEmpty == true) Text(e['vi'] as String, style: const TextStyle(color: kLessonGrey, fontSize: 13)),
        ])),
        if (!wrong) _audioIcon(api, audioBy[zh] ?? {'type': 'audio', 'text': zh, 'lang': 'zh-TW'}),
      ]),
    );
  }

  Widget _sec(String title, Key key, List<Widget> children) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(key: key, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: kLessonPurple, letterSpacing: 0.5)),
          const SizedBox(height: 2),
          ...children,
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final i = index;
    final p = point;
    final audioBy = <String, dynamic>{for (final a in (p['examples_audio'] as List? ?? const [])) (a['zh'] as String): a['audio']};
    final st = Map<String, dynamic>.from((p['structures'] as Map?) ?? const {});
    final ng = Map<String, dynamic>.from((p['negation'] as Map?) ?? const {});
    final qs = Map<String, dynamic>.from((p['questions'] as Map?) ?? const {});
    final contrasts = (p['usage_contrasts'] as List? ?? const []).cast<Map>();
    final mistakes = (p['mistakes'] as List? ?? const []).cast<Map>();
    return Container(
      key: Key('grammar_point_$i'),
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: i == 0 ? kLessonPurple.withOpacity(0.4) : const Color(0xFFE0E3F0))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label ?? (i == 0 ? 'Điểm chính' : 'Điểm phụ'), style: const TextStyle(fontSize: 11, color: kLessonGrey, fontWeight: FontWeight.w700)),
        Text(p['title'] as String? ?? '', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
        _sec('1 · CHỨC NĂNG', Key('gp${i}_function'), [Text(p['function'] as String? ?? '')]),
        _sec('2 · CẤU TRÚC', Key('gp${i}_structure'), [
          Text(st['formula'] as String? ?? '', style: const TextStyle(fontSize: 18, color: kLessonPurple, fontWeight: FontWeight.w800)),
          for (final e in ((st['examples'] as List?) ?? const []).cast<Map>()) _ex(e, audioBy),
        ]),
        _sec('3 · PHỦ ĐỊNH', Key('gp${i}_negation'), [
          Text(ng['rule'] as String? ?? ''),
          for (final e in ((ng['examples'] as List?) ?? const []).cast<Map>()) _ex(e, audioBy),
        ]),
        _sec('4 · CÂU HỎI', Key('gp${i}_questions'), [
          Text(qs['rule'] as String? ?? ''),
          for (final e in ((qs['examples'] as List?) ?? const []).cast<Map>()) _ex(e, audioBy),
        ]),
        if (contrasts.isNotEmpty)
          _sec('5 · CẶP DỄ NHẦM', Key('gp${i}_contrast'), [
            for (final c in contrasts) ...[
              Container(
                margin: const EdgeInsets.only(top: 6),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: const Color(0xFFF3F4FF), borderRadius: BorderRadius.circular(10)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${(c['a'] as Map)['label']}', style: const TextStyle(fontSize: 11, color: kLessonGrey, fontWeight: FontWeight.w700)),
                  _ex(c['a'] as Map, audioBy),
                  const Divider(height: 14),
                  Text('${(c['b'] as Map)['label']}', style: const TextStyle(fontSize: 11, color: kLessonGrey, fontWeight: FontWeight.w700)),
                  _ex(c['b'] as Map, audioBy),
                  const SizedBox(height: 6),
                  Text('${c['note']}', style: const TextStyle(color: kLessonDark, fontSize: 13)),
                ]),
              ),
            ],
          ]),
        _sec('6 · LỖI NGƯỜI VIỆT HAY MẮC', Key('gp${i}_mistakes'), [
          for (final m in mistakes) ...[
            Padding(padding: const EdgeInsets.only(top: 6), child: Text('✗ ${m['wrong']}', style: const TextStyle(fontSize: 18, color: kLessonRed, fontWeight: FontWeight.w700))),
            Row(children: [
              Expanded(child: Text('✓ ${m['right']}', style: const TextStyle(fontSize: 18, color: kLessonGreen, fontWeight: FontWeight.w700))),
              _audioIcon(api, audioBy['${m['right']}'] ?? {'type': 'audio', 'text': m['right'], 'lang': 'zh-TW'}),
            ]),
            Text('${m['why']}', style: const TextStyle(color: kLessonGrey, fontSize: 13)),
          ],
        ]),
      ]),
    );
  }
}
