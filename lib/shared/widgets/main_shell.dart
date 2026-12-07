import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:async';
import '../../core/constants/feature_flags.dart';

/// Audit "an tab Cong dong" (2026-08-31) — TACH RIENG khoi build() thanh
/// 1 ham top-level thuan (khong phu thuoc BuildContext/state) de TEST
/// DUOC TRUC TIEP bang unit test don gian (khong can dung widget/router
/// — xem test/main_shell_nav_items_test.dart), CHUNG MINH dung logic
/// SAN XUAT RA danh sach item THAT SU duoc MainShell.build() dung (goi
/// lai CHINH ham nay, khong sao chep logic rieng cho test).
///
/// Thu tu VA SO LUONG o day PHAI khop CHINH XAC voi danh sach `branches`
/// trong app_router.dart (StatefulShellRoute.indexedStack) — _onTap()
/// trong _MainShellState dung index tuyet doi tu BottomNavigationBar de
/// goi navigationShell.goBranch(index), nen 2 danh sach LUON phai dong
/// bo ve so luong/thu tu item con hien thi.
List<BottomNavigationBarItem> buildMainShellNavItems() {
  return [
    // Tai co cau 07/12/2026 (feature_flags.dart): mac dinh con 3 tab Học · Luyện nói · Cá nhân.
    if (kHomeTabEnabled)
      const BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home), label: 'Home'),
    if (kTranslateTabEnabled)
      const BottomNavigationBarItem(icon: Icon(Icons.translate_outlined), activeIcon: Icon(Icons.translate), label: 'Dịch'),
    const BottomNavigationBarItem(icon: Icon(Icons.school_outlined), activeIcon: Icon(Icons.school), label: 'Học'),
    const BottomNavigationBarItem(icon: Icon(Icons.record_voice_over_outlined), activeIcon: Icon(Icons.record_voice_over), label: 'Luyện nói'),
    if (kLiveTabEnabled)
      const BottomNavigationBarItem(icon: Icon(Icons.mic_outlined), activeIcon: Icon(Icons.mic), label: 'Live'),
    if (kToolsTabEnabled)
      const BottomNavigationBarItem(icon: Icon(Icons.build_outlined), activeIcon: Icon(Icons.build), label: 'Công cụ'),
    const BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: 'Cá nhân'),
    // An hoan toan (khong chi bang opacity/style) khi cờ tat, de cac tab
    // con lai tu lap day khoang trong, khong de lai icon/khoang trang
    // vo nghia.
    if (kCommunityTabEnabled)
      const BottomNavigationBarItem(icon: Icon(Icons.people_outline_rounded), activeIcon: Icon(Icons.people_rounded), label: 'Cộng đồng'),
  ];
}

class MainShell extends StatefulWidget {
  final StatefulNavigationShell navigationShell;
  const MainShell({super.key, required this.navigationShell});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  Timer? _feedbackTimer;
  bool _feedbackShown = false;

  @override
  void initState() {
    super.initState();
    _feedbackTimer = Timer(const Duration(minutes: 3), () {
      if (!mounted || _feedbackShown) return;
      _feedbackShown = true;
      _showFeedbackDialog();
    });
  }

  @override
  void dispose() {
    _feedbackTimer?.cancel();
    super.dispose();
  }

  void _showFeedbackDialog() {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 72, height: 72,
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [Color(0xFFFF6B35), Color(0xFFFFB300)]),
                shape: BoxShape.circle,
              ),
              child: const Center(child: Text('💬', style: TextStyle(fontSize: 32))),
            ),
            const SizedBox(height: 16),
            const Text('Bạn thấy app thế nào?',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF1A1D2E))),
            const SizedBox(height: 8),
            const Text(
              'Góp ý của bạn giúp mình cải thiện app tốt hơn mỗi ngày. Chỉ mất 2 phút thôi!',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Color(0xFF8A8FA3), height: 1.6),
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: () {
                Navigator.of(context, rootNavigator: true).pop();
                launchUrl(
                  Uri.parse('https://forms.gle/iY8axmRrCZRJZZJR6'),
                  mode: LaunchMode.externalApplication,
                );
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFFFF6B35), Color(0xFFFFB300)]),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text('Góp ý ngay 🙏',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white)),
              ),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
              child: const Text('Để sau',
                  style: TextStyle(color: Color(0xFF8A8FA3), fontWeight: FontWeight.w600)),
            ),
          ]),
        ),
      ),
    );
  }

  void _onTap(int index) {
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: widget.navigationShell,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: widget.navigationShell.currentIndex,
        onTap: _onTap,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFF5B5FEF),
        unselectedItemColor: const Color(0xFF8A8FA3),
        backgroundColor: Colors.white,
        elevation: 12,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 11),
        items: buildMainShellNavItems(),
      ),
    );
  }
}