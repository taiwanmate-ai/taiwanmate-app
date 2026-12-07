/// feature_flags.dart — co hang so BAT/TAT tinh nang don gian, KHONG xoa
/// code lien quan (2026-08-31).
///
/// Muc dich: cho phep an/hien 1 tinh nang CHUA san sang/tam ngung ma
/// KHONG can xoa/viet lai code — chi doi gia tri `true`/`false` roi
/// build lai. Dat cac cot rieng le (giong tinh than premium_model_access
/// o backend: moi flag 1 hang so RIENG, KHONG gop chung enum/map) de
/// de theo doi tung tinh nang doc lap.
library;

/// Tab "Cộng đồng" o thanh dieu huong duoi cung (xem main_shell.dart +
/// app_router.dart) — dat false de AN HOAN TOAN khoi UI (khong chi mo/
/// khong hien BottomNavigationBarItem) VA khong dang ky StatefulShellBranch/
/// GoRoute tuong ung trong appRouter, dam bao CommunityScreen KHONG BAO
/// GIO duoc mount/goi API (/community/posts, /community/sos...) khi cờ
/// nay tat, du user co the nao co gang dieu huong toi.
const bool kCommunityTabEnabled = false;

/// TINH GON thanh dieu huong (tai co cau 07/12/2026): con 3 tab Học · Luyện nói (AI Chat) · Cá nhân.
/// 4 tab Home, Dịch, Live, Công cụ TAM AN bang co luc build — KHONG xoa code. Bat lai tung tab:
///   --dart-define=TM_HOME_TAB=true / TM_TRANSLATE_TAB=true / TM_LIVE_TAB=true / TM_TOOLS_TAB=true
/// (mac dinh false = an). Tat thi:
///   - khong co BottomNavigationBarItem (main_shell.dart) va khong co branch trong StatefulShellRoute (app_router.dart);
///   - duong dan cu cua tab ('/home', '/translate', '/live', '/tools') CHI con la route chuyen huong sang kStartTabPath
///     (moi `go('/home')` cu — dang nhap, dang ky, onboarding, nut "Ve trang chu"... — mo tab Học, khong loi khong tim thay trang);
///   - bo qua chuyen huong "chia se van ban vao app de dich" (main.dart).
/// Backend co cong tac tuong ung: API chi 4 tab nay dung tra 410 "Tính năng đã ngừng".
const bool kHomeTabEnabled = bool.fromEnvironment('TM_HOME_TAB', defaultValue: false);
const bool kTranslateTabEnabled = bool.fromEnvironment('TM_TRANSLATE_TAB', defaultValue: false);
const bool kLiveTabEnabled = bool.fromEnvironment('TM_LIVE_TAB', defaultValue: false);
const bool kToolsTabEnabled = bool.fromEnvironment('TM_TOOLS_TAB', defaultValue: false);

/// Tab mo dau sau dang nhap / khi duong dan cua tab bi an duoc goi.
const String kStartTabPath = kHomeTabEnabled ? '/home' : '/learn';

/// Duong dan cua cac tab dang AN -> chuyen huong sang kStartTabPath (dang ky trong app_router.dart).
const List<String> kHiddenTabPaths = [
  if (!kHomeTabEnabled) '/home',
  if (!kTranslateTabEnabled) '/translate',
  if (!kLiveTabEnabled) '/live',
  if (!kToolsTabEnabled) '/tools',
];
