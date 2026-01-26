import 'package:flutter/material.dart';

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
                          TextFormField(
                            controller: _nickname,
                            validator: (v) =>
                            (v == null || v.trim().isEmpty) ? '닉네임을 입력해주세요' : null,
                            decoration: const InputDecoration(
                              hintText: '닉네임을 입력해주세요',
                            ),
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
                              SizedBox(
                                height: 44,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: primary,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                  ),
                                  onPressed: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('중복확인: 서버 연결 후 동작')),
                                    );
                                  },
                                  child: const Text('중복확인'),
                                ),
                              ),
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

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('회원가입 OK (성별: $_gender)')),
    );
  }
}
