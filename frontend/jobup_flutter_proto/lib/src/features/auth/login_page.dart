import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_frame.dart';
import '../../core/theme/app_theme.dart';
import '../employer/employer_home_page.dart';
import 'auth_session.dart';

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    return switch (session.stage) {
      AuthStage.signedOut => const LoginPage(),
      AuthStage.loading => const _AuthLoadingPage(),
      AuthStage.loginFailure => const LoginFailurePage(),
      AuthStage.signUp => const SignUpPage(),
      AuthStage.roleSelection => const RoleSelectionPage(),
      AuthStage.profileEntry when session.role == UserRole.worker =>
        const JobSeekerSignUpPage(),
      AuthStage.profileEntry => const RecruiterSignUpPage(),
      AuthStage.signedIn when session.role == UserRole.worker =>
        const AppFrame(),
      AuthStage.signedIn => const EmployerHomePage(),
    };
  }
}

class _AuthLoadingPage extends StatelessWidget {
  const _AuthLoadingPage();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  // 실제로는 OAuth 콜백에서 서버가 계정의 역할을 판정하지만, 백엔드가
  // 없는 지금은 로그인 화면에서 구직자/구인자를 직접 선택하게 한다.
  // (이전에는 로그인이 항상 구직자로만 고정되던 문제를 고침)
  UserRole _loginRole = UserRole.worker;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 24),
                Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE6F1FB),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.work_outline, color: blue, size: 28),
                ),
                const SizedBox(height: 14),
                Text(
                  '잡업 JobUp',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  '내게 맞는 일자리, 지금 바로 시작',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 28),
                Text(
                  '어떤 회원으로 로그인할까요?',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 10),
                SegmentedButton<UserRole>(
                  segments: const [
                    ButtonSegment(
                      value: UserRole.worker,
                      label: Text('구직자로 로그인'),
                      icon: Icon(Icons.search),
                    ),
                    ButtonSegment(
                      value: UserRole.employer,
                      label: Text('구인자로 로그인'),
                      icon: Icon(Icons.campaign_outlined),
                    ),
                  ],
                  selected: {_loginRole},
                  onSelectionChanged: (selection) =>
                      setState(() => _loginRole = selection.first),
                ),
                const SizedBox(height: 20),
                _OAuthButton(
                  label: '카카오로 로그인',
                  icon: Icons.chat_bubble_outline,
                  color: const Color(0xFFFEE500),
                  foreground: const Color(0xFF191919),
                  onPressed: () => ref
                      .read(authSessionProvider.notifier)
                      .beginLogin(AuthProvider.kakao, _loginRole),
                ),
                const SizedBox(height: 10),
                _OAuthButton(
                  label: '네이버로 로그인',
                  icon: Icons.account_circle_outlined,
                  color: const Color(0xFF03C75A),
                  foreground: Colors.white,
                  onPressed: () => ref
                      .read(authSessionProvider.notifier)
                      .beginLogin(AuthProvider.naver, _loginRole),
                ),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: () =>
                      ref.read(authSessionProvider.notifier).openSignUp(),
                  child: const Text('회원가입'),
                ),
                const SizedBox(height: 16),
                Text(
                  '로그인 시 서비스 이용약관에 동의하게 됩니다',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 24),
                TextButton(
                  onPressed: () => ref
                      .read(authSessionProvider.notifier)
                      .simulateLoginFailure(),
                  child: const Text(
                    '🛠 테스트: 로그인 실패 화면 보기',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      Navigator.pushNamed(context, '/access-denied'),
                  child: const Text(
                    '🛠 테스트: 접근 제한 화면 보기',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class SignUpPage extends ConsumerWidget {
  const SignUpPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(
      leading: IconButton(
        tooltip: '로그인으로 돌아가기',
        onPressed: () => ref.read(authSessionProvider.notifier).backToLogin(),
        icon: const Icon(Icons.arrow_back),
      ),
      title: const Text('회원가입'),
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                '간편하게 시작하세요',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                '사용할 계정을 선택하면 최초 1회 역할과 필수 정보를 등록해요.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 32),
              _OAuthButton(
                label: '카카오로 회원가입',
                icon: Icons.chat_bubble_outline,
                color: const Color(0xFFFEE500),
                foreground: const Color(0xFF191919),
                onPressed: () => ref
                    .read(authSessionProvider.notifier)
                    .beginSignUp(AuthProvider.kakao),
              ),
              const SizedBox(height: 10),
              _OAuthButton(
                label: '네이버로 회원가입',
                icon: Icons.account_circle_outlined,
                color: const Color(0xFF03C75A),
                foreground: Colors.white,
                onPressed: () => ref
                    .read(authSessionProvider.notifier)
                    .beginSignUp(AuthProvider.naver),
              ),
              const SizedBox(height: 20),
              Text(
                '회원가입을 진행하면 서비스 이용약관과 개인정보 처리방침에 동의하게 됩니다.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class RoleSelectionPage extends ConsumerStatefulWidget {
  const RoleSelectionPage({super.key});

  @override
  ConsumerState<RoleSelectionPage> createState() => _RoleSelectionPageState();
}

class _RoleSelectionPageState extends ConsumerState<RoleSelectionPage> {
  UserRole? _role;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: IconButton(
        tooltip: '회원가입으로 돌아가기',
        onPressed: () => ref.read(authSessionProvider.notifier).openSignUp(),
        icon: const Icon(Icons.arrow_back),
      ),
      title: const Text('어떻게 이용하시겠어요?'),
    ),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            '가입 후에는 역할을 바꿀 수 없어요. 하나만 골라 주세요.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 20),
          _RoleCard(
            title: '일을 구해요',
            badge: '구직자',
            description: '내 조건에 맞는 초단기 일자리를 찾아요',
            icon: Icons.search,
            selected: _role == UserRole.worker,
            onTap: () => setState(() => _role = UserRole.worker),
          ),
          const SizedBox(height: 12),
          _RoleCard(
            title: '사람을 구해요',
            badge: '구인자',
            description: '공고를 올리고 일할 사람을 모집해요',
            icon: Icons.campaign_outlined,
            selected: _role == UserRole.employer,
            onTap: () => setState(() => _role = UserRole.employer),
          ),
          const SizedBox(height: 32),
          FilledButton(
            onPressed: _role == null
                ? null
                : () =>
                      ref.read(authSessionProvider.notifier).selectRole(_role!),
            child: Text(_role == UserRole.employer ? '구인자로 계속하기' : '구직자로 계속하기'),
          ),
        ],
      ),
    ),
  );
}

class JobSeekerSignUpPage extends ConsumerStatefulWidget {
  const JobSeekerSignUpPage({super.key});

  @override
  ConsumerState<JobSeekerSignUpPage> createState() =>
      _JobSeekerSignUpPageState();
}

class _JobSeekerSignUpPageState extends ConsumerState<JobSeekerSignUpPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _SignUpFormScaffold(
    title: '구직자 정보 입력',
    onBack: () => ref.read(authSessionProvider.notifier).backToRoleSelection(),
    child: Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _nameController,
            decoration: _signUpFieldDecoration(label: '이름 (필수)'),
            textInputAction: TextInputAction.next,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: (value) => _personName(
              value,
              emptyMessage: '이름을 입력해 주세요.',
              invalidMessage: '이름 형식에 맞지 않습니다.',
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _phoneController,
            decoration: _signUpFieldDecoration(
              label: '연락처 (필수)',
              helperText: '숫자만 10~11자리로 입력해요',
            ),
            keyboardType: TextInputType.phone,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: _phoneNumber,
          ),
          const SizedBox(height: 28),
          FilledButton(
            onPressed: () {
              if (!(_formKey.currentState?.validate() ?? false)) return;
              ref
                  .read(authSessionProvider.notifier)
                  .completeSignUp(_nameController.text, _phoneController.text);
            },
            child: const Text('가입 완료'),
          ),
          const SizedBox(height: 10),
          Text(
            '필수 정보가 유효해야 가입할 수 있어요.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    ),
  );
}

class RecruiterSignUpPage extends ConsumerStatefulWidget {
  const RecruiterSignUpPage({super.key});

  @override
  ConsumerState<RecruiterSignUpPage> createState() =>
      _RecruiterSignUpPageState();
}

class _RecruiterSignUpPageState extends ConsumerState<RecruiterSignUpPage> {
  static const _verificationLifetimeSeconds = 180;
  static const _resendCooldownSeconds = 30;
  static const _mockVerificationCode = '123456';

  final _formKey = GlobalKey<FormState>();
  final _phoneFieldKey = GlobalKey<FormFieldState<String>>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _verificationCodeController = TextEditingController();
  final _businessNumberController = TextEditingController();
  Timer? _verificationTimer;
  int _remainingSeconds = 0;
  bool _codeSent = false;
  bool _phoneVerified = false;
  bool _isSendingCode = false;
  bool _isVerifyingCode = false;
  String? _codeError;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _verificationCodeController.dispose();
    _businessNumberController.dispose();
    _verificationTimer?.cancel();
    super.dispose();
  }

  Future<void> _sendVerificationCode() async {
    if (_isSendingCode || _resendWaitSeconds > 0) return;
    FocusScope.of(context).unfocus();
    if (!(_phoneFieldKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSendingCode = true;
      _codeError = null;
    });

    // 실제 연동에서는 이 대기 구간을 SMS 발송 Repository 호출로 교체한다.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;

    _verificationTimer?.cancel();
    _verificationCodeController.clear();
    setState(() {
      _isSendingCode = false;
      _codeSent = true;
      _phoneVerified = false;
      _remainingSeconds = _verificationLifetimeSeconds;
      _codeError = null;
    });
    _verificationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        setState(() {
          _remainingSeconds = 0;
          if (!_phoneVerified) {
            _codeError = '인증 시간이 만료되었습니다. 다시 전송해 주세요.';
          }
        });
        return;
      }
      setState(() => _remainingSeconds--);
    });
  }

  Future<void> _verifyCode() async {
    if (_isVerifyingCode || _phoneVerified) return;
    FocusScope.of(context).unfocus();
    if (!_codeSent) {
      setState(() => _codeError = '먼저 인증번호를 전송해 주세요.');
      return;
    }
    if (_remainingSeconds == 0) {
      setState(() => _codeError = '인증 시간이 만료되었습니다. 다시 전송해 주세요.');
      return;
    }
    if (_verificationCodeController.text.length != 6) {
      setState(() => _codeError = '인증번호 6자리를 입력해 주세요.');
      return;
    }

    setState(() {
      _isVerifyingCode = true;
      _codeError = null;
    });

    // 실제 연동에서는 이 대기 구간을 SMS 인증 Repository 호출로 교체한다.
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;

    if (_verificationCodeController.text != _mockVerificationCode) {
      setState(() {
        _isVerifyingCode = false;
        _codeError = '인증번호가 일치하지 않습니다.';
      });
      return;
    }

    if (_remainingSeconds == 0) {
      setState(() {
        _isVerifyingCode = false;
        _codeError = '인증 시간이 만료되었습니다. 다시 전송해 주세요.';
      });
      return;
    }

    _verificationTimer?.cancel();
    setState(() {
      _isVerifyingCode = false;
      _phoneVerified = true;
      _codeError = null;
    });
  }

  void _resetVerification() {
    if (!_codeSent && !_phoneVerified && !_isSendingCode && !_isVerifyingCode) {
      if (_codeError != null) {
        setState(() => _codeError = null);
      }
      return;
    }
    _verificationTimer?.cancel();
    _verificationCodeController.clear();
    setState(() {
      _codeSent = false;
      _phoneVerified = false;
      _isSendingCode = false;
      _isVerifyingCode = false;
      _remainingSeconds = 0;
      _codeError = null;
    });
  }

  int get _resendWaitSeconds {
    if (!_codeSent || _phoneVerified) return 0;
    final elapsed = _verificationLifetimeSeconds - _remainingSeconds;
    final wait = _resendCooldownSeconds - elapsed;
    return wait > 0 ? wait : 0;
  }

  String get _sendButtonLabel {
    if (_phoneVerified) return '번호 변경';
    if (!_codeSent) return '인증번호 전송';
    if (_resendWaitSeconds > 0) {
      return '재전송 0:${_resendWaitSeconds.toString().padLeft(2, '0')}';
    }
    return '인증번호 재전송';
  }

  Widget _verificationStatus(BuildContext context) {
    if (_isSendingCode) {
      return const _VerificationStatusMessage(
        icon: SizedBox.square(
          dimension: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        message: '인증번호를 보내고 있어요.',
      );
    }
    if (_phoneVerified) {
      return const _VerificationStatusMessage(
        icon: Icon(Icons.check_circle, color: Colors.green, size: 20),
        message: '전화번호 인증이 완료되었습니다.',
        color: Colors.green,
      );
    }
    if (_remainingSeconds == 0 && _codeSent) {
      return const _VerificationStatusMessage(
        icon: Icon(Icons.error_outline, color: Color(0xFFBA1A1A), size: 20),
        message: '인증 시간이 만료되었습니다. 인증번호를 다시 받아 주세요.',
        color: Color(0xFFBA1A1A),
      );
    }
    return _VerificationStatusMessage(
      icon: const Icon(Icons.sms_outlined, size: 20),
      message: '인증번호를 보냈어요. $_remainingTime 안에 입력해 주세요.',
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
  }

  String get _remainingTime {
    final minutes = _remainingSeconds ~/ 60;
    final seconds = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) => _SignUpFormScaffold(
    title: '구인자 정보 입력',
    onBack: () => ref.read(authSessionProvider.notifier).backToRoleSelection(),
    child: Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _nameController,
            decoration: _signUpFieldDecoration(label: '성명 (필수)'),
            textInputAction: TextInputAction.next,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: (value) => _personName(
              value,
              emptyMessage: '성명을 입력해 주세요.',
              invalidMessage: '성명 형식에 맞지 않습니다.',
            ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  key: _phoneFieldKey,
                  controller: _phoneController,
                  decoration: _signUpFieldDecoration(
                    label: '전화번호 (필수)',
                    helperText: '숫자만 10~11자리로 입력해요',
                  ),
                  enabled: !_isSendingCode && !_phoneVerified,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: _phoneNumber,
                  onChanged: (_) => _resetVerification(),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: _isSendingCode || _resendWaitSeconds > 0
                    ? null
                    : _phoneVerified
                    ? _resetVerification
                    : _sendVerificationCode,
                child: Text(_sendButtonLabel),
              ),
            ],
          ),
          if (_codeSent || _isSendingCode) ...[
            const SizedBox(height: 12),
            _verificationStatus(context),
          ],
          if (_codeSent && !_isSendingCode) ...[
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    key: const Key('recruiter-verification-code'),
                    controller: _verificationCodeController,
                    decoration:
                        _signUpFieldDecoration(
                          label: '인증번호 (남은 시간 $_remainingTime)',
                        ).copyWith(
                          errorText: _codeError,
                          suffixIcon: _phoneVerified
                              ? const Icon(
                                  Icons.check_circle,
                                  color: Colors.green,
                                )
                              : null,
                        ),
                    enabled:
                        !_phoneVerified &&
                        !_isVerifyingCode &&
                        _remainingSeconds > 0,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(6),
                    ],
                    onChanged: (_) {
                      if (_codeError != null) {
                        setState(() => _codeError = null);
                      }
                    },
                    onFieldSubmitted: (_) => _verifyCode(),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed:
                      _phoneVerified ||
                          _isVerifyingCode ||
                          _remainingSeconds == 0
                      ? null
                      : _verifyCode,
                  child: _isVerifyingCode
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_phoneVerified ? '인증 완료' : '확인'),
                ),
              ],
            ),
          ] else if (_codeError != null) ...[
            const SizedBox(height: 8),
            Text(
              _codeError!,
              style: const TextStyle(
                color: Color(0xFFBA1A1A),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 16),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text('사업자 정보 (선택)'),
            subtitle: const Text('입력하지 않아도 가입할 수 있어요.'),
            children: [
              TextField(decoration: _signUpFieldDecoration(label: '상호')),
              const SizedBox(height: 12),
              TextFormField(
                controller: _businessNumberController,
                decoration: _signUpFieldDecoration(
                  label: '사업자등록번호',
                  helperText: '숫자 10자리',
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                autovalidateMode: AutovalidateMode.onUserInteraction,
                validator: (value) {
                  if (value == null || value.isEmpty) return null;
                  return value.length == 10 ? null : '사업자등록번호 형식에 맞지 않습니다.';
                },
              ),
              const SizedBox(height: 12),
              TextField(decoration: _signUpFieldDecoration(label: '대표자명')),
              const SizedBox(height: 12),
              TextField(decoration: _signUpFieldDecoration(label: '사업장 주소')),
            ],
          ),
          const SizedBox(height: 28),
          FilledButton(
            onPressed: () {
              final formIsValid = _formKey.currentState?.validate() ?? false;
              if (!_phoneVerified) {
                setState(() => _codeError = '전화번호 인증을 완료해 주세요.');
              }
              if (!formIsValid || !_phoneVerified) return;
              ref
                  .read(authSessionProvider.notifier)
                  .completeSignUp(_nameController.text, _phoneController.text);
            },
            child: const Text('가입 완료'),
          ),
        ],
      ),
    ),
  );
}

class _VerificationStatusMessage extends StatelessWidget {
  const _VerificationStatusMessage({
    required this.icon,
    required this.message,
    this.color,
  });

  final Widget icon;
  final String message;
  final Color? color;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          icon,
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    ),
  );
}

class _SignUpFormScaffold extends StatelessWidget {
  const _SignUpFormScaffold({
    required this.title,
    required this.onBack,
    required this.child,
  });

  final String title;
  final VoidCallback onBack;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: IconButton(
        tooltip: '역할 선택으로 돌아가기',
        onPressed: onBack,
        icon: const Icon(Icons.arrow_back),
      ),
      title: Text(title),
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(padding: const EdgeInsets.all(24), children: [child]),
        ),
      ),
    ),
  );
}

const _formError = Color(0xFFBA1A1A);

InputDecoration _signUpFieldDecoration({
  required String label,
  String? helperText,
}) => InputDecoration(
  labelText: label,
  helperText: helperText,
  border: const OutlineInputBorder(),
  enabledBorder: const OutlineInputBorder(
    borderSide: BorderSide(color: Colors.black26),
  ),
  focusedBorder: const OutlineInputBorder(
    borderSide: BorderSide(color: blue, width: 2),
  ),
  errorBorder: const OutlineInputBorder(
    borderSide: BorderSide(color: _formError, width: 2),
  ),
  focusedErrorBorder: const OutlineInputBorder(
    borderSide: BorderSide(color: _formError, width: 2),
  ),
  errorStyle: const TextStyle(color: _formError, fontWeight: FontWeight.w600),
);

String? _personName(
  String? value, {
  required String emptyMessage,
  required String invalidMessage,
}) {
  final name = value?.trim() ?? '';
  if (name.isEmpty) return emptyMessage;
  if (name.length > 30 || !RegExp(r'^[가-힣a-zA-Z\s]+$').hasMatch(name)) {
    return invalidMessage;
  }
  return null;
}

String? _phoneNumber(String? value) {
  if (value == null || value.isEmpty) return '전화번호를 입력해 주세요.';
  return value.length >= 10 && value.length <= 11 ? null : '전화번호 형식에 맞지 않습니다.';
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.title,
    required this.badge,
    required this.description,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title, badge, description;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    color: selected ? const Color(0xFFE6F1FB) : Colors.white,
    shape: RoundedRectangleBorder(
      side: BorderSide(
        color: selected ? const Color(0xFF85B7EB) : Colors.black26,
        width: selected ? 2 : 1,
      ),
      borderRadius: BorderRadius.circular(12),
    ),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(icon, color: selected ? blue : muted),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const Spacer(),
                      Chip(label: Text(badge)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: Theme.of(context).textTheme.bodyMedium,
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

class _OAuthButton extends StatelessWidget {
  const _OAuthButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.foreground,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final Color color, foreground;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: onPressed,
    icon: Icon(icon),
    label: Text(label),
    style: FilledButton.styleFrom(
      backgroundColor: color,
      foregroundColor: foreground,
    ),
  );
}

class LoginFailurePage extends ConsumerWidget {
  const LoginFailurePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                const CircleAvatar(
                  radius: 40,
                  backgroundColor: Color(0xFFF1F3F5),
                  child: Icon(Icons.error_outline, size: 40, color: _formError),
                ),
                const SizedBox(height: 24),
                const Text(
                  '로그인이 완료되지 않았어요',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                const Text(
                  '로그인이 취소되었거나 인증 서버 응답이 없어요.\n잠시 후 다시 시도해 주세요.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: muted, height: 1.5),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: () =>
                      ref.read(authSessionProvider.notifier).backToLogin(),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                  ),
                  child: const Text('다시 시도', style: TextStyle(fontSize: 16)),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () =>
                      ref.read(authSessionProvider.notifier).backToLogin(),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                  ),
                  child: const Text(
                    '다른 계정으로 로그인',
                    style: TextStyle(fontSize: 16),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
