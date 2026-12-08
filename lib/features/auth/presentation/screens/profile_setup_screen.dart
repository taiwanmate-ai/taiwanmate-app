import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/feature_flags.dart';
import '../../../../core/launch/account_profile.dart';

/// "Bạn dưới 18 tuổi?" (CTO 08/12, sau cờ `kid_profile`): dưới 18 -> tài khoản trẻ em (user_type = kid, chỉ đổi lại qua hỗ trợ).
/// Không hỏi / không lưu ngày sinh. Từ 18 trở lên -> chọn Sinh viên / Người đi làm / Người lớn tuổi. Ghi lên TÀI KHOẢN (PUT /auth/me).
class ProfileSetupScreen extends StatefulWidget {
  /// Thay việc ghi lên server trong test.
  final Future<String?> Function(String type)? saver;
  const ProfileSetupScreen({super.key, this.saver});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  bool? _under18;
  String? _adultType;
  bool _saving = false;
  String? _error;

  String? get _choice => _under18 == true ? 'kid' : (_under18 == false ? _adultType : null);

  Future<void> _save() async {
    final type = _choice;
    if (type == null || _saving) return;
    setState(() { _saving = true; _error = null; });
    final err = await (widget.saver ?? AccountProfile.saveUserType)(type);
    if (!mounted) return;
    if (err != null && AccountProfile.userType == null) {
      setState(() { _saving = false; _error = err; });
      return;
    }
    // ban sao tren may cho man cu (cong dong...) — khong doi, khong chan dieu huong
    const FlutterSecureStorage().write(key: 'user_type', value: AccountProfile.userType ?? type).catchError((_) {});
    context.go(kStartTabPath);
  }

  Widget _option(String key, String title, String subtitle, bool selected, VoidCallback onTap) {
    final primary = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        key: Key(key),
        onTap: _saving ? null : onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? primary : Colors.grey.shade300, width: selected ? 2 : 1),
            color: selected ? primary.withOpacity(0.06) : null,
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(subtitle, style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SizedBox(height: 12),
            const Text('Bạn dưới 18 tuổi?', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('Để AI trò chuyện phù hợp và an toàn. Chúng tôi không hỏi và không lưu ngày sinh.',
                key: const Key('profile_setup_privacy'), style: TextStyle(fontSize: 14, color: Colors.grey.shade600)),
            const SizedBox(height: 24),
            _option('age_under18', 'Có, mình dưới 18 tuổi', 'AI luôn nhẹ nhàng, không trêu chọc', _under18 == true,
                () => setState(() { _under18 = true; _adultType = null; })),
            _option('age_adult', 'Không, mình từ 18 tuổi trở lên', 'Chọn phong cách phù hợp ở bước sau', _under18 == false,
                () => setState(() => _under18 = false)),
            if (_under18 == true)
              Container(
                key: const Key('kid_lock_note'),
                margin: const EdgeInsets.only(top: 4, bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Colors.amber.shade50, borderRadius: BorderRadius.circular(12)),
                child: const Text('Đây là tài khoản trẻ em. Muốn đổi lại sau này, bạn cần liên hệ bộ phận hỗ trợ.',
                    style: TextStyle(fontSize: 13)),
              ),
            if (_under18 == false) ...[
              const SizedBox(height: 8),
              const Text('Bạn là', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              _option('type_student', 'Sinh viên', 'Thân thiện, vui vẻ', _adultType == 'student', () => setState(() => _adultType = 'student')),
              _option('type_adult', 'Người đi làm', 'Chuyên nghiệp, thực tế', _adultType == 'adult', () => setState(() => _adultType = 'adult')),
              _option('type_elder', 'Người lớn tuổi', 'Lịch sự, kiên nhẫn, từ tốn', _adultType == 'elder', () => setState(() => _adultType = 'elder')),
            ],
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 8),
                child: Text(_error!, key: const Key('profile_setup_error'), style: const TextStyle(color: Colors.red)),
              ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                key: const Key('profile_setup_save'),
                onPressed: _choice == null || _saving ? null : _save,
                child: _saving
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(_under18 == true ? 'Xác nhận' : 'Tiếp tục'),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
