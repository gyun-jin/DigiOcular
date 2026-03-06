// lib/main.dart
import 'package:digiocular/features/stats/stats_page.dart';
import 'package:digiocular/features/test/test_page.dart';
import 'package:flutter/material.dart';

import 'core/auth/auth_state.dart';
import 'features/auth/login.dart';
import 'features/home/home_page.dart';
import 'features/ranking/ranking_page.dart';


import 'package:firebase_core/firebase_core.dart'; // 추가
import 'firebase_options.dart'; // flutterfire CLI 세팅 후 생성되는 파일 추가

void main() async {  // 1. async 추가
  // 2. Flutter 엔진과 Firebase가 통신할 수 있도록 바인딩 초기화
  WidgetsFlutterBinding.ensureInitialized();

  // 3. Firebase 초기화
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}


class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AuthScope(
      controller: AuthController(), // 자동 로그인 제거
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Eye Health',
        theme: ThemeData(
          useMaterial3: true,
          fontFamilyFallback: const ['Pretendard', 'Noto Sans KR', 'Roboto'],
          colorSchemeSeed: const Color(0xFF0A7C8C),
          scaffoldBackgroundColor: const Color(0xFFEAF3F4),
        ),

        // 앱 시작은 로그인 페이지
        home: const LoginPage(),

        // 로그인 성공 후 이동용
        routes: {
          '/login': (_) => const LoginPage(),
          '/home': (_) => const HomePage(),
          '/stats': (_) => const StatsPage(),
          '/ranking': (_) => const RankingPage(),
          '/test': (_) => const TestPage(),
        },
      ),
    );
  }
}
