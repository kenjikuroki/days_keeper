import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'models/counter_item.dart';
import 'screens/home_screen.dart';
import 'services/notification_service.dart';
import 'package:timezone/data/latest_all.dart' as tz;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Hive初期化
  await Hive.initFlutter();
  
  // アダプター登録
  Hive.registerAdapter(CounterItemAdapter());
  
  // DBオープン
  await Hive.openBox<CounterItem>('counters');

  // 通知初期化
  final notificationService = NotificationService();
  await notificationService.initialize();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Days Keeper',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark, // 海外アプリっぽくダークモード標準
        primarySwatch: Colors.blue,
        useMaterial3: true,
        fontFamily: 'Noto Sans JP', // 日本語フォント指定（あれば）
      ),
      // 日本語化対応
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('ja', 'JP'),
      ],
      home: const HomeScreen(),
    );
  }
}
