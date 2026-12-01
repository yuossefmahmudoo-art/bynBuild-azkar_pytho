import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'data.dart';

late SharedPreferences prefs;

String today() {
  final n = DateTime.now();
  return '${n.year}-${n.month}-${n.day}';
}

String azKey(bool m) => 'az_${m ? 'm' : 'e'}_${today()}';

double azProgress(bool m) {
  final s = prefs.getStringList(azKey(m));
  if (s == null) return 0;
  return s.where((x) => x == '0').length / azkar.length;
}

class Notif {
  static final FlutterLocalNotificationsPlugin _p =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
      try {
        final name = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(name));
      } catch (_) {
        tz.setLocalLocation(tz.getLocation('Africa/Cairo'));
      }
      await _p.initialize(const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ));
    } catch (_) {}
  }

  static AndroidFlutterLocalNotificationsPlugin? get _a =>
      _p.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  static Future<bool> hasPermission() async {
    try {
      return await _a?.areNotificationsEnabled() ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> request() async {
    try {
      return await _a?.requestNotificationsPermission() ?? false;
    } catch (_) {
      return false;
    }
  }

  static NotificationDetails _d(String ch, String name) => NotificationDetails(
        android: AndroidNotificationDetails(
          ch,
          name,
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
        ),
      );

  static tz.TZDateTime _next(int h, int m) {
    final now = tz.TZDateTime.now(tz.local);
    var t = tz.TZDateTime(tz.local, now.year, now.month, now.day, h, m);
    if (!t.isAfter(now)) t = t.add(const Duration(days: 1));
    return t;
  }

  static Future<void> _daily(int id, int h, int m, String title, String body,
      String ch, String chName) {
    return _p.zonedSchedule(
      id,
      title,
      body,
      _next(h, m),
      _d(ch, chName),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  static Future<void> reschedule() async {
    try {
      await _p.cancelAll();
      if (!await hasPermission()) return;
      if (prefs.getBool('m_on') ?? true) {
        await _daily(1, prefs.getInt('m_h') ?? 6, prefs.getInt('m_m') ?? 0,
            'أذكار الصباح ☀️', 'ابدأ يومك بذكر الله، افتح أذكار الصباح الآن.',
            'azkar', 'تنبيهات الأذكار');
      }
      if (prefs.getBool('e_on') ?? true) {
        await _daily(2, prefs.getInt('e_h') ?? 17, prefs.getInt('e_m') ?? 0,
            'أذكار المساء 🌙', 'حان وقت أذكار المساء، حصّن نفسك بذكر الله.',
            'azkar', 'تنبيهات الأذكار');
      }
      final every = prefs.getInt('s_every') ?? 2;
      if (every > 0) {
        var k = 0;
        for (var h = 9; h <= 22; h += every) {
          await _daily(100 + h, h, 0, 'صلِّ على النبي ﷺ',
              salawatMsgs[k++ % salawatMsgs.length], 'salawat', 'الصلاة على النبي');
        }
      }
    } catch (_) {}
  }

  static Future<void> test() async {
    await _p.show(999, 'صلِّ على النبي ﷺ', 'اللهم صلِّ وسلِّم وبارك على نبينا محمد',
        _d('salawat', 'الصلاة على النبي'));
  }
}
