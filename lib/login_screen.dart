
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:crypto/crypto.dart';

import 'api.dart';
import 'widgets.dart';
import 'offline_admin_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _user = TextEditingController();
  final _pass = TextEditingController();

  static const FlutterSecureStorage _secureStorage =
      FlutterSecureStorage();

  static const String _saltKey = 'offline_admin_salt';
  static const String _hashKey = 'offline_admin_hash';

  bool _busy = false;
  bool _hide = true;
  String? _error;

  @override
  void dispose() {
    _user.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _editServer() async {
    final ok = await showServerDialog(context);
    if (ok && mounted) setState(() {});
  }

  Future<void> _submit() async {
    if (_busy) return;

    final user = _user.text.trim();
    final pass = _pass.text;

    if (user.isEmpty || pass.isEmpty) {
      setState(() => _error = 'نام کاربری و رمز عبور را وارد کنید');
      return;
    }

    if (Api.instance.baseUrl.isEmpty) {
      final ok = await showServerDialog(context);
      if (!ok || !mounted) return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await Api.instance.login(user, pass);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _error = e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'خطا در ورود به سامانه');
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  String _makeSalt() {
    final random = Random.secure();

    return List.generate(
      32,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  String _hashPassword(String salt, String password) {
    final bytes = utf8.encode('$salt:$password');
    return sha256.convert(bytes).toString();
  }

  Future<void> _offlineAccess() async {
    try {
      final salt = await _secureStorage.read(key: _saltKey);
      final savedHash = await _secureStorage.read(key: _hashKey);

      final isFirstTime = salt == null || savedHash == null;

      final result = await _showOfflinePasswordDialog(
        setup: isFirstTime,
        salt: salt,
        savedHash: savedHash,
      );

      if (result && mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const OfflineAdminScreen(),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('خطا در دسترسی امن به رمز مدیر'),
        ),
      );
    }
  }

  Future<bool> _showOfflinePasswordDialog({
    required bool setup,
    String? salt,
    String? savedHash,
  }) async {
    final passwordController = TextEditingController();
    final confirmController = TextEditingController();

    String? error;
    bool hidePassword = true;
    bool hideConfirm = true;

    try {
      final result = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                title: Text(
                  setup
                      ? 'تعیین رمز مدیر آفلاین'
                      : 'ورود مدیر آفلاین',
                ),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lock_outline,
                        size: 48,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: passwordController,
                        obscureText: hidePassword,
                        autofocus: true,
                        decoration: InputDecoration(
                          labelText: 'رمز مدیر',
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: Icon(
                              hidePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () {
                              setDialogState(() {
                                hidePassword = !hidePassword;
                              });
                            },
                          ),
                        ),
                      ),
                      if (setup) ...[
                        const SizedBox(height: 14),
                        TextField(
                          controller: confirmController,
                          obscureText: hideConfirm,
                          decoration: InputDecoration(
                            labelText: 'تکرار رمز مدیر',
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              icon: Icon(
                                hideConfirm
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () {
                                setDialogState(() {
                                  hideConfirm = !hideConfirm;
                                });
                              },
                            ),
                          ),
                        ),
                      ],
                      if (error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      if (setup) ...[
                        const SizedBox(height: 12),
                        const Text(
                          'رمز باید حداقل ۶ کاراکتر داشته باشد.',
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.of(dialogContext).pop(false);
                    },
                    child: const Text('انصراف'),
                  ),
                  FilledButton(
                    onPressed: () async {
                      final password = passwordController.text;

                      if (password.isEmpty) {
                        setDialogState(() {
                          error = 'رمز را وارد کنید';
                        });
                        return;
                      }

                      if (setup) {
                        if (password.length < 6) {
                          setDialogState(() {
                            error = 'رمز باید حداقل ۶ کاراکتر باشد';
                          });
                          return;
                        }

                        if (password != confirmController.text) {
                          setDialogState(() {
                            error = 'تکرار رمز با رمز اصلی یکسان نیست';
                          });
                          return;
                        }

                        final newSalt = _makeSalt();
                        final newHash =
                            _hashPassword(newSalt, password);

                        await _secureStorage.write(
                          key: _saltKey,
                          value: newSalt,
                        );

                        await _secureStorage.write(
                          key: _hashKey,
                          value: newHash,
                        );

                        if (dialogContext.mounted) {
                          Navigator.of(dialogContext).pop(true);
                        }
                      } else {
                        if (salt == null || savedHash == null) {
                          setDialogState(() {
                            error = 'اطلاعات رمز مدیر معتبر نیست';
                          });
                          return;
                        }

                        final enteredHash =
                            _hashPassword(salt, password);

                        if (enteredHash != savedHash) {
                          setDialogState(() {
                            error = 'رمز مدیر اشتباه است';
                          });
                          return;
                        }

                        Navigator.of(dialogContext).pop(true);
                      }
                    },
                    child: Text(setup ? 'ثبت رمز' : 'ورود'),
                  ),
                ],
              );
            },
          );
        },
      );

      return result == true;
    } finally {
      passwordController.dispose();
      confirmController.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final server = Api.instance.baseUrl;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.school,
                    size: 80,
                    color: scheme.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Sarchahan School',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text('سامانه هوشمند مدیریت مدرسه'),
                  const SizedBox(height: 28),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          const Text(
                            'ورود به سامانه',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 20),
                          TextField(
                            controller: _user,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              labelText: 'نام کاربری یا کد ملی',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _pass,
                            obscureText: _hide,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              border: const OutlineInputBorder(),
                              labelText: 'رمز عبور',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _hide
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                                onPressed: () {
                                  setState(() => _hide = !_hide);
                                },
                              ),
                            ),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              _error!,
                              style: TextStyle(color: scheme.error),
                              textAlign: TextAlign.center,
                            ),
                          ],
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: FilledButton(
                              onPressed: _busy ? null : _submit,
                              child: _busy
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                      ),
                                    )
                                  : const Text('ورود'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _offlineAccess,
                    icon: const Icon(Icons.offline_bolt_outlined),
                    label: const Text(
                      'مدیریت آفلاین (با رمز مدیر)',
                    ),
                  ),
                  const SizedBox(height: 4),
                  TextButton.icon(
                    onPressed: _editServer,
                    icon: const Icon(Icons.dns_outlined),
                    label: Text(
                      server.isEmpty
                          ? 'تنظیم آدرس سرور'
                          : 'سرور: $server',
                      textDirection:
                          server.isEmpty ? null : TextDirection.ltr,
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
