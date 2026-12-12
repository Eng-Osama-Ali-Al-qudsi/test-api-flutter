import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app/routes/app_routes.dart';
import 'auth_controller.dart';
import '../../../core/settings/settings_page.dart';
import '../../../core/constants/api_config.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key, required this.isRegister});
  final bool isRegister;
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final controller = Get.find<AuthController>();
  bool _hidden = true;
  @override
  void initState() {
    super.initState();
    controller.clearError();
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    if (widget.isRegister) {
      controller.register(_email.text, _password.text);
    } else {
      controller.login(_email.text, _password.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final register = widget.isRegister;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Settings'.tr,
            onPressed: () => Get.to(() => const SettingsPage()),
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(
                        Icons.hub_outlined,
                        size: 32,
                        color: theme.colorScheme.onPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'TEST API  /  WEEK 07'.tr,
                    style: theme.textTheme.labelMedium?.copyWith(
                      letterSpacing: 2,
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    register ? 'Create your account'.tr : 'Welcome back.'.tr,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    register
                        ? 'Register to manage your categories.'.tr
                        : 'Sign in to your category workspace.'.tr,
                    style: theme.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 24),
                  Card(
                    elevation: 0,
                    color: theme.colorScheme.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Form(
                        key: _form,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _email,
                              textDirection: TextDirection.ltr,
                              keyboardType: TextInputType.emailAddress,
                              autofillHints: const [AutofillHints.email],
                              decoration: InputDecoration(
                                labelText: 'Email address'.tr,
                                prefixIcon: Icon(Icons.mail_outline),
                              ),
                              validator: (value) =>
                                  GetUtils.isEmail(value?.trim() ?? '')
                                  ? null
                                  : 'Enter a valid email address.'.tr,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _password,
                              textDirection: TextDirection.ltr,
                              obscureText: _hidden,
                              autofillHints: [
                                register
                                    ? AutofillHints.newPassword
                                    : AutofillHints.password,
                              ],
                              decoration: InputDecoration(
                                labelText: 'Password'.tr,
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  tooltip: _hidden
                                      ? 'Show password'.tr
                                      : 'Hide password'.tr,
                                  onPressed: () =>
                                      setState(() => _hidden = !_hidden),
                                  icon: Icon(
                                    _hidden
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                ),
                              ),
                              validator: (value) =>
                                  value == null || value.isEmpty
                                  ? 'Enter your password.'.tr
                                  : (register && value.length < 6
                                        ? 'Use at least 6 characters.'.tr
                                        : null),
                            ),
                            if (register) ...[
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _confirm,
                                textDirection: TextDirection.ltr,
                                obscureText: _hidden,
                                decoration: InputDecoration(
                                  labelText: 'Confirm password'.tr,
                                  prefixIcon: Icon(Icons.lock_reset),
                                ),
                                validator: (value) => value == _password.text
                                    ? null
                                    : 'Passwords do not match.'.tr,
                              ),
                            ],
                            const SizedBox(height: 20),
                            Obx(() {
                              final error = controller.error.value;
                              return error == null
                                  ? const SizedBox.shrink()
                                  : Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 12,
                                      ),
                                      child: Text(
                                        error.tr,
                                        style: TextStyle(
                                          color: theme.colorScheme.error,
                                        ),
                                      ),
                                    );
                            }),
                            Obx(
                              () => FilledButton(
                                onPressed: controller.busy.value
                                    ? null
                                    : _submit,
                                child: controller.busy.value
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Text(
                                        register
                                            ? 'Create account'.tr
                                            : 'Sign in'.tr,
                                      ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Obx(
                              () => TextButton(
                                onPressed: controller.busy.value
                                    ? null
                                    : () {
                                        controller.clearError();
                                        Get.offNamed(
                                          register
                                              ? AppRoutes.login
                                              : AppRoutes.register,
                                        );
                                      },
                                child: Text(
                                  register
                                      ? 'Already registered? Sign in'.tr
                                      : 'New here? Create an account'.tr,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (ApiConfig.baseUrl.startsWith('http://'))
                    Text(
                      'HTTP is not encrypted. Use a disposable test account only.'
                          .tr,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  const SizedBox(height: 12),
                  Center(
                    child: Text(
                      'Flutter · Dio · GetX · Drift · Hive',
                      textAlign: TextAlign.center,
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
