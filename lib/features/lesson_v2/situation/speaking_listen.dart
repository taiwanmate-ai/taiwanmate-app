import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:chinesemate/core/network/dio_client.dart';
import 'package:chinesemate/features/lesson_v2/question_card.dart';

/// "Máy nghe được" trong bước Nói theo (CTO duyệt 08/12, sau cờ `shadowing`). KHÔNG chấm điểm: chỉ cho xem máy nghe ra chữ gì
/// và chữ nào khác câu mẫu. Câu mẫu do server chọn theo (bài, số thứ tự câu). Trẻ em: server trả enabled=false -> không có nút.

class SpeakingListenError implements Exception {
  final String message;
  SpeakingListenError(this.message);
  @override
  String toString() => message;
}

abstract class SpeakingListenApi {
  /// {"enabled": bool, "limit", "remaining"} — lỗi mạng -> enabled=false (ẩn nút, bài vẫn chạy).
  Future<Map<String, dynamic>> status();
  Future<Map<String, dynamic>> transcribe({required String unitId, required int line, required String base64Audio, required String mime});
}

class HttpSpeakingListenApi implements SpeakingListenApi {
  const HttpSpeakingListenApi();

  @override
  Future<Map<String, dynamic>> status() async {
    try {
      final r = await DioClient.instance.get('/speaking/status');
      return Map<String, dynamic>.from(r.data as Map);
    } catch (_) {
      return {'enabled': false};
    }
  }

  @override
  Future<Map<String, dynamic>> transcribe({required String unitId, required int line, required String base64Audio, required String mime}) async {
    final ext = mime.contains('mp4') ? 'm4a' : 'webm';
    final form = FormData.fromMap({
      'unit_id': unitId,
      'line': '$line',
      'consent': 'true',
      'audio': MultipartFile.fromBytes(base64Decode(base64Audio), filename: 'speech.$ext'),
    });
    try {
      final r = await DioClient.instance.post('/speaking/transcribe', data: form);
      return Map<String, dynamic>.from(r.data as Map);
    } on DioException catch (e) {
      final d = e.response?.data;
      final detail = d is Map ? d['detail'] : null;
      if (detail is Map && detail['message'] is String) throw SpeakingListenError(detail['message'] as String);
      throw SpeakingListenError('Máy chưa nghe được lúc này. Bạn vẫn ghi âm và nghe lại được.');
    }
  }
}

/// Đồng ý gửi bản ghi — hỏi 1 lần trên mỗi thiết bị, TRƯỚC lần gửi đầu tiên.
abstract class VoiceConsentStore {
  Future<bool> get();
  Future<void> set();
}

class SecureVoiceConsentStore implements VoiceConsentStore {
  static const _key = 'speaking_voice_consent_v1';
  const SecureVoiceConsentStore();
  @override
  Future<bool> get() async {
    try {
      return (await const FlutterSecureStorage().read(key: _key)) == 'yes';
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> set() async {
    try {
      await const FlutterSecureStorage().write(key: _key, value: 'yes');
    } catch (_) {}
  }
}

const kVoiceConsentText = 'Khi bạn bấm "Máy nghe được", bản ghi câu vừa nói được gửi lên máy chủ TaiwanMate và dịch vụ nhận dạng giọng nói '
    'của OpenAI để chuyển thành chữ. Máy chủ KHÔNG lưu bản ghi; chỉ đếm số lượt dùng. Không chấm điểm. '
    'Bạn có thể không dùng nút này — ghi âm và nghe lại vẫn chỉ ở trên thiết bị.';

Future<bool> askVoiceConsent(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('Gửi bản ghi để máy nghe?'),
      content: const Text(kVoiceConsentText, key: Key('speaking_consent_text')),
      actions: [
        TextButton(key: const Key('speaking_consent_no'), onPressed: () => Navigator.pop(c, false), child: const Text('Không')),
        ElevatedButton(key: const Key('speaking_consent_yes'), onPressed: () => Navigator.pop(c, true), child: const Text('Đồng ý')),
      ],
    ),
  );
  return ok == true;
}

Color _stateColor(String? s) => switch (s) {
      'ok' => kLessonGreen,
      'tone' => const Color(0xFFFF9800),
      'diff' => kLessonRed,
      _ => kLessonGrey,
    };

/// Kết quả "máy nghe được": câu mẫu tô màu từng chữ + chữ/pinyin máy nghe ra. Không có điểm.
class HeardResultView extends StatelessWidget {
  final Map<String, dynamic> result;
  const HeardResultView({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    if (result['status'] != 'heard') {
      return const Padding(
        padding: EdgeInsets.only(top: 10),
        child: Text('Máy chưa nghe rõ. Thử nói to, gần micro hơn nhé.', key: Key('speaking_unheard'), textAlign: TextAlign.center, style: TextStyle(color: kLessonGrey)),
      );
    }
    final tokens = ((result['tokens'] as List?) ?? const []).cast<Map>();
    final extra = ((result['extra'] as List?) ?? const []).join();
    return Container(
      key: const Key('speaking_heard'),
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: const Color(0xFFF3F4FF), borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('MÁY NGHE ĐƯỢC', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: kLessonPurple, letterSpacing: 0.5)),
        Text('${result['heard_text'] ?? ''}', key: const Key('speaking_heard_text'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        Text('${result['heard_pinyin'] ?? ''}', style: const TextStyle(color: kLessonGrey)),
        const SizedBox(height: 8),
        const Text('So với câu mẫu', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: kLessonGrey)),
        Wrap(children: [
          for (var i = 0; i < tokens.length; i++)
            Text('${tokens[i]['char']}', key: Key('speaking_tok_${i}_${tokens[i]['state']}'),
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: _stateColor(tokens[i]['state'] as String?),
                    decoration: tokens[i]['state'] == 'missing' ? TextDecoration.lineThrough : null)),
        ]),
        if (extra.isNotEmpty) Text('Máy nghe thêm: $extra', style: const TextStyle(color: kLessonGrey, fontSize: 12)),
        const SizedBox(height: 6),
        Text(result['same'] == true ? 'Máy nghe giống hệt câu mẫu.' : 'Xanh: giống · Cam: có thể khác thanh · Đỏ: khác âm · Gạch: máy không nghe thấy',
            style: const TextStyle(fontSize: 12, color: kLessonGrey)),
        const Text('Đây là những gì máy nghe được, không phải điểm phát âm.', style: TextStyle(fontSize: 11, color: kLessonGrey, fontStyle: FontStyle.italic)),
      ]),
    );
  }
}
