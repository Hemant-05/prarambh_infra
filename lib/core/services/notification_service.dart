import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../../data/datasources/remote/api_client.dart';
import '../../firebase_options.dart';

const AndroidNotificationChannel _defaultChannel = AndroidNotificationChannel(
  'prarambh_high_importance_channel',
  'Prarambh Notifications',
  description: 'High importance notifications for Prarambh Infra CRM.',
  importance: Importance.high,
);

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (e) {
    debugPrint('Firebase background init skipped: $e');
  }
  debugPrint('Background FCM message received: ${message.messageId}');

  // If the backend sends a data-only message (no notification block),
  // display a local notification so it appears in the system tray.
  if (message.notification == null && message.data.isNotEmpty) {
    final title = message.data['title']?.toString() ?? 'Prarambh Infra';
    final body = message.data['body']?.toString() ?? '';
    if (title.isNotEmpty || body.isNotEmpty) {
      final plugin = FlutterLocalNotificationsPlugin();
      const initSettings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      );
      await plugin.initialize(settings: initSettings);
      await plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(_defaultChannel);
      await plugin.show(
        id: message.hashCode,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _defaultChannel.id,
            _defaultChannel.name,
            channelDescription: _defaultChannel.description,
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
        ),
      );
    }
  }
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  ApiClient? _apiClient;
  String? _activeAdvisorCode;
  String? _lastUploadedToken;
  bool _initialized = false;
  StreamSubscription<String>? _tokenRefreshSub;

  Future<void> init(ApiClient apiClient) async {
    _apiClient = apiClient;
    if (_initialized) return;

    await _initLocalNotifications();

    if (Firebase.apps.isEmpty) {
      debugPrint(
        'NotificationService: Firebase not initialized yet; skipping FCM listeners.',
      );
      _initialized = true;
      return;
    }

    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.setAutoInitEnabled(true);

      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      final initialToken = await messaging.getToken();
      debugPrint('FCM Device Token: $initialToken');

      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        debugPrint('Notification opened app: ${message.data}');
      });

      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        debugPrint(
          'App launched from terminated state via notification: ${initialMessage.data}',
        );
      }

      _tokenRefreshSub?.cancel();
      _tokenRefreshSub = messaging.onTokenRefresh.listen((newToken) {
        _lastUploadedToken = null;
        if (_activeAdvisorCode != null && _activeAdvisorCode!.isNotEmpty) {
          unawaited(_uploadFcmToken(_activeAdvisorCode!, newToken));
        }
      });

      _initialized = true;
    } catch (e) {
      debugPrint('NotificationService init error: $e');
    }
  }

  Future<void> _initLocalNotifications() async {
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );

    await _localNotifications.initialize(settings: initSettings);

    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(_defaultChannel);
      await androidPlugin.requestNotificationsPermission();
    }
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    final notification = message.notification;
    final title =
        notification?.title ?? message.data['title']?.toString() ?? 'Prarambh Infra';
    final body =
        notification?.body ?? message.data['body']?.toString() ?? '';

    if (title.isEmpty && body.isEmpty) return;

    await _localNotifications.show(
      id: message.hashCode,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _defaultChannel.id,
          _defaultChannel.name,
          channelDescription: _defaultChannel.description,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  }

  Future<void> syncFcmToken(String? advisorCode) async {
    final code = advisorCode?.trim();
    if (code == null || code.isEmpty) return;
    _activeAdvisorCode = code;

    if (Firebase.apps.isEmpty || _apiClient == null) {
      debugPrint(
        'syncFcmToken deferred: Firebase apps empty or ApiClient unavailable.',
      );
      return;
    }

    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) return;
      await _uploadFcmToken(code, token);
    } catch (e) {
      debugPrint('Failed to fetch/sync FCM token: $e');
    }
  }

  Future<void> _uploadFcmToken(String advisorCode, String token) async {
    if (_apiClient == null) return;
    if (_lastUploadedToken == token && _activeAdvisorCode == advisorCode) {
      return;
    }

    try {
      await _apiClient!.saveAdvisorFcmToken({
        'advisor_code': advisorCode,
        'fcm_token': token,
      });
      _lastUploadedToken = token;
      debugPrint('FCM token uploaded for advisor $advisorCode');
    } catch (e) {
      debugPrint('Failed to upload FCM token to server: $e');
    }
  }

  void clearActiveAdvisor() {
    _activeAdvisorCode = null;
    _lastUploadedToken = null;
  }
}
