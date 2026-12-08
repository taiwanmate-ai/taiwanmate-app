// CTO 08/12 — phan 1 an toan tre em (app): co `kid_profile` tu server; "Ban duoi 18 tuoi?" -> user_type tren TAI KHOAN.
import 'package:chinesemate/core/constants/feature_flags.dart';
import 'package:chinesemate/core/launch/account_profile.dart';
import 'package:chinesemate/features/auth/presentation/screens/profile_setup_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

Map<String, dynamic> me({bool flag = false, String? type}) => {
      'email': 'a@b.c',
      'user_type': type,
      'features': {'kid_profile': flag, 'grammar_library': false},
    };

Future<void> tap(WidgetTester t, String key) async {
  await t.ensureVisible(find.byKey(Key(key)));
  await t.tap(find.byKey(Key(key)));
}

Widget app(Future<String?> Function(String) saver) => MaterialApp.router(
      routerConfig: GoRouter(initialLocation: '/profile-setup', routes: [
        GoRoute(path: '/profile-setup', builder: (_, __) => ProfileSetupScreen(saver: saver)),
        GoRoute(path: kStartTabPath, builder: (_, __) => const Scaffold(body: Text('HOC'))),
      ]),
    );

void main() {
  tearDown(() {
    AccountProfile.clear();
    AccountProfile.fetcherForTest = null;
  });

  group('AccountProfile', () {
    test('chua tai / thieu features -> moi co deu tat, khong hoi tuoi', () {
      expect(AccountProfile.feature('kid_profile'), isFalse);
      expect(AccountProfile.needsProfileSetup, isFalse);
      AccountProfile.setMe({'email': 'x'});
      expect(AccountProfile.feature('kid_profile'), isFalse);
      AccountProfile.setMe('rac');
      expect(AccountProfile.me, isNull);
    });

    test('chi hoi tuoi khi co bat VA tai khoan chua co user_type', () {
      AccountProfile.setMe(me(flag: false));
      expect(AccountProfile.needsProfileSetup, isFalse);
      AccountProfile.setMe(me(flag: true));
      expect(AccountProfile.needsProfileSetup, isTrue);
      AccountProfile.setMe(me(flag: true, type: ' '));
      expect(AccountProfile.needsProfileSetup, isTrue);
      AccountProfile.setMe(me(flag: true, type: 'adult'));
      expect(AccountProfile.needsProfileSetup, isFalse);
    });

    test('loai cho Chat lay tu tai khoan', () {
      for (final e in {'kid': 'kid', 'KID': 'kid', 'adult': 'adult', 'worker': 'adult', 'elder': 'elder', 'student': 'student', 'learner': 'student', null: 'student'}.entries) {
        AccountProfile.setMe(me(flag: true, type: e.key));
        expect(AccountProfile.chatUserType(), e.value, reason: '${e.key}');
      }
    });

    test('routeAfterAuth: co bat + chua co loai -> /profile-setup; con lai -> trang mac dinh; loi mang -> trang mac dinh', () async {
      AccountProfile.fetcherForTest = () async => me(flag: true);
      expect(await AccountProfile.routeAfterAuth('/home'), '/profile-setup');
      AccountProfile.fetcherForTest = () async => me(flag: false);
      expect(await AccountProfile.routeAfterAuth('/home'), '/home');
      AccountProfile.clear();
      AccountProfile.fetcherForTest = () async => throw Exception('mat mang');
      expect(await AccountProfile.routeAfterAuth('/home'), '/home');
    });
  });

  group('ProfileSetupScreen', () {
    testWidgets('duoi 18 -> ghi kid, bao khoa doi qua ho tro, khong hoi ngay sinh', (t) async {
      final saved = <String>[];
      await t.pumpWidget(app((type) async { saved.add(type); AccountProfile.setMe(me(flag: true, type: type)); return null; }));
      expect(find.textContaining('không lưu ngày sinh'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      await tap(t, 'age_under18');
      await t.pump();
      expect(find.byKey(const Key('kid_lock_note')), findsOneWidget);
      await tap(t, 'profile_setup_save');
      await t.pumpAndSettle();
      expect(saved, ['kid']);
      expect(find.text('HOC'), findsOneWidget);
    });

    testWidgets('tu 18 tro len -> phai chon loai roi moi luu', (t) async {
      final saved = <String>[];
      await t.pumpWidget(app((type) async { saved.add(type); AccountProfile.setMe(me(flag: true, type: type)); return null; }));
      await tap(t, 'age_adult');
      await t.pump();
      final btn = t.widget<ElevatedButton>(find.byKey(const Key('profile_setup_save')));
      expect(btn.onPressed, isNull);
      await tap(t, 'type_elder');
      await t.pump();
      await tap(t, 'profile_setup_save');
      await t.pumpAndSettle();
      expect(saved, ['elder']);
    });

    testWidgets('luu loi -> o lai, hien loi, thu lai duoc', (t) async {
      var n = 0;
      await t.pumpWidget(app((type) async {
        n++;
        if (n == 1) return 'Chưa lưu được, kiểm tra mạng rồi thử lại nhé.';
        AccountProfile.setMe(me(flag: true, type: type));
        return null;
      }));
      await tap(t, 'age_under18');
      await t.pump();
      await tap(t, 'profile_setup_save');
      await t.pumpAndSettle();
      expect(find.byKey(const Key('profile_setup_error')), findsOneWidget);
      expect(find.text('HOC'), findsNothing);
      await tap(t, 'profile_setup_save');
      await t.pumpAndSettle();
      expect(find.text('HOC'), findsOneWidget);
    });
  });

  test('kidNudge: khong "tao/may" o moi gio, isKid doc tu tai khoan', () {
    final bad = RegExp(r'(^|[^\p{L}])(tao|mày)([^\p{L}]|$)', caseSensitive: false, unicode: true);
    for (var h = 0; h < 24; h++) {
      for (final done in [true, false]) {
        final m = kidNudge(h, done: done, reviewDue: 3);
        expect(bad.hasMatch(m), isFalse, reason: m);
      }
    }
    AccountProfile.setMe(me(type: 'kid'));
    expect(AccountProfile.isKid, isTrue);
    AccountProfile.setMe(me(type: 'student'));
    expect(AccountProfile.isKid, isFalse);
    AccountProfile.clear();
    expect(AccountProfile.isKid, isFalse);
  });
}
