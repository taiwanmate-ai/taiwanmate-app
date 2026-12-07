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

/// Tab "Dịch" va tab "Công cụ" (tai co cau 07/12/2026) — TAM AN, KHONG xoa code.
/// Bat lai luc build: --dart-define=TM_TRANSLATE_TAB=true / --dart-define=TM_TOOLS_TAB=true
/// (bien moi truong luc build; mac dinh false = an). Tat thi:
///   - khong co BottomNavigationBarItem (main_shell.dart) VA khong dang ky branch/route
///     '/translate', '/tools' (app_router.dart) -> TranslateScreen / ToolsScreen khong bao gio mount;
///   - an the / loi tat dan toi 2 tab o home_screen.dart; bo qua chuyen huong
///     "chia se van ban vao app de dich" (main.dart).
/// Backend co cong tac tuong ung TRANSLATE_TOOLS_ENABLED (API rieng cua 2 tab tra 410).
const bool kTranslateTabEnabled = bool.fromEnvironment('TM_TRANSLATE_TAB', defaultValue: false);
const bool kToolsTabEnabled = bool.fromEnvironment('TM_TOOLS_TAB', defaultValue: false);
