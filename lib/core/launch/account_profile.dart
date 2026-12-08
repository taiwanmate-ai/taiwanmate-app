import 'package:dio/dio.dart';

import '../constants/api_constants.dart';
import '../network/dio_client.dart';

/// Tai khoan hien tai (GET /auth/me) + co ra mat (CTO 08/12).
///
/// Co ra mat nam o SERVER (`features` trong /auth/me, app/services/launch_flags.py): chi tai khoan owner
/// (LAUNCH_PREVIEW_ALLOWLIST) thay tinh nang moi cho toi khi owner duyet. Chua tai / loi mang / thieu truong
/// -> coi nhu TAT (giao dien cu, nguoi dung khac khong thay doi).
class AccountProfile {
  AccountProfile._();

  static Map<String, dynamic>? _me;
  static Future<Map<String, dynamic>> Function()? fetcherForTest;

  static Map<String, dynamic>? get me => _me;
  static void setMe(Object? data) => _me = data is Map ? Map<String, dynamic>.from(data) : null;
  static void clear() => _me = null;

  static bool feature(String name) {
    final f = _me?['features'];
    return f is Map && f[name] == true;
  }

  static String? get userType {
    final t = _me?['user_type'];
    return t is String && t.trim().isNotEmpty ? t.trim().toLowerCase() : null;
  }

  /// Tai khoan tre em (do server ghi). Dung de doi giong noi nhe nhang o moi man hinh.
  static bool get isKid => userType == 'kid';

  /// Co `kid_profile` bat ma tai khoan chua co user_type -> phai tra loi "Ban duoi 18 tuoi?" truoc.
  static bool get needsProfileSetup => feature('kid_profile') && userType == null;

  /// Loai nguoi dung cho man Chat (kid | student | adult | elder) lay tu TAI KHOAN.
  static String chatUserType() {
    switch (userType) {
      case 'kid':
        return 'kid';
      case 'adult':
      case 'worker':
        return 'adult';
      case 'elder':
        return 'elder';
      default:
        return 'student';
    }
  }

  static Future<Map<String, dynamic>?> refresh() async {
    try {
      final f = fetcherForTest;
      if (f != null) {
        _me = await f();
      } else {
        final r = await DioClient.instance.get(ApiConstants.me);
        setMe(r.data);
      }
    } catch (_) {
      // giu gia tri cu (neu co); loi mang khong chan dang nhap
    }
    return _me;
  }

  /// Sau dang nhap / dang ky: tai lai /auth/me roi chon trang dau tien.
  static Future<String> routeAfterAuth(String fallback) async {
    await refresh();
    return needsProfileSetup ? '/profile-setup' : fallback;
  }

  /// Ghi user_type len tai khoan. Tra ve null neu thanh cong, hoac thong bao loi tieng Viet.
  static Future<String?> saveUserType(String type, {Dio? dio}) async {
    try {
      final r = await (dio ?? DioClient.instance).put(ApiConstants.me, data: {'user_type': type});
      setMe(r.data);
      return null;
    } on DioException catch (e) {
      final d = e.response?.data;
      if (e.response?.statusCode == 403 && d is Map && d['detail'] is Map && d['detail']['code'] == 'KID_LOCKED') {
        return d['detail']['message'] as String? ?? 'Tài khoản trẻ em chỉ đổi được qua bộ phận hỗ trợ.';
      }
      return 'Chưa lưu được, kiểm tra mạng rồi thử lại nhé.';
    } catch (_) {
      return 'Chưa lưu được, kiểm tra mạng rồi thử lại nhé.';
    }
  }
}

/// Loi nhac cua Yuki o tab Hoc cho tai khoan tre em: khong "tao/may", khong trach moc.
String kidNudge(int hour, {required bool done, int reviewDue = 0}) {
  if (done) return 'Giỏi quá! Hôm nay bạn hoàn thành rồi 🎉';
  if (hour < 10) return 'Chào buổi sáng! Mình học vài từ nhé 🌞';
  if (hour < 14) return 'Bạn ơi, mình cùng học một chút nha 😊';
  if (hour < 20) return reviewDue > 0 ? 'Còn $reviewDue từ để ôn, mình ôn cùng nhau nha!' : 'Mình học thêm một chút nhé! 🌟';
  return 'Tối rồi, học ít thôi rồi đi ngủ sớm nha 😴';
}
