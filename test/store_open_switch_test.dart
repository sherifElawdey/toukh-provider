import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:toukh_provider/domain/entities/provider_profile.dart';
import 'package:toukh_provider/features/home/presentation/widgets/store_open_switch_card.dart';
import 'package:toukh_provider/l10n/app_translations.dart';
import 'package:toukh_ui/toukh_ui.dart';

// Monday 13:00 in Cairo; the store opens 9:00–17:00.
final _now = DateTime.utc(2026, 10, 5, 11);
final _shiftEnd = DateTime.utc(2026, 10, 5, 15);

ProviderProfile _profile({DateTime? closedUntil}) =>
    ProviderProfile.fromFirestore('p1', {
      'name': 'Store',
      'status': 'active',
      'workingHours': <String, dynamic>{
        'mon': {
          'enabled': true,
          'twentyFourHours': false,
          'openFromMinutes': 540,
          'openToMinutes': 1020,
        },
      },
      if (closedUntil != null)
        'emergencyClosure': {'until': closedUntil.toIso8601String()},
    });

void main() {
  late List<(bool, DateTime?)> changes;

  Future<void> pump(
    WidgetTester tester, {
    ProviderProfile? profile,
    DateTime? now,
    Object? error,
  }) async {
    changes = [];
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('ar'),
        theme: ToukhTheme.light(),
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: StoreOpenSwitch(
              profile: profile ?? _profile(),
              now: () => now ?? _now,
              onChange: ({required closed, until}) async {
                if (error != null) throw error;
                changes.add((closed, until));
              },
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Switch toggle(WidgetTester t) => t.widget<Switch>(find.byType(Switch));

  testWidgets('on by itself in working hours; closing asks first and lasts '
      'until the shift ends', (tester) async {
    await pump(tester);
    expect(toggle(tester).value, isTrue);
    expect(find.text('مفتوح الآن'), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    expect(changes, isEmpty);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إغلاق الآن'));
    await tester.pumpAndSettle();
    expect(changes, [(true, _shiftEnd)]);
  });

  testWidgets('closed store reopens with one tap', (tester) async {
    await pump(tester, profile: _profile(closedUntil: _shiftEnd));
    expect(toggle(tester).value, isFalse);
    expect(find.text('مغلق بشكل طارئ'), findsOneWidget);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(changes, [(false, null)]);
  });

  testWidgets('locked outside working hours', (tester) async {
    await pump(tester, now: DateTime.utc(2026, 10, 5, 16));
    expect(toggle(tester).value, isFalse);
    expect(toggle(tester).onChanged, isNull);
    expect(find.text('خارج مواعيد العمل'), findsOneWidget);
  });

  testWidgets('a failed change says so and keeps the state', (tester) async {
    await pump(
      tester,
      profile: _profile(closedUntil: _shiftEnd),
      error: StateError('offline'),
    );
    await tester.tap(find.byType(Switch));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('تعذّر تغيير الحالة'), findsOneWidget);
    expect(toggle(tester).value, isFalse);
    expect(toggle(tester).onChanged, isNotNull);
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
  });

  test('saving the profile never writes the closure', () {
    final p = _profile(closedUntil: _shiftEnd);
    expect(p.emergencyClosure, isNotNull);
    expect(p.toFirestore().containsKey('emergencyClosure'), isFalse);
    expect(p.copyWith(name: 'x').emergencyClosure, p.emergencyClosure);
  });
}
