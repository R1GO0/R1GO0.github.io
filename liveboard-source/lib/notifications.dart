import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationsButton extends StatelessWidget {
  const NotificationsButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Уведомления',
    icon: const Icon(Icons.notifications_none_rounded),
    onPressed: () => Navigator.pushNamed(context, NotificationsPage.routeName),
  );
}

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  static const routeName = '/notifications';

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final _plugin = FlutterLocalNotificationsPlugin();
  late Future<String> _preview = _prepareNotification();
  bool _sending = false;
  String? _feedback;

  Future<String> _prepareNotification() async {
    // The sample delay belongs to the preview, never to the permission request.
    await Future<void>.delayed(const Duration(seconds: 3));
    if (!mounted) return '';
    if (kIsWeb && !WebFlutterLocalNotificationsPlugin.isSupported) {
      throw UnsupportedError('Notification API');
    }
    final ready = await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_liveboard'),
        web: WebInitializationSettings(),
      ),
    );
    if (ready != true) throw StateError('Notification setup failed');
    return 'Пора заглянуть в заметки.';
  }

  Future<bool> _requestPermission() async {
    if (kIsWeb) {
      final web = _plugin
          .resolvePlatformSpecificImplementation<
            WebFlutterLocalNotificationsPlugin
          >()!;
      if (web.permissionStatus == WebNotificationPermission.granted) {
        return true;
      }
      return await web.requestNotificationsPermission() == true;
    }
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()!;
    return await android.requestNotificationsPermission() == true;
  }

  Future<void> _showNotification(String body) async {
    if (_sending) return;
    setState(() {
      _sending = true;
      _feedback = null;
    });
    String feedback;
    try {
      if (!await _requestPermission()) {
        feedback = kIsWeb
            ? 'Разрешите уведомления в настройках сайта и попробуйте ещё раз.'
            : 'Разрешите уведомления для Liveboard в настройках Android.';
      } else {
        if (!mounted) return;
        await _plugin.show(
          id: 1,
          title: 'Liveboard',
          body: body,
          notificationDetails: NotificationDetails(
            android: const AndroidNotificationDetails(
              'liveboard_preview',
              'Пробные уведомления',
              importance: Importance.high,
              priority: Priority.high,
            ),
            web: kIsWeb
                ? WebNotificationDetails(
                    lang: 'ru',
                    iconUrl: Uri.base.resolve('liveboard.svg'),
                    renotify: true,
                  )
                : null,
          ),
        );
        feedback = 'Уведомление отправлено. Проверьте центр уведомлений.';
      }
    } catch (error) {
      debugPrint('Notification failed: $error');
      feedback =
          'Не удалось показать уведомление. Проверьте разрешения и повторите попытку.';
    }
    if (!mounted) return;
    setState(() {
      _sending = false;
      _feedback = feedback;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Уведомления')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: FutureBuilder<String>(
                future: _preview,
                builder: (context, AsyncSnapshot<String> snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('Готовим уведомление…'),
                      ],
                    );
                  }
                  if (snapshot.hasError) {
                    final unsupported = snapshot.error is UnsupportedError;
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          unsupported
                              ? 'Этот браузер не поддерживает уведомления. Откройте Liveboard в другом браузере или в приложении Android.'
                              : 'Не удалось подготовить уведомление. Проверьте подключение и повторите попытку.',
                          textAlign: TextAlign.center,
                        ),
                        if (!unsupported) ...[
                          const SizedBox(height: 16),
                          OutlinedButton(
                            onPressed: () => setState(() {
                              _preview = _prepareNotification();
                            }),
                            child: const Text('Повторить'),
                          ),
                        ],
                      ],
                    );
                  }
                  return _buildPreview(context, snapshot.data!);
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPreview(BuildContext context, String message) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Пробное уведомление',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: Colors.white,
            border: Border.all(color: const Color(0xFFE7E8EF)),
          ),
          child: Row(
            children: [
              Icon(
                Icons.notifications_rounded,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Liveboard',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(message),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _sending ? null : () => _showNotification(message),
          child: Text(
            _sending ? 'Отправляем…' : 'Показать уведомление',
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 12),
        Semantics(
          liveRegion: true,
          child: Text(
            _feedback ??
                'Уведомление появится только на этом устройстве. При первом запуске может понадобиться разрешение.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
