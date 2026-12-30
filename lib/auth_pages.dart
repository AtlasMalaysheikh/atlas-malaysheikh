import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'auth_service.dart';

final ValueNotifier<int> authLogoutNotifier = ValueNotifier<int>(0);

class AuthGate extends StatefulWidget {
  final Widget home;

  const AuthGate({super.key, required this.home});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool checking = true;
  bool authenticated = false;

  @override
  void initState() {
    super.initState();
    authLogoutNotifier.addListener(_handleLogout);
    _checkSession();
  }

  void _handleLogout() {
    if (mounted) {
      setState(() {
        authenticated = false;
        checking = false;
      });
    }
  }

  @override
  void dispose() {
    authLogoutNotifier.removeListener(_handleLogout);
    super.dispose();
  }

  Future<void> _checkSession() async {
    try {
      await AuthService.getMe();
      if (mounted) {
        setState(() {
          authenticated = true;
          checking = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          authenticated = false;
          checking = false;
        });
      }
    }
  }

  void _authenticated() {
    if (mounted) {
      setState(() => authenticated = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (checking) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (authenticated) return widget.home;

    return LoginPage(onAuthenticated: _authenticated);
  }
}

class LoginPage extends StatefulWidget {
  final VoidCallback onAuthenticated;

  const LoginPage({super.key, required this.onAuthenticated});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final phoneController = TextEditingController();
  final firstNameController = TextEditingController();
  final lastNameController = TextEditingController();

  bool isSignup = false;
  bool loading = false;
  String? error;

  @override
  void dispose() {
    phoneController.dispose();
    firstNameController.dispose();
    lastNameController.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    final phone = phoneController.text.trim();
    final first = firstNameController.text.trim();
    final last = lastNameController.text.trim();

    if (!RegExp(r'^09\d{9}$').hasMatch(phone)) {
      setState(() => error = 'شماره موبایل باید با 09 شروع شود و 11 رقم باشد.');
      return;
    }

    final fullName = '$first $last'.trim();

    if (isSignup && (first.isEmpty || last.isEmpty)) {
      setState(() => error = 'نام و نام خانوادگی را وارد کنید.');
      return;
    }

    if (isSignup &&
        (!RegExp(r'^[اآبپتثجچحخدذرزژسشصضطظعغفقکگلمنوهی]+(?: [اآبپتثجچحخدذرزژسشصضطظعغفقکگلمنوهی]+)*$').hasMatch(first) ||
         !RegExp(r'^[اآبپتثجچحخدذرزژسشصضطظعغفقکگلمنوهی]+(?: [اآبپتثجچحخدذرزژسشصضطظعغفقکگلمنوهی]+)*$').hasMatch(last))) {
      setState(() => error = 'نام و نام خانوادگی را فقط با حروف فارسی وارد کنید.');
      return;
    }

    setState(() {
      loading = true;
      error = null;
    });

    try {
      await AuthService.sendCode(
        phone: phone,
        fullName: isSignup ? fullName : null,
      );

      if (!mounted) return;

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => OtpPage(
            phone: phone,
            fullName: isSignup ? fullName : null,
            onAuthenticated: widget.onAuthenticated,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F5),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                elevation: 3,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.location_city,
                        size: 64,
                        color: Color(0xFF145A32),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'اطلس مشاغل مالای‌شیخ',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isSignup ? 'ساخت حساب کاربری' : 'ورود به حساب کاربری',
                        style: const TextStyle(fontSize: 17),
                      ),
                      const SizedBox(height: 24),
                      if (isSignup) ...[
                        TextField(
                          controller: firstNameController,
    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[اآبپتثجچحخدذرزژسشصضطظعغفقکگلمنوهی ]'))],
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'نام',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: lastNameController,
    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[اآبپتثجچحخدذرزژسشصضطظعغفقکگلمنوهی ]'))],
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'نام خانوادگی',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      TextField(
                        controller: phoneController,
                        keyboardType: TextInputType.phone,
                        maxLength: 11,
                        decoration: const InputDecoration(
                          labelText: 'شماره موبایل',
                          border: OutlineInputBorder(),
                          counterText: '',
                        ),
                      ),
                      if (error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          error!,
                          style: const TextStyle(color: Colors.red),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: loading ? null : _sendCode,
                          child: loading
                              ? const CircularProgressIndicator()
                              : const Text('دریافت کد تأیید'),
                        ),
                      ),
                      TextButton(
                        onPressed: loading
                            ? null
                            : () {
                                setState(() {
                                  isSignup = !isSignup;
                                  error = null;
                                });
                              },
                        child: Text(
                          isSignup
                              ? 'قبلاً حساب دارم؛ ورود'
                              : 'حساب کاربری ندارم؛ ثبت‌نام',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class OtpPage extends StatefulWidget {
  final String phone;
  final String? fullName;
  final VoidCallback onAuthenticated;

  const OtpPage({
    super.key,
    required this.phone,
    required this.fullName,
    required this.onAuthenticated,
  });

  @override
  State<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends State<OtpPage> {
  final codeController = TextEditingController();

  Timer? timer;
  int remaining = 180;
  int resendRemaining = 60;
  bool loading = false;
  String? error;

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (remaining > 0) remaining--;
        if (resendRemaining > 0) resendRemaining--;
      });
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    codeController.dispose();
    super.dispose();
  }

  String _formatTime(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _verify() async {
    final code = codeController.text.trim();

    if (!RegExp(r'^\d{5}$').hasMatch(code)) {
      setState(() => error = 'کد تأیید باید پنج رقم باشد.');
      return;
    }

    setState(() {
      loading = true;
      error = null;
    });

    try {
      await AuthService.verifyCode(phone: widget.phone, code: code);

      if (!mounted) return;

      widget.onAuthenticated();
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _resend() async {
    if (resendRemaining > 0 || loading) return;

    setState(() {
      loading = true;
      error = null;
    });

    try {
      await AuthService.sendCode(
        phone: widget.phone,
        fullName: widget.fullName,
      );

      if (mounted) {
        setState(() {
          remaining = 180;
          resendRemaining = 60;
          codeController.clear();
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تأیید شماره موبایل')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.sms_outlined,
                    size: 64,
                    color: Color(0xFF145A32),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'کد پنج‌رقمی ارسال‌شده را وارد کنید.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 17),
                  ),
                  const SizedBox(height: 8),
                  Text(widget.phone),
                  const SizedBox(height: 24),
                  TextField(
                    controller: codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 5,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 26,
                      letterSpacing: 12,
                    ),
                    decoration: const InputDecoration(
                      hintText: '-----',
                      counterText: '',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text('اعتبار کد: ${_formatTime(remaining)}'),
                  if (error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: loading ? null : _verify,
                      child: loading
                          ? const CircularProgressIndicator()
                          : const Text('تأیید و ورود به اطلس'),
                    ),
                  ),
                  TextButton(
                    onPressed: resendRemaining == 0 && !loading
                        ? _resend
                        : null,
                    child: Text(
                      resendRemaining == 0
                          ? 'ارسال مجدد کد'
                          : 'ارسال مجدد پس از ${_formatTime(resendRemaining)}',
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
}
