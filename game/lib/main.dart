import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/game_provider.dart';
import 'screens/home_screen.dart';
import 'screens/face_input_screen.dart';
import 'screens/profile_setup_screen.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final provider = GameProvider();
  await provider.initialize();
  runApp(
    ChangeNotifierProvider.value(
      value: provider,
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'おまもりびより β',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const AppEntryPoint(),
    );
  }
}

/// アプリ起動時：プロフィール未設定なら設定画面、
/// 今日の体調が未入力なら入力画面、入力済みならホーム画面を出す。
///
/// 「体調入力が必要か」は最初に1回だけ判定する。
/// 入力した瞬間にホームへ切り替わってしまうと、
/// キャラクターの反応画面が表示されないため。
class AppEntryPoint extends StatefulWidget {
  const AppEntryPoint({super.key});

  @override
  State<AppEntryPoint> createState() => _AppEntryPointState();
}

class _AppEntryPointState extends State<AppEntryPoint> {
  bool? _needsFaceInput;

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameProvider>();
    if (!game.initialized) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (!game.hasProfile) {
      return const ProfileSetupScreen();
    }
    _needsFaceInput ??= !game.hasTodayFaceInput;
    if (_needsFaceInput!) {
      return const FaceInputScreen();
    }
    return const HomeScreen();
  }
}
