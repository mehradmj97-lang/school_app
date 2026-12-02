import 'package:flutter/material.dart';

import 'api.dart';
import 'format.dart';
import 'widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Future<void> _editServer() async {
    final ok = await showServerDialog(context);
    if (ok && mounted) setState(() {});
  }

  Future<void> _changePassword() async {
    final oldPass = TextEditingController();
    final newPass = TextEditingController();
    final repeat = TextEditingController();
    String? error;
    final done = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('تغییر رمز عبور'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: oldPass,
                  obscureText: true,
                  decoration: const InputDecoration(
                      labelText: 'رمز فعلی', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: newPass,
                  obscureText: true,
                  decoration: const InputDecoration(
                      labelText: 'رمز جدید (حداقل ۸ نویسه)',
                      border: OutlineInputBorder()),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: repeat,
                  obscureText: true,
                  decoration: InputDecoration(
                      labelText: 'تکرار رمز جدید',
                      border: const OutlineInputBorder(),
                      errorText: error),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () async {
                if (newPass.text.length < 8) {
                  setLocal(() => error = 'رمز جدید حداقل ۸ نویسه باشد');
                  return;
                }
                if (newPass.text != repeat.text) {
                  setLocal(() => error = 'تکرار رمز با رمز جدید یکی نیست');
                  return;
                }
                try {
                  await Api.instance.post('/auth/change-password', {
                    'old_password': oldPass.text,
                    'new_password': newPass.text,
                  });
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } on ApiException catch (e) {
                  setLocal(() => error = e.message);
                }
              },
              child: const Text('ذخیره'),
            ),
          ],
        ),
      ),
    );
    if (done == true && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('رمز عبور تغییر کرد')));
    }
  }

  Future<void> _logout() async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('خروج از حساب'),
        content: const Text(
            'با خروج، اطلاعات ذخیره‌شده‌ی آفلاین از روی گوشی پاک می‌شود. ادامه می‌دهید؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('خروج'),
          ),
        ],
      ),
    );
    if (sure == true) await Api.instance.logout();
  }

  @override
  Widget build(BuildContext context) {
    final api = Api.instance;
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person)),
            title: Text(api.fullName.isEmpty ? api.username : api.fullName),
            subtitle: Text(
                '${kRoleLabels[api.role] ?? api.role}  •  ${api.username}'),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.dns_outlined),
            title: const Text('آدرس سرور'),
            subtitle: Text(api.baseUrl.isEmpty ? '-' : api.baseUrl,
                textDirection: TextDirection.ltr),
            onTap: _editServer,
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.lock_reset),
            title: const Text('تغییر رمز عبور'),
            onTap: _changePassword,
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('خروج از حساب'),
            onTap: _logout,
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: Text('نسخه ${faDigits('1.0.0')}',
              style: const TextStyle(fontSize: 12, color: Colors.grey)),
        ),
      ],
    );
  }
}
