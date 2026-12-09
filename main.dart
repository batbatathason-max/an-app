import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

final FlutterLocalNotificationsPlugin notificationsPlugin =
    FlutterLocalNotificationsPlugin();

const List<String> mindfulnessMessages = [
  "عد للحظة",
  "تنفس ببطء...",
  "أنت هنا الآن",
  "خُذ نفساً عميقاً",
  "لاحظ جسدك الآن",
  "اترك التفكير وعد للحاضر",
];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();
  await MobileAds.instance.initialize();

  const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
  const iosSettings = DarwinInitializationSettings(
    requestAlertPermission: true,
    requestBadgePermission: true,
    requestSoundPermission: true,
  );

  const initSettings = InitializationSettings(
    android: androidSettings,
    iOS: iosSettings,
  );

  await notificationsPlugin.initialize(initSettings);

  // طلب صلاحية الإشعارات في أندرويد 13+
  await notificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.requestNotificationsPermission();

  runApp(const AnApp());
}

class AnApp extends StatelessWidget {
  const AnApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ān',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF121212),
      ),
      home: const AnHomeScreen(),
    );
  }
}

class AnHomeScreen extends StatefulWidget {
  const AnHomeScreen({super.key});

  @override
  State<AnHomeScreen> createState() => _AnHomeScreenState();
}

class _AnHomeScreenState extends State<AnHomeScreen> {
  double _dailyCount = 3;
  bool _isEnabled = false;
  BannerAd? _bannerAd;
  InterstitialAd? _interstitialAd;

  // معرفات إعلانات AdMob تجريبية - بدّلها بالمعرفات الحقيقية للأندرويد والآيفون لاحقاً
  String get _bannerAdUnitId {
    if (Theme.of(context).platform == TargetPlatform.iOS) {
      return 'ca-app-pub-3940256099942544/2934735716';
    }
    return 'ca-app-pub-3940256099942544/6300978111';
  }

  String get _interstitialAdUnitId {
    if (Theme.of(context).platform == TargetPlatform.iOS) {
      return 'ca-app-pub-3940256099942544/4411468910';
    }
    return 'ca-app-pub-3940256099942544/1033173712';
  }

  @override
  void initState() {
    super.initState();
    _loadSettings();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadBannerAd();
      _loadInterstitialAd();
    });
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _dailyCount = (prefs.getInt('daily_count') ?? 3).toDouble();
      _isEnabled = prefs.getBool('is_enabled') ?? false;
    });
  }

  void _loadBannerAd() {
    final banner = BannerAd(
      adUnitId: _bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) {
            ad.dispose();
            return;
          }
          setState(() => _bannerAd = ad as BannerAd);
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
        },
      ),
    );
    banner.load();
  }

  void _loadInterstitialAd() {
    InterstitialAd.load(
      adUnitId: _interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitialAd = ad,
        onAdFailedToLoad: (error) => _interstitialAd = null,
      ),
    );
  }

  Future<void> _scheduleRandomNotifications(int count) async {
    await notificationsPlugin.cancelAll();

    final random = Random();
    // نستعمل توقيت الجهاز المحلي لحساب الوقت، ثم نحوله لنفس اللحظة بتوقيت UTC.
    // (tz.local كيكون UTC إلا ما تحددش المنطقة الزمنية، وهادشي كان غادي يزيح الإشعارات)
    final nowLocal = DateTime.now();

    // نطاق عشوائي بين 08:00 صباحاً و 22:00 ليلاً (14 ساعة = 840 دقيقة)
    const startHour = 8;
    const totalMinutes = 14 * 60;

    const androidDetails = AndroidNotificationDetails(
      'an_random_channel',
      'تذكير اللحظة الحالية',
      channelDescription: 'إشعارات عشوائية للعودة إلى اللحظة الحالية',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );

    const iosDetails = DarwinNotificationDetails();
    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    for (int i = 0; i < count; i++) {
      final randomOffset = random.nextInt(totalMinutes);
      var localTime = DateTime(
        nowLocal.year,
        nowLocal.month,
        nowLocal.day,
        startHour,
        0,
      ).add(Duration(minutes: randomOffset));

      if (localTime.isBefore(nowLocal)) {
        localTime = localTime.add(const Duration(days: 1));
      }

      final scheduledTime = tz.TZDateTime.from(localTime, tz.UTC);

      final message =
          mindfulnessMessages[random.nextInt(mindfulnessMessages.length)];

      await notificationsPlugin.zonedSchedule(
        i,
        'Ān',
        message,
        scheduledTime,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  }

  Future<void> _onSavePressed() async {
    final count = _dailyCount.toInt();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('daily_count', count);
    await prefs.setBool('is_enabled', true);

    await _scheduleRandomNotifications(count);

    if (!mounted) return;
    setState(() => _isEnabled = true);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تم تفعيل $count إشعارات عشوائية يومياً'),
      ),
    );

    if (_interstitialAd != null) {
      _interstitialAd!.show();
      _interstitialAd = null;
      _loadInterstitialAd();
    }
  }

  Future<void> _onStopPressed() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_enabled', false);
    await notificationsPlugin.cancelAll();

    if (!mounted) return;
    setState(() => _isEnabled = false);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم إيقاف الإشعارات')),
    );
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    _interstitialAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final countInt = _dailyCount.toInt();

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Ān',
                      style: TextStyle(
                        fontSize: 54,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'عد للحظة الحالية',
                      style: TextStyle(
                        fontSize: 16,
                        color: Color(0xFFAAAAAA),
                      ),
                    ),
                    const SizedBox(height: 40),
                    Text(
                      'عدد الإشعارات في اليوم: $countInt',
                      style: const TextStyle(
                        fontSize: 20,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Slider(
                      value: _dailyCount,
                      min: 1,
                      max: 10,
                      divisions: 9,
                      label: '$countInt',
                      activeColor: Colors.white,
                      onChanged: (val) {
                        setState(() => _dailyCount = val);
                      },
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF121212),
                        ),
                        onPressed: _onSavePressed,
                        child: Text(
                          _isEnabled
                              ? 'تحديث التذكير العشوائي'
                              : 'تفعيل التذكير العشوائي',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _onStopPressed,
                      child: const Text(
                        'إيقاف الإشعارات',
                        style: TextStyle(color: Color(0xFF888888)),
                      ),
                    ),
                  ],
                ),
              ),
              if (_bannerAd != null)
                SizedBox(
                  width: _bannerAd!.size.width.toDouble(),
                  height: _bannerAd!.size.height.toDouble(),
                  child: AdWidget(ad: _bannerAd!),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
