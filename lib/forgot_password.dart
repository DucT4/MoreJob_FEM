import 'package:flutter/material.dart';

import 'theme.dart';

const String forgotPasswordNotice =
    'Tính năng đặt lại mật khẩu đang được phát triển. Vui lòng liên hệ hỗ trợ.';

final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');
final RegExp _vnPhonePattern = RegExp(r'^0\d{9}$');

String? validateForgotPasswordContact(String? value) {
  final trimmed = value?.trim() ?? '';
  if (trimmed.isEmpty) {
    return 'Vui lòng nhập email hoặc số điện thoại.';
  }
  if (_emailPattern.hasMatch(trimmed) || _vnPhonePattern.hasMatch(trimmed)) {
    return null;
  }
  return 'Vui lòng nhập email hợp lệ hoặc số điện thoại gồm 10 chữ số bắt đầu bằng 0.';
}

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _contactController = TextEditingController();

  @override
  void dispose() {
    _contactController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(forgotPasswordNotice),
          backgroundColor: MoreJobColors.navy,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const MoreJobLogoText(fontSize: 21),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Quên mật khẩu',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: MoreJobColors.ink,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Nhập email hoặc số điện thoại đã đăng ký để nhận hướng dẫn đặt lại mật khẩu.',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: MoreJobColors.muted,
                          ),
                        ),
                        const SizedBox(height: 18),
                        TextFormField(
                          controller: _contactController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _submit(),
                          validator: validateForgotPasswordContact,
                          decoration: const InputDecoration(
                            labelText: 'Email/Số điện thoại',
                            hintText: 'name@company.com',
                            prefixIcon: Icon(Icons.mail_outline_rounded),
                          ),
                        ),
                        const SizedBox(height: 18),
                        FilledButton(
                          onPressed: _submit,
                          child: const Text('Gửi mã'),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          child: const Text('Quay lại đăng nhập'),
                        ),
                      ],
                    ),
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
