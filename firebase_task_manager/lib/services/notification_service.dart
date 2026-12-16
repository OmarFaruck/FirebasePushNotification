import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  Function(String?)? onLocalNotificationTap;

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'taskflow_high_importance',
    'TaskFlow Notifications',
    description: 'Notifications about your tasks',
    importance: Importance.max,
  );

  // Initialize Local Notification
  Future<void> initialize() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');

    const settings = InitializationSettings(android: android);

    await _local.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        onLocalNotificationTap?.call(response.payload);
      },
    );

    final androidPlugin = _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    await androidPlugin?.createNotificationChannel(_channel);

    // Request Notification Permission
    await _messaging.requestPermission(alert: true, badge: true, sound: true);

    await _messaging.setForegroundNotificationPresentationOptions(
      alert: false,
      badge: true,
      sound: false,
    );
  }

  // Register Device Using Firebase Installation ID
  Future<void> registerDevice() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    _messaging.onRegistered.listen((installationId) async {
      await _saveInstallationId(installationId);

      debugPrint('Firebase Installation ID: $installationId');
    });

    await _messaging.register();
  }

  // Save Installation ID in Firestore
  Future<void> _saveInstallationId(String installationId) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('fcmInstallations')
        .doc(installationId)
        .set({
          'installationId': installationId,
          'updatedAt': FieldValue.serverTimestamp(),
        });
  }

  // Listen for Foreground FCM Messages
  Future<void> setupFCMListeners() async {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      final notification = message.notification;

      final title =
          notification?.title ??
          message.data['title']?.toString() ??
          'New Task';

      final body =
          notification?.body ??
          message.data['body']?.toString() ??
          'You have a new task.';

      await showLocalNotification(
        title: title,
        body: body,
        taskId: message.data['taskId']?.toString(),
        highPriority:
            message.data['priority']?.toString().toLowerCase() == 'high',
      );
    });
  }

  // Show Local Notification
  Future<void> showLocalNotification({
    required String title,
    required String body,
    String? taskId,
    bool highPriority = false,
  }) async {
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channel.id,
        _channel.name,
        channelDescription: _channel.description,
        importance: Importance.max,
        priority: Priority.high,
        color: highPriority ? const Color(0xFFE34B4B) : const Color(0xFF5146D8),
        icon: '@mipmap/ic_launcher',
      ),
    );

    await _local.show(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: title,
      body: body,
      notificationDetails: details,
      payload: taskId,
    );
  }
}
