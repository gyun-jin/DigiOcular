import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'; // 추가
import 'package:flutter/material.dart';

/// 로그인 상태를 전역으로 관리하는 컨트롤러
class AuthController extends ChangeNotifier {
  User? _user;
  String? _userName;

  User? get user => _user;
  String? get userName => _userName;

  bool get isLoggedIn => _user != null;

  AuthController() {
    // 1. Firebase 로그인 상태 감지 (여기선 async를 뺐습니다!)
    FirebaseAuth.instance.authStateChanges().listen((User? user) {
      _user = user;

      if (user != null) {
        // 유저가 로그인했으면, 아래에 따로 만든 닉네임 가져오기 함수를 실행!
        _fetchUserName(user.uid);
      } else {
        // 로그아웃 상태면 닉네임 비우고 화면 새로고침
        _userName = null;
        notifyListeners();
      }
    });
  }

  // 🔥 2. DB에서 닉네임만 따로 가져오는 전용 함수 (여기에 async와 await를 씁니다!)
  Future<void> _fetchUserName(String uid) async {
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (doc.exists) {
        _userName = doc.data()?['nickname'];
      }
    } catch (e) {
      print('닉네임 가져오기 에러: $e');
    }

    // DB에서 닉네임을 무사히 가져왔으면 화면 새로고침!
    notifyListeners();
  }

  Future<void> logout() async {
    await FirebaseAuth.instance.signOut();
  }
}

/// 앱 어디서든 AuthController에 접근하기 위한 Scope
class AuthScope extends InheritedNotifier<AuthController> {
  const AuthScope({
    super.key,
    required AuthController controller,
    required Widget child,
  }) : super(notifier: controller, child: child);

  /// AuthController 가져오기
  static AuthController of(BuildContext context) {
    final scope =
    context.dependOnInheritedWidgetOfExactType<AuthScope>();

    assert(scope != null, 'AuthScope not found. main.dart를 AuthScope로 감싸야 합니다.');
    return scope!.notifier!;
  }
}
