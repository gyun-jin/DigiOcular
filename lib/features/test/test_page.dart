// lib/features/test/test_page.dart
import 'package:flutter/material.dart';

import '../../core/auth/auth_state.dart';
import '../../theme/app_spacing.dart';

import '../home/widgets/app_drawer.dart';
import 'strabismus_test_page.dart';
import 'heterophoria_test_page.dart';

enum TestType { strabismus, phoria }

extension TestTypeX on TestType {
  String get label => this == TestType.strabismus ? "사시" : "사위";
}

class TestPage extends StatefulWidget {
  const TestPage({super.key});

  @override
  State<TestPage> createState() => _TestPageState();
}

class _TestPageState extends State<TestPage> {
  int step = 0; // 0: 안내(햄버거 있음), 1: 선택(햄버거 없음)

  void _next() => setState(() => step = 1);
  void _prev() => setState(() => step = 0);

  void _start(TestType type) {
    if (type == TestType.strabismus) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const StrabismusTestPage()));
    } else {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const HeterophoriaTestPage()));
    }
  }

  void _handleDrawerTap(BuildContext context, DrawerItem item) {
    final auth = AuthScope.of(context);

    if (item == DrawerItem.home) {
      Navigator.pushNamedAndRemoveUntil(context, '/home', (r) => false);
      return;
    }

    if (item == DrawerItem.ranking) {
      Navigator.pushNamedAndRemoveUntil(context, '/ranking', (r) => false);
      return;
    }

    if (item == DrawerItem.test) {
      // 현재 페이지 유지(필요하면 step을 0으로)
      setState(() => step = 0);
      return;
    }

    if (item == DrawerItem.stats) {
      Navigator.pushNamedAndRemoveUntil(context, '/stats', (r) => false);
      return;
    }



    if (item == DrawerItem.logout) {
      auth.logout();
      Navigator.pushNamedAndRemoveUntil(context, '/', (r) => false);
      return;
    }
  }

  PreferredSizeWidget _buildTopBar(BuildContext context, String userName) {
    return PreferredSize(
      preferredSize: const Size.fromHeight(72),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.pagePadding),
          child: Row(
            children: [
              Builder(
                builder: (context) => InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => Scaffold.of(context).openDrawer(),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Icon(
                      Icons.menu_rounded,
                      size: 26,
                      color: Color(0xFF203137),
                    ),
                  ),
                ),
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.only(right: 2),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 18,
                      backgroundColor: Color(0xFFDDEFF1),
                      child: Icon(
                        Icons.person_rounded,
                        size: 20,
                        color: Color(0xFF2F6F7C),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      userName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF203137),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cardContent() {
    final isIntro = step == 0;

    return Center(
      child: Container(
        width: 320,
        height: 600,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
        decoration: BoxDecoration(
          color: const Color(0xFFF2F2F2),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            // 1단계(선택)에서만 "카드 내부 뒤로가기" 표시
            SizedBox(
              height: 40,
              child: isIntro
                  ? const SizedBox.shrink()
                  : Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: const Icon(Icons.arrow_back),
                  onPressed: _prev,
                ),
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              "DigiOcular",
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF3C6E7F),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              height: 160,
              decoration: BoxDecoration(
                color: const Color(0xFFE0E0E0),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            const SizedBox(height: 18),
            Expanded(
              child: Center(
                child: isIntro
                    ? const Align(
                  alignment: Alignment.topLeft,
                  child: Text(
                    "1. 촬영 시 카메라를 보고, 정면을 바라봐 주세요.\n"
                        "2. 틀에 맞게 휴대폰과 얼굴의 거리를 조절해 주세요.\n"
                        "3. 그다음 눈을 감지 말고 사진 촬영 버튼을 눌러 주세요.\n"
                        "4. 측정하는 동안, 화면 중앙에 있는 점을 바라보세요.\n"
                        "5. 사위 측정의 경우, 눈을 가릴 수 있는 어두운 색의 도구를 준비해 주세요.\n",
                    style: TextStyle(fontSize: 12, height: 1.6),
                  ),
                )
                    : const Text("사시/사위를 선택해주세요.", style: TextStyle(fontSize: 14)),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.circle, size: 8, color: isIntro ? const Color(0xFF4A7A8C) : Colors.grey),
                const SizedBox(width: 6),
                Icon(Icons.circle, size: 8, color: isIntro ? Colors.grey : const Color(0xFF4A7A8C)),
              ],
            ),
            const SizedBox(height: 14),
            if (isIntro)
              SizedBox(
                width: double.infinity,
                height: 42,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7EA4BC),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _next,
                  child: const Text("다음"),
                ),
              )
            else ...[
              SizedBox(
                width: double.infinity,
                height: 42,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7EA4BC),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => _start(TestType.strabismus),
                  child: const Text("사시"),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 42,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => _start(TestType.phoria),
                  child: const Text("사위"),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    final userName = auth.userName ?? 'User';

    // step==0일 때만 햄버거(AppBar+Drawer) 붙임
    return Scaffold(
      backgroundColor: const Color(0xFFB8C7CE),

      appBar: step == 0 ? _buildTopBar(context, userName) : null,

      drawer: step == 0
          ? AppDrawer(
        userName: userName,
        selected: DrawerItem.test,
        onTap: (item) {
          Navigator.pop(context); // drawer 닫기
          _handleDrawerTap(context, item);
        },
      )
          : null,

      body: SafeArea(
        top: step == 0 ? false : true, // step0은 AppBar가 SafeArea 처리, step1은 바 없으니 body에서 처리
        child: _cardContent(),
      ),
    );
  }
}
