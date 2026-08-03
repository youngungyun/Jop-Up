import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_frame.dart';
import '../../app/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../employer/employer_home_page.dart';
import '../profile/interest_district_page.dart';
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
      AuthStage.interestDistrictOnboarding => InterestDistrictPage(
        onboarding: true,
        onComplete: () => ref
            .read(authSessionProvider.notifier)
            .completeInterestDistrictOnboarding(),
      ),
      AuthStage.signedIn when session.role == UserRole.worker =>
        const AppFrame(),
      AuthStage.signedIn => const EmployerHomePage(),
    };
  }
}

/// 앱을 켰을 때 저장된 세션을 확인하는 동안, 그리고 로그인 처리 중에 보이는
/// 화면. 시스템 스플래시(마크만 보인다)에서 이어지는 첫 화면이라
/// 마크·JOB UP·잡업이 함께 든 로고를 그대로 보여준다.
class _AuthLoadingPage extends StatelessWidget {
  const _AuthLoadingPage();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/images/jobup_logo.png',
            width: 180,
            excludeFromSemantics: true,
          ),
          const SizedBox(height: 36),
          const SizedBox(
            width: 26,
            height: 26,
            child: CircularProgressIndicator(strokeWidth: 3),
          ),
        ],
      ),
    ),
  );
}

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  UserRole _role = UserRole.worker;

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
                if (ref.watch(
                  appConfigProvider.select((config) => config.useMockAuth),
                )) ...[
                  _RoleSegmentedButton(
                    role: _role,
                    onChanged: (role) => setState(() => _role = role),
                  ),
                  const SizedBox(height: 16),
                ],
                _OAuthButton(
                  label: '카카오로 로그인',
                  icon: Icons.chat_bubble_outline,
                  color: const Color(0xFFFEE500),
                  foreground: const Color(0xFF191919),
                  onPressed: () => ref
                      .read(authSessionProvider.notifier)
                      .beginLogin(AuthProvider.kakao, _role),
                ),
                const SizedBox(height: 10),
                _OAuthButton(
                  label: '네이버로 로그인',
                  icon: Icons.account_circle_outlined,
                  color: const Color(0xFF03C75A),
                  foreground: Colors.white,
                  onPressed: () => ref
                      .read(authSessionProvider.notifier)
                      .beginLogin(AuthProvider.naver, _role),
                ),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: () =>
                      ref.read(authSessionProvider.notifier).openSignUp(),
                  child: const Text('회원가입'),
                ),
                const SizedBox(height: 16),
                Text(
                  '로그인하면 이용약관에 동의합니다.',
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

class SignUpPage extends ConsumerStatefulWidget {
  const SignUpPage({super.key});

  @override
  ConsumerState<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends ConsumerState<SignUpPage> {
  UserRole _role = UserRole.worker;

  @override
  Widget build(BuildContext context) => Scaffold(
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
                '처음 한 번만 역할과 필수 정보를 등록해요.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 32),
              _RoleSegmentedButton(
                role: _role,
                onChanged: (role) => setState(() => _role = role),
              ),
              const SizedBox(height: 16),
              _OAuthButton(
                label: '카카오로 회원가입',
                icon: Icons.chat_bubble_outline,
                color: const Color(0xFFFEE500),
                foreground: const Color(0xFF191919),
                onPressed: () => ref
                    .read(authSessionProvider.notifier)
                    .beginSignUp(AuthProvider.kakao, _role),
              ),
              const SizedBox(height: 10),
              _OAuthButton(
                label: '네이버로 회원가입',
                icon: Icons.account_circle_outlined,
                color: const Color(0xFF03C75A),
                foreground: Colors.white,
                onPressed: () => ref
                    .read(authSessionProvider.notifier)
                    .beginSignUp(AuthProvider.naver, _role),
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

class _RoleSegmentedButton extends StatelessWidget {
  const _RoleSegmentedButton({required this.role, required this.onChanged});

  final UserRole role;
  final ValueChanged<UserRole> onChanged;

  @override
  Widget build(BuildContext context) => SegmentedButton<UserRole>(
    segments: const [
      ButtonSegment(value: UserRole.worker, label: Text('구직자')),
      ButtonSegment(value: UserRole.employer, label: Text('구인자')),
    ],
    selected: {role},
    onSelectionChanged: (selection) => onChanged(selection.single),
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

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _SignUpFormScaffold(
    title: '구직자 정보 입력',
    onBack: () => ref.read(authSessionProvider.notifier).backToSignUp(),
    child: Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _nameController,
            decoration: _signUpFieldDecoration(label: '이름 (필수)'),
            textInputAction: TextInputAction.done,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: (value) => _personName(
              value,
              emptyMessage: '이름을 입력해 주세요.',
              invalidMessage: '이름 형식에 맞지 않습니다.',
            ),
          ),
          const SizedBox(height: 28),
          FilledButton(
            onPressed: () {
              if (!(_formKey.currentState?.validate() ?? false)) return;
              ref
                  .read(authSessionProvider.notifier)
                  .completeSignUp(_nameController.text);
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
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _businessNumberController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _businessNumberController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _SignUpFormScaffold(
    title: '구인자 정보 입력',
    onBack: () => ref.read(authSessionProvider.notifier).backToSignUp(),
    child: Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _nameController,
            decoration: _signUpFieldDecoration(label: '성명 (필수)'),
            textInputAction: TextInputAction.done,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: (value) => _personName(
              value,
              emptyMessage: '성명을 입력해 주세요.',
              invalidMessage: '성명 형식에 맞지 않습니다.',
            ),
          ),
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
              if (!formIsValid) return;
              ref
                  .read(authSessionProvider.notifier)
                  .completeSignUp(_nameController.text);
            },
            child: const Text('가입 완료'),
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
