import 'package:flutter/material.dart';

import 'api.dart';

class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      color: scheme.tertiaryContainer,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(
        'اتصال برقرار نیست؛ آخرین اطلاعات ذخیره‌شده نمایش داده می‌شود.',
        style: TextStyle(color: scheme.onTertiaryContainer, fontSize: 13),
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 48),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('تلاش دوباره')),
          ],
        ),
      ),
    );
  }
}

/// لیست خالی که کشیدن‌برای‌بروزرسانی روی آن هم کار می‌کند.
Widget emptyList(String text) {
  return ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.all(32),
    children: [
      const SizedBox(height: 48),
      Text(text, textAlign: TextAlign.center),
    ],
  );
}

/// داده را از سرور می‌خواند، آخرین نتیجه را ذخیره می‌کند و بدون اتصال
/// از نسخه‌ی ذخیره‌شده نمایش می‌دهد. builder باید یک لیست قابل اسکرول برگرداند.
class CachedView extends StatefulWidget {
  const CachedView({
    super.key,
    required this.path,
    required this.builder,
    this.reloadToken = 0,
  });

  final String path;
  final Widget Function(BuildContext context, dynamic data) builder;
  final int reloadToken;

  @override
  State<CachedView> createState() => _CachedViewState();
}

class _CachedViewState extends State<CachedView> {
  CachedResult? _result;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(CachedView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reloadToken != widget.reloadToken) {
      _load();
    }
  }

  Future<void> _load() async {
    try {
      final result = await Api.instance.getCached(widget.path);
      if (!mounted) return;
      setState(() {
        _result = result;
        _error = null;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
      if (_result != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    if (result == null) {
      if (_loading) {
        return const Center(child: CircularProgressIndicator());
      }
      return ErrorView(
        message: _error ?? 'خطای ناشناخته',
        onRetry: () {
          setState(() => _loading = true);
          _load();
        },
      );
    }
    return Column(
      children: [
        if (result.offline) const OfflineBanner(),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: widget.builder(context, result.data),
          ),
        ),
      ],
    );
  }
}

/// پنجره‌ی تنظیم آدرس سرور؛ اگر ذخیره شود true برمی‌گرداند.
Future<bool> showServerDialog(BuildContext context) async {
  final controller = TextEditingController(text: Api.instance.baseUrl);
  String? error;
  final saved = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) => AlertDialog(
        title: const Text('آدرس سرور'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              keyboardType: TextInputType.url,
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                hintText: 'https://school.example.ir',
                errorText: error,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'آدرسی را که مدرسه به شما داده است وارد کنید.',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () async {
              final problem = Api.checkServerUrl(controller.text);
              if (problem != null) {
                setLocal(() => error = problem);
                return;
              }
              await Api.instance.setServerUrl(controller.text);
              if (ctx.mounted) Navigator.of(ctx).pop(true);
            },
            child: const Text('ذخیره'),
          ),
        ],
      ),
    ),
  );
  return saved ?? false;
}
