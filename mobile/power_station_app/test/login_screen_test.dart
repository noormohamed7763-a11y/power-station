import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:power_station_app/core/errors/app_result.dart';
import 'package:power_station_app/core/network/api_client.dart';
import 'package:power_station_app/core/providers/app_providers.dart';
import 'package:power_station_app/core/security/secure_token_storage.dart';
import 'package:power_station_app/features/admin_dashboard/data/admin_repository.dart';
import 'package:power_station_app/features/admin_dashboard/domain/admin_dashboard_models.dart';
import 'package:power_station_app/features/auth/data/auth_repository.dart';
import 'package:power_station_app/features/auth/presentation/auth_controller.dart';
import 'package:power_station_app/main.dart';

final class MockApiClient extends Mock implements PowerStationApiClient {}

final class MockTokenStorage extends Mock implements TokenStorage {}

final class MockAdminDataSource extends Mock implements AdminDataSource {}

void main() {
  late MockApiClient mockApiClient;
  late MockTokenStorage mockTokenStorage;
  late MockAdminDataSource mockAdminDataSource;

  setUp(() {
    mockApiClient = MockApiClient();
    mockTokenStorage = MockTokenStorage();
    mockAdminDataSource = MockAdminDataSource();
    when(() => mockTokenStorage.clearTokens()).thenAnswer((_) async {});
    when(() => mockAdminDataSource.fetchDashboard()).thenAnswer(
      (_) async => AppSuccess<AdminDashboardSnapshot>(
        AdminDashboardSnapshot(
          totalUnsettledCustodyAmount: 0,
          employeeCustodies: const <EmployeeCustodySummary>[],
        ),
      ),
    );
  });

  Widget buildApp() => ProviderScope(
        overrides: <Override>[
          authRepositoryProvider.overrideWithValue(
            AuthRepository(apiClient: mockApiClient, tokenStorage: mockTokenStorage),
          ),
          adminRepositoryProvider.overrideWithValue(mockAdminDataSource),
        ],
        child: const PowerStationApp(),
      );

  testWidgets('renders RTL layout and validates invalid Yemeni phone including Eastern digits', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    // Verify RTL directionality
    final Directionality directionality = tester.widget<Directionality>(
      find.byType(Directionality).first,
    );
    expect(directionality.textDirection, TextDirection.rtl);

    // Enter invalid Yemeni phone with Eastern Arabic digits (starts with 79)
    await tester.enterText(find.byType(TextFormField).first, '٧٩١٢٣٤٥٦٧');
    await tester.enterText(find.byType(TextFormField).last, 'Pass@1234');
    await tester.tap(find.text('تسجيل الدخول'));
    await tester.pump();

    expect(
      find.textContaining('رقم الهاتف اليمني غير صالح'),
      findsOneWidget,
    );
    verifyNever(() => mockApiClient.login(phone: any(named: 'phone'), password: any(named: 'password')));
  });

  testWidgets('shows loading state and displays inline Arabic error on failed login', (
    WidgetTester tester,
  ) async {
    final Completer<AppResult<Map<String, Object?>>> completer =
        Completer<AppResult<Map<String, Object?>>>();

    when(() => mockApiClient.login(phone: any(named: 'phone'), password: any(named: 'password')))
        .thenAnswer((_) => completer.future);

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, '٧٧٧٠٠٠٠٠٢');
    await tester.enterText(find.byType(TextFormField).last, 'wrongpass');
    await tester.tap(find.text('تسجيل الدخول'));
    await tester.pump();

    // Loading spinner visible while awaiting backend
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    completer.complete(
      const AppFailure<Map<String, Object?>>(
        code: 'INVALID_CREDENTIALS',
        message: 'رقم الهاتف أو كلمة المرور غير صحيحة.',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('رقم الهاتف أو كلمة المرور غير صحيحة.'), findsOneWidget);
  });

  testWidgets('transitions to Employee shell (3 tabs) on successful employee login', (
    WidgetTester tester,
  ) async {
    when(() => mockApiClient.login(phone: any(named: 'phone'), password: any(named: 'password')))
        .thenAnswer(
      (_) async => const AppSuccess<Map<String, Object?>>(<String, Object?>{
        'accessToken': 'jwt-token',
        'refreshToken': 'refresh-token',
        'user': <String, Object?>{
          'userId': 2,
          'stationId': 1,
          'fullName': 'أحمد المحصل',
          'phone': '777000002',
          'role': 2,
        },
      }),
    );

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, '777000002');
    await tester.enterText(find.byType(TextFormField).last, 'Emp@1234');
    await tester.tap(find.text('تسجيل الدخول'));
    await tester.pumpAndSettle();

    // Employee has 3 tabs: التحصيل السريع, النزول الميداني, عهدتي والمزامنة
    expect(find.text('التحصيل السريع'), findsAtLeastNWidgets(1));
    expect(find.text('النزول الميداني'), findsOneWidget);
    expect(find.text('عهدتي والمزامنة'), findsOneWidget);
    expect(find.text('لوحة المتابعة'), findsNothing);
  });

  testWidgets('transitions to Admin shell (4 tabs) on successful admin login', (
    WidgetTester tester,
  ) async {
    when(() => mockApiClient.login(phone: any(named: 'phone'), password: any(named: 'password')))
        .thenAnswer(
      (_) async => const AppSuccess<Map<String, Object?>>(<String, Object?>{
        'accessToken': 'jwt-token',
        'refreshToken': 'refresh-token',
        'user': <String, Object?>{
          'userId': 1,
          'stationId': 1,
          'fullName': 'مدير المحطة',
          'phone': '777000001',
          'role': 1,
        },
      }),
    );

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, '777000001');
    await tester.enterText(find.byType(TextFormField).last, 'Admin@1234');
    await tester.tap(find.text('تسجيل الدخول'));
    await tester.pumpAndSettle();

    // Admin has 4 tabs: لوحة المتابعة, التحصيل والقراءات, المشتركون, الإدارة
    expect(find.text('لوحة المتابعة'), findsAtLeastNWidgets(1));
    expect(find.text('التحصيل والقراءات'), findsOneWidget);
    expect(find.text('المشتركون'), findsOneWidget);
    expect(find.text('الإدارة'), findsOneWidget);
  });
}
