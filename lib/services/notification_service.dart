// lib/services/notification_service.dart
// ═══════════════════════════════════════════════════════════════
//  NEXUS LEARN — Notification Service
//  - flutter_local_notifications ^22: semua named params
//  - SharedPreferences: dedup notif (cegah double/salah timing)
// ═══════════════════════════════════════════════════════════════

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static const _kSeenNilaiKey = 'seen_nilai_notif_ids';
  static const _kSeenDeadlineKey = 'seen_deadline_notif_ids';
  static const _kSeenAbsensiKey = 'seen_absensi_notif_ids';
  static const _kInAppNotifsKey = 'inapp_notifs';

  // ─── Init ─────────────────────────────────────────────────
  static Future<void> init() async {
    if (_initialized) return;

    tz.initializeTimeZones();

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      ),
      onDidReceiveNotificationResponse: _onNotifTapped,
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    _initialized = true;
  }

  static void _onNotifTapped(NotificationResponse response) {
    debugPrint('Notif tapped: ${response.payload}');
  }

  // ─── Channel config ───────────────────────────────────────
  static const _channelDeadline = AndroidNotificationDetails(
    'deadline_channel',
    'Deadline Tugas',
    channelDescription: 'Notifikasi deadline tugas yang mendekat',
    importance: Importance.high,
    priority: Priority.high,
    color: Color(0xFFF59E0B),
  );

  static const _channelNilai = AndroidNotificationDetails(
    'nilai_channel',
    'Nilai Keluar',
    channelDescription: 'Notifikasi ketika dosen memberikan nilai',
    importance: Importance.high,
    priority: Priority.high,
    color: Color(0xFF10B981),
  );

  static const _channelTugas = AndroidNotificationDetails(
    'tugas_channel',
    'Tugas Baru',
    channelDescription: 'Notifikasi tugas baru dari dosen',
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
    color: Color(0xFF6366F1),
  );

  // ── Channel absensi (baru) ────────────────────────────────
  static const _channelAbsensi = AndroidNotificationDetails(
    'absensi_channel',
    'Absensi',
    channelDescription: 'Notifikasi sesi absensi dibuka & konfirmasi hadir',
    importance: Importance.high,
    priority: Priority.high,
    color: Color(0xFF0F766E),
  );

  // ─── Show immediate push notification ────────────────────
  static Future<void> showNotif({
    required int id,
    required String title,
    required String body,
    bool isDeadline = false,
    bool isNilai = false,
    String? payload,
  }) async {
    if (!_initialized) await init();

    final AndroidNotificationDetails channel;
    if (isNilai) {
      channel = _channelNilai;
    } else if (isDeadline) {
      channel = _channelDeadline;
    } else {
      channel = _channelTugas;
    }

    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(android: channel),
      payload: payload,
    );
  }

  // ─── Show absensi push notification ──────────────────────
  static Future<void> showAbsensiNotif({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!_initialized) await init();

    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: _channelAbsensi,
      ),
      payload: payload,
    );
  }

  // ─── Schedule deadline notification H-1 ──────────────────
  static Future<void> scheduleDeadlineNotif({
    required int id,
    required String judulTugas,
    required DateTime deadline,
  }) async {
    if (!_initialized) await init();

    final notifTime = deadline.subtract(const Duration(days: 1));
    if (notifTime.isBefore(DateTime.now())) return;

    await _plugin.zonedSchedule(
      id: id,
      title: '⏰ Deadline Besok!',
      body: 'Segera kumpulkan: $judulTugas',
      scheduledDate: tz.TZDateTime.from(notifTime, tz.local),
      notificationDetails: const NotificationDetails(
        android: _channelDeadline,
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: 'deadline_$id',
    );
  }

  // ─── Cancel ───────────────────────────────────────────────
  static Future<void> cancelAll() async {
    if (!_initialized) await init();
    await _plugin.cancelAll();
  }

  static Future<void> cancel(int id) async {
    if (!_initialized) await init();
    await _plugin.cancel(id: id);
  }

  // ═══════════════════════════════════════════════════════════
  //  IN-APP NOTIF STATE — SharedPreferences dedup
  // ═══════════════════════════════════════════════════════════

  static Future<bool> isNilaiNotifSeen(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getStringList(_kSeenNilaiKey) ?? [];
    return seen.contains(key);
  }

  static Future<void> markNilaiNotifSeen(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getStringList(_kSeenNilaiKey) ?? [];
    if (!seen.contains(key)) {
      seen.add(key);
      await prefs.setStringList(_kSeenNilaiKey, seen);
    }
  }

  static Future<bool> isDeadlineNotifSeen(String tugasId) async {
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getStringList(_kSeenDeadlineKey) ?? [];
    return seen.contains(tugasId);
  }

  static Future<void> markDeadlineNotifSeen(String tugasId) async {
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getStringList(_kSeenDeadlineKey) ?? [];
    if (!seen.contains(tugasId)) {
      seen.add(tugasId);
      await prefs.setStringList(_kSeenDeadlineKey, seen);
    }
  }

  // ─── Absensi notif dedup ──────────────────────────────────
  static Future<bool> isAbsensiNotifSeen(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getStringList(_kSeenAbsensiKey) ?? [];
    return seen.contains(key);
  }

  static Future<void> markAbsensiNotifSeen(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getStringList(_kSeenAbsensiKey) ?? [];
    if (!seen.contains(key)) {
      seen.add(key);
      await prefs.setStringList(_kSeenAbsensiKey, seen);
    }
  }

  // ─── Persist in-app notif list ────────────────────────────
  static Future<void> saveInAppNotifs(
      List<Map<String, dynamic>> notifs) async {
    final prefs = await SharedPreferences.getInstance();
    final serializable = notifs
        .map((n) => {
              'title': n['title'] as String,
              'body': n['body'] as String,
              'time': n['time'] as String,
              'type': n['type'] as String? ?? 'info',
            })
        .toList();
    await prefs.setString(_kInAppNotifsKey, jsonEncode(serializable));
  }

  static Future<List<Map<String, dynamic>>> loadInAppNotifs() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kInAppNotifsKey);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list.cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  static Future<void> clearInAppNotifs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kInAppNotifsKey);
  }

  /// Reset semua tracking — panggil saat logout
  static Future<void> resetAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kSeenNilaiKey);
    await prefs.remove(_kSeenDeadlineKey);
    await prefs.remove(_kSeenAbsensiKey);
    await prefs.remove(_kInAppNotifsKey);
    await cancelAll();
  }
}