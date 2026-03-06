import 'package:flutter/material.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class Signup extends StatefulWidget {
  const Signup({super.key});

  @override
  State<Signup> createState() => _SignupState();
}

class _SignupState extends State<Signup> {
  final _formKey = GlobalKey<FormState>();

  final _nickname = TextEditingController();
  final _email = TextEditingController();
  final _pw = TextEditingController();
  final _pw2 = TextEditingController();
  final _age = TextEditingController();
  final _height = TextEditingController();
  final _weight = TextEditingController();

  bool _hidePw = true;
  bool _hidePw2 = true;
  String _gender = '남';

  @override
  void dispose() {
    _nickname.dispose();
    _email.dispose();
    _pw.dispose();
    _pw2.dispose();
    _age.dispose();
    _height.dispose();
    _weight.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFF0A7C8C);

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final double cardMaxWidth = 420;
            final double horizontalPadding = constraints.maxWidth < 480 ? 18 : 24;

            return Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: horizontalPadding,
                  vertical: 28,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: cardMaxWidth),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 28,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            '이름',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: primary,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 18),

                          _label('닉네임'),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _nickname,
                                  validator: (v) =>
                                  (v == null || v.trim().isEmpty) ? '닉네임을 입력해주세요' : null,
                                  decoration: const InputDecoration(
                                    hintText: '닉네임을 입력해주세요',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: primary, // 기존의 민트색 테마 적용
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                ),
                                onPressed: _checkNicknameDuplicate, 
                                child: const Text('중복 확인'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          _label('이메일 주소'),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _email,
                                  keyboardType: TextInputType.emailAddress,
                                  validator: (v) {
                                    final s = (v ?? '').trim();
                                    if (s.isEmpty) return '이메일을 입력해주세요';
                                    if (!s.contains('@')) return '이메일 형식이 올바르지 않아요';
                                    return null;
                                  },
                                  decoration: const InputDecoration(
                                    hintText: 'example@email.com',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                          ),
                          const SizedBox(height: 10),

                          _label('비밀번호'),
                          TextFormField(
                            controller: _pw,
                            obscureText: _hidePw,
                            validator: (v) {
                              final s = (v ?? '');
                              if (s.isEmpty) return '비밀번호를 입력해주세요';
                              if (s.length < 6) return '6자 이상으로 입력해주세요';
                              return null;
                            },
                            decoration: InputDecoration(
                              hintText: '비밀번호를 입력해주세요',
                              suffixIcon: IconButton(
                                onPressed: () => setState(() => _hidePw = !_hidePw),
                                icon: Icon(_hidePw ? Icons.visibility_off : Icons.visibility),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),

                          _label('비밀번호 확인'),
                          TextFormField(
                            controller: _pw2,
                            obscureText: _hidePw2,
                            validator: (v) {
                              final s = (v ?? '');
                              if (s.isEmpty) return '비밀번호를 다시 입력해주세요';
                              if (s != _pw.text) return '비밀번호가 일치하지 않아요';
                              return null;
                            },
                            decoration: InputDecoration(
                              hintText: '비밀번호를 다시 입력해주세요',
                              suffixIcon: IconButton(
                                onPressed: () => setState(() => _hidePw2 = !_hidePw2),
                                icon: Icon(_hidePw2 ? Icons.visibility_off : Icons.visibility),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),

                          _label('나이'),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _age,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(hintText: '세'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(child: _genderToggle(primary)),
                            ],
                          ),
                          const SizedBox(height: 10),

                          _label('키/몸무게'),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _height,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(hintText: 'cm'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: _weight,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(hintText: 'kg'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),

                          Row(
                            children: [
                              Expanded(
                                child: SizedBox(
                                  height: 46,
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFFBDBDBD),
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('취소'),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: SizedBox(
                                  height: 46,
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: primary,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    onPressed: _submit,
                                    child: const Text('회원가입'),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 10),
                          Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text('이미 계정이 있으신가요?'),
                                const SizedBox(width: 6),
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text(
                                    '로그인',
                                    style: TextStyle(fontWeight: FontWeight.w900),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Color(0xFF444444),
        ),
      ),
    );
  }

  Widget _genderToggle(Color primary) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: const Color(0xFFF4F6F8),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFDDDDDD)),
      ),
      child: Row(
        children: [
          Expanded(child: _genderBtn('남', primary)),
          Expanded(child: _genderBtn('여', primary)),
        ],
      ),
    );
  }

  Widget _genderBtn(String v, Color primary) {
    final active = _gender == v;
    return InkWell(
      onTap: () => setState(() => _gender = v),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          v,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : const Color(0xFF555555),
          ),
        ),
      ),
    );
  }

  Future<void> _checkNicknameDuplicate() async {
    final String nickname = _nickname.text.trim();

    // 1. 빈칸 검사
    if (nickname.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('닉네임을 입력해주세요!')),
      );
      return;
    }

    try {
      // 2. Firestore 'users' 폴더에서 닉네임 검색
      final QuerySnapshot result = await FirebaseFirestore.instance
          .collection('users')
          .where('nickname', isEqualTo: nickname)
          .get();

      // 3. 결과 확인
      if (mounted) {
        if (result.docs.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('사용 중인 닉네임입니다.')),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('사용 가능')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('확인 중 오류가 발생했습니다: $e')),
        );
      }
    }
  }

  Future<void> _submit() async {
    // 0. 입력칸에 문제가 없는지 검사 (기존과 동일)
    if (!_formKey.currentState!.validate()) return;

    try {
      // 1. Firebase Auth로 이메일/비밀번호 '계정' 생성
      UserCredential userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _email.text.trim(),
        password: _pw.text.trim(),
      );

      // 2. Firestore DB에 나머지 추가 정보들 저장하기
      // users라는 폴더 안에 방금 가입한 유저의 고유번호(uid)로 문서를 만듭니다.
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userCredential.user!.uid)
          .set({
        'email': _email.text.trim(),
        'nickname': _nickname.text.trim(),
        'age': int.tryParse(_age.text.trim()) ?? 0, // 글자를 숫자로 변환
        'gender': _gender,
        'height': double.tryParse(_height.text.trim()) ?? 0.0, // 글자를 소수점 숫자로 변환
        'weight': double.tryParse(_weight.text.trim()) ?? 0.0,
        'createdAt': FieldValue.serverTimestamp(), // 가입 시간 자동 기록
      });

      // 3. 성공 시 안내 메시지 띄우고 로그인 화면으로 돌아가기
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('회원가입이 완료되었습니다!')),
        );
        Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
      }

    } on FirebaseAuthException catch (e) {
      // 4. 에러 발생 시 처리 (예: 이미 가입된 이메일)
      String errorMessage = '회원가입 실패';
      if (e.code == 'weak-password') {
        errorMessage = '비밀번호가 너무 약합니다. 6자리 이상 입력해주세요.';
      } else if (e.code == 'email-already-in-use') {
        errorMessage = '이미 사용 중인 이메일입니다.';
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMessage)),
        );
      }
    } catch (e) {
      // 기타 알 수 없는 에러
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('오류가 발생했습니다: $e')),
        );
      }
    }
  }
}
