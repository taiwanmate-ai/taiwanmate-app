import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:chinesemate/core/network/dio_client.dart';
import 'package:chinesemate/features/lesson_v2/lesson_v2_api.dart';
import 'package:chinesemate/features/lesson_v2/lesson_v2_screen.dart';
import 'package:chinesemate/features/lesson_v2/question_card.dart';
import 'package:chinesemate/features/lesson_v2/situation/grammar_point_card.dart';
import 'package:chinesemate/features/profile/presentation/screens/profile_screen.dart' show VipScreen;

/// Thu vien ngu phap (CTO duyet 08/12, docs/grammar_library_design.md o backend). Sau co `grammar_library` (chi owner cho toi khi duyet).
/// Noi dung = diem ngu phap cua bai tinh huong (server gom luc chay). Free/VIP: server quyet (cung quy tac bai hoc), app chi hien.

typedef GrammarFetch = Future<Map<String, dynamic>> Function(String path);

class GrammarVipRequired implements Exception {}

const _titleStyle = TextStyle(fontFamily: 'NotoSansTC', color: kLessonDark, fontSize: 18, fontWeight: FontWeight.w800); // font dong goi san: khong phu thuoc Roboto tai tu mang

class GrammarLibraryApi {
  final GrammarFetch? fetchForTest;
  const GrammarLibraryApi({this.fetchForTest});

  Future<Map<String, dynamic>> _get(String path) async {
    final f = fetchForTest;
    if (f != null) return f(path);
    try {
      final r = await DioClient.instance.get(path);
      return Map<String, dynamic>.from(r.data as Map);
    } on DioException catch (e) {
      final d = e.response?.data;
      if (e.response?.statusCode == 403 && d is Map && d['detail'] is Map && (d['detail'] as Map)['code'] == 'VIP_REQUIRED') throw GrammarVipRequired();
      rethrow;
    }
  }

  Future<Map<String, dynamic>> list(String lang) => _get('/grammar/$lang');
  Future<Map<String, dynamic>> detail(String lang, String id) => _get('/grammar/$lang/${Uri.encodeComponent(id)}');
}

String learnInLabel(Map<String, dynamic> p) {
  final l = (p['learn_in'] as Map?) ?? const {};
  return 'Chặng ${l['stage_no'] ?? p['stage_no']} · Bài ${l['n'] ?? ''}';
}

/// Loc danh sach (tach rieng de test): [level] null = moi cap; [group] tinh ca nhom con; [query] tim trong ten, cong thuc, chuc nang.
List<Map<String, dynamic>> filterPoints(List<Map<String, dynamic>> points, List<Map<String, dynamic>> groups, {String? level, String? group, String query = ''}) {
  final parentOf = {for (final g in groups) g['id']: g['parent']};
  final q = query.trim().toLowerCase();
  return points.where((p) {
    if (level != null && p['level'] != level) return false;
    if (group != null && p['category'] != group && parentOf[p['category']] != group) return false;
    if (q.isEmpty) return true;
    return [p['title'], p['formula'], p['function']].any((s) => (s ?? '').toString().toLowerCase().contains(q));
  }).toList();
}

class GrammarLibraryScreen extends ConsumerStatefulWidget {
  final String language;
  final GrammarLibraryApi api;
  final LessonV2Api? lessonApi; // test hook
  const GrammarLibraryScreen({super.key, this.language = 'zh', this.api = const GrammarLibraryApi(), this.lessonApi});

  @override
  ConsumerState<GrammarLibraryScreen> createState() => _GrammarLibraryScreenState();
}

class _GrammarLibraryScreenState extends ConsumerState<GrammarLibraryScreen> {
  Map<String, dynamic>? _data;
  Object? _error;
  String? _level;
  String? _group;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final d = await widget.api.list(widget.language);
      if (mounted) setState(() => _data = d);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _open(Map<String, dynamic> p) async {
    if (p['locked'] == true) {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => const VipScreen()));
      return;
    }
    await Navigator.push(context, MaterialPageRoute(builder: (_) => GrammarPointScreen(
        language: widget.language, item: p, api: widget.api, lessonApi: widget.lessonApi ?? ref.read(lessonV2ApiProvider))));
    _load(); // co the vua hoc xong bai goc -> cap nhat ✓
  }

  Widget _chip(String label, bool on, VoidCallback onTap, Key key) => Padding(
        padding: const EdgeInsets.only(right: 6),
        child: ChoiceChip(key: key, label: Text(label), selected: on, onSelected: (_) => onTap(), selectedColor: kLessonPurple.withOpacity(0.15)),
      );

  Widget _tile(Map<String, dynamic> p) {
    final locked = p['locked'] == true;
    final learned = p['learned'] == true;
    return Card(
      key: Key('gl_item_${p['id']}'),
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        onTap: () => _open(p),
        title: Text('${p['title']}', style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if ((p['formula'] ?? '').toString().isNotEmpty) Text('${p['formula']}', style: const TextStyle(color: kLessonPurple, fontWeight: FontWeight.w700)),
          Text(learned ? '✓ Đã học' : 'Học trong ${learnInLabel(p)}', style: TextStyle(color: learned ? kLessonGreen : kLessonGrey, fontSize: 12)),
        ]),
        trailing: locked ? const Icon(Icons.lock_rounded, color: Color(0xFFFFB300), key: Key('gl_lock')) : const Icon(Icons.chevron_right_rounded),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    Widget body;
    if (_error != null) {
      body = Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('Không tải được thư viện ngữ pháp.'),
        TextButton(key: const Key('gl_retry'), onPressed: _load, child: const Text('Thử lại')),
      ]));
    } else if (d == null) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      final points = ((d['points'] as List?) ?? const []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      final groups = ((d['groups'] as List?) ?? const []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      final levels = {for (final p in points) p['level'] as String}.toList()..sort();
      final topGroups = groups.where((g) => g['parent'] == null).toList();
      final shown = filterPoints(points, groups, level: _level, group: _group, query: _query);
      body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: TextField(
            key: const Key('gl_search'),
            decoration: InputDecoration(hintText: 'Tìm: 了, so sánh, 把…', prefixIcon: const Icon(Icons.search), isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
            _chip('Mọi cấp', _level == null, () => setState(() => _level = null), const Key('gl_level_all')),
            for (final l in levels) _chip(l, _level == l, () => setState(() => _level = l), Key('gl_level_$l')),
          ]),
        ),
        SizedBox(
          height: 44,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
            _chip('Mọi nhóm', _group == null, () => setState(() => _group = null), const Key('gl_group_all')),
            for (final g in topGroups) _chip('${g['title']}', _group == g['id'], () => setState(() => _group = g['id'] as String), Key('gl_group_${g['id']}')),
          ]),
        ),
        Expanded(
          child: shown.isEmpty
              ? Center(child: Text(points.isEmpty ? 'Chưa có điểm ngữ pháp nào.' : 'Không tìm thấy.', key: const Key('gl_empty')))
              : ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
                  Text('${shown.length} điểm ngữ pháp', key: const Key('gl_count'), style: const TextStyle(color: kLessonGrey, fontSize: 12)),
                  const SizedBox(height: 6),
                  for (final p in shown) _tile(p),
                ]),
        ),
      ]);
    }
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FB),
      appBar: AppBar(title: const Text('Thư viện ngữ pháp', style: _titleStyle), backgroundColor: Colors.white, foregroundColor: kLessonDark, elevation: 0),
      body: body,
    );
  }
}

class GrammarPointScreen extends StatefulWidget {
  final String language;
  final Map<String, dynamic> item;
  final GrammarLibraryApi api;
  final LessonV2Api lessonApi;
  const GrammarPointScreen({super.key, required this.language, required this.item, required this.api, required this.lessonApi});

  @override
  State<GrammarPointScreen> createState() => _GrammarPointScreenState();
}

class _GrammarPointScreenState extends State<GrammarPointScreen> {
  Map<String, dynamic>? _d;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final d = await widget.api.detail(widget.language, widget.item['id'] as String);
      if (mounted) setState(() => _d = d);
    } on GrammarVipRequired {
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const VipScreen()));
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _openLesson(Map<String, dynamic> p) {
    final l = Map<String, dynamic>.from((p['learn_in'] as Map?) ?? const {});
    if (l['unit_id'] == null) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => LessonV2Screen(
        unitId: l['unit_id'] as String, title: l['title'] as String?, alreadyCompleted: p['learned'] == true)));
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FB),
      appBar: AppBar(title: Text('${widget.item['title']}', overflow: TextOverflow.ellipsis, style: _titleStyle), backgroundColor: Colors.white, foregroundColor: kLessonDark, elevation: 0),
      body: _failed
          ? Center(child: TextButton(key: const Key('gl_detail_retry'), onPressed: _load, child: const Text('Không tải được. Thử lại')))
          : d == null
              ? const Center(child: CircularProgressIndicator())
              : ListView(padding: const EdgeInsets.all(16), children: [
                  GrammarPointCard(index: 0, point: d, api: widget.lessonApi, label: d['learned'] == true ? '✓ Đã học · ${learnInLabel(d)}' : 'Học trong ${learnInLabel(d)}'),
                  if (((d['practice'] as List?) ?? const []).isNotEmpty)
                    ElevatedButton.icon(
                      key: const Key('gl_practice'),
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => GrammarPracticeScreen(
                          title: '${d['title']}', questions: ((d['practice'] as List)).map((e) => Map<String, dynamic>.from(e as Map)).toList(), api: widget.lessonApi))),
                      icon: const Icon(Icons.edit_note_rounded),
                      label: Text('Luyện tập (${(d['practice'] as List).length} câu)'),
                      style: ElevatedButton.styleFrom(backgroundColor: kLessonPurple, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                    ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    key: const Key('gl_open_lesson'),
                    onPressed: () => _openLesson(d),
                    icon: const Icon(Icons.menu_book_rounded),
                    label: Text('Về bài gốc: ${((d['learn_in'] as Map?) ?? const {})['title'] ?? ''}', overflow: TextOverflow.ellipsis),
                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  ),
                ]),
    );
  }
}

/// Luyen tap nhanh: lan luot cac cau (QuestionCard cua bai hoc), KHONG ghi tien do, KHONG goi AI.
class GrammarPracticeScreen extends StatefulWidget {
  final String title;
  final List<Map<String, dynamic>> questions;
  final LessonV2Api api;
  const GrammarPracticeScreen({super.key, required this.title, required this.questions, required this.api});

  @override
  State<GrammarPracticeScreen> createState() => _GrammarPracticeScreenState();
}

class _GrammarPracticeScreenState extends State<GrammarPracticeScreen> {
  late List<Map<String, dynamic>> _queue = List.of(widget.questions);
  final Set<int> _retried = {};
  int _i = 0;
  int _right = 0; // dung ngay lan dau
  int _round = 0;

  /// Sai -> cau do quay lai cuoi hang 1 lan (QuestionCard bao "Cau nay se quay lai sau it cau nua").
  void _done(bool correct, int ms) => setState(() {
        final isRetry = _i >= widget.questions.length;
        if (correct && !isRetry) _right++;
        if (!correct && !isRetry && _retried.add(_i)) _queue.add(_queue[_i]);
        _i++;
      });

  void _restart() => setState(() {
        _queue = List.of(widget.questions);
        _retried.clear();
        _i = 0;
        _right = 0;
        _round++;
      });

  @override
  Widget build(BuildContext context) {
    final n = widget.questions.length;
    final finished = _i >= _queue.length;
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FB),
      appBar: AppBar(title: Text('Luyện: ${widget.title}', overflow: TextOverflow.ellipsis, style: _titleStyle), backgroundColor: Colors.white, foregroundColor: kLessonDark, elevation: 0),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: finished
            ? Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('Đúng $_right/$n', key: const Key('gl_practice_result'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
                const SizedBox(height: 16),
                OutlinedButton(key: const Key('gl_practice_again'), onPressed: _restart, child: const Text('Làm lại')),
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Xong')),
              ])
            : SingleChildScrollView(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text('${_i + 1}/${_queue.length}', key: const Key('gl_practice_progress'), style: const TextStyle(color: kLessonGrey)),
                  const SizedBox(height: 12),
                  QuestionCard(key: ValueKey('gl_q_${_round}_$_i'), question: _queue[_i], api: widget.api, onDone: _done, isRetry: _i >= n, willReturn: _i < n),
                ]),
              ),
      ),
    );
  }
}
