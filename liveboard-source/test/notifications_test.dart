import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:realtime_auth_site/main.dart';
import 'package:realtime_auth_site/notifications.dart';

void main() {
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  final calls = <MethodCall>[];
  late bool ready;
  late bool allowed;
  late bool failSend;

  setUp(() {
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    ready = true;
    allowed = true;
    failSend = false;
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          switch (call.method) {
            case 'initialize':
              return ready;
            case 'requestNotificationsPermission':
              return allowed;
            case 'show':
              if (failSend) throw PlatformException(code: 'unavailable');
              return null;
            default:
              throw MissingPluginException(call.method);
          }
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  Future<void> openPreview(WidgetTester tester) async {
    await tester.pumpWidget(
      const LiveboardApp(supabaseReady: false, firebaseReady: false),
    );
    await tester.tap(find.byTooltip('Уведомления'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Готовим уведомление…'), findsOneWidget);
    final route = ModalRoute.of(tester.element(find.byType(NotificationsPage)));
    expect(route?.settings.name, '/notifications');
  }

  testWidgets('pushNamed, delayed String preview and explicit Android send', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await openPreview(tester);
    await tester.pump(const Duration(milliseconds: 2599));
    expect(find.text('Показать уведомление'), findsNothing);
    expect(calls, isEmpty);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Пора заглянуть в заметки.'), findsOneWidget);
    expect(calls.single.method, 'initialize');
    expect(calls.single.arguments['defaultIcon'], 'ic_stat_liveboard');
    await tester.tap(find.text('Показать уведомление'));
    await tester.pumpAndSettle();
    expect(calls.map((call) => call.method), [
      'initialize',
      'requestNotificationsPermission',
      'show',
    ]);
    expect(calls.last.arguments['title'], 'Liveboard');
    expect(calls.last.arguments['body'], 'Пора заглянуть в заметки.');
    expect(find.textContaining('Уведомление отправлено'), findsOneWidget);
    await tester.tap(find.byTooltip('Назад'));
    await tester.pumpAndSettle();
    expect(find.text('Заметки без входа'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Leaving the preview cancels setup before the delay ends', (
    tester,
  ) async {
    await openPreview(tester);
    await tester.tap(find.byTooltip('Назад'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Заметки без входа'), findsOneWidget);
    expect(calls, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Setup can be retried, denial and show errors are visible', (
    tester,
  ) async {
    ready = false;
    await openPreview(tester);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.textContaining('Не удалось подготовить'), findsOneWidget);
    ready = true;
    await tester.tap(find.text('Повторить'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    allowed = false;
    await tester.tap(find.text('Показать уведомление'));
    await tester.pumpAndSettle();
    expect(find.textContaining('в настройках Android'), findsOneWidget);
    expect(calls.any((call) => call.method == 'show'), isFalse);
    allowed = true;
    failSend = true;
    await tester.tap(find.text('Показать уведомление'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Не удалось показать'), findsOneWidget);
    failSend = false;
    await tester.tap(find.text('Показать уведомление'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Уведомление отправлено'), findsOneWidget);
  });
}
