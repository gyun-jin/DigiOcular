import 'package:flutter/material.dart';

/// 로그인 상태를 전역으로 관리하는 컨트롤러
class AuthController extends ChangeNotifier {
  String? _userName;

  /// 로그인한 사용자 이름
  String? get userName => _userName;

  /// 로그인 여부
  bool get isLoggedIn => _userName != null;

  /// 로그인 처리
  /// - 로그인 성공 시 userName 저장
  void login({required String userName}) {
    _userName = userName;
    notifyListeners();
  }

  /// 로그아웃 처리
  void logout() {
    _userName = null;
    notifyListeners();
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
