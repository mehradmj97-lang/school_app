import 'package:flutter/material.dart';

import 'api.dart';
import 'format.dart';
import 'widgets.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key, required this.onChanged});
  final VoidCallback onChanged;

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  String _box = 'inbox';
  int _reload = 0;

  Future<void> _open(Map<String, dynamic> m) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MessageDetailScreen(message: m, box: _box),
      ),
    );
    if (!mounted) return;
    setState(() => _reload++);
    widget.onChanged();
  }

  Future<void> _compose() async {
    final sent = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const ComposeScreen()),
    );
    if (!mounted) return;
    if (sent == true) setState(() => _reload++);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: SegmentedButton<String>(
              segments: const <ButtonSegment<String>>[
                ButtonSegment<String>(value: 'inbox', label: Text('دریافتی')),
                ButtonSegment<String>(value: 'sent', label: Text('ارسال‌شده')),
              ],
              selected: {_box},
              onSelectionChanged: (s) => setState(() => _box = s.first),
            ),
          ),
          Expanded(
            child: CachedView(
              key: ValueKey(_box),
              path: '/messages?box=$_box',
              reloadToken: _reload,
              builder: (context, data) {
                final items = ((data as Map)['messages'] as List)
                    .cast<Map<String, dynamic>>();
                if (items.isEmpty) return emptyList('پیامی وجود ندارد.');
                return ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 88),
                  itemCount: items.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final m = items[i];
                    final unread = _box == 'inbox' && m['read'] != true;
                    return ListTile(
                      onTap: () => _open(m),
                      leading: Icon(unread
                          ? Icons.mark_email_unread
                          : Icons.mail_outline),
                      title: Text(
                        '${m['other_name']}',
                        style: TextStyle(
                            fontWeight:
                                unread ? FontWeight.bold : FontWeight.normal),
                      ),
                      subtitle: Text('${m['body']}',
                          maxLines: 2, overflow: TextOverflow.ellipsis),
                      trailing: Text(formatTimestamp(m['created_at'] as num),
                          style: const TextStyle(fontSize: 11)),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _compose,
        icon: const Icon(Icons.edit),
        label: const Text('پیام جدید'),
      ),
    );
  }
}

class MessageDetailScreen extends StatefulWidget {
  const MessageDetailScreen(
      {super.key, required this.message, required this.box});
  final Map<String, dynamic> message;
  final String box;

  @override
  State<MessageDetailScreen> createState() => _MessageDetailScreenState();
}

class _MessageDetailScreenState extends State<MessageDetailScreen> {
  @override
  void initState() {
    super.initState();
    _markRead();
  }

  Future<void> _markRead() async {
    if (widget.box != 'inbox' || widget.message['read'] == true) return;
    try {
      await Api.instance.post('/messages/${widget.message['id']}/read', {});
    } catch (_) {
      // بدون اتصال بعداً دوباره خوانده‌شده می‌شود
    }
  }

  Future<void> _reply() async {
    final m = widget.message;
    final sent = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ComposeScreen(
          recipientId: (m['other_id'] as num).toInt(),
          recipientName: '${m['other_name']}',
        ),
      ),
    );
    if (sent == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.message;
    final inbox = widget.box == 'inbox';
    final student = m['student_name'];
    return Scaffold(
      appBar: AppBar(title: Text('${m['other_name']}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '${inbox ? 'از' : 'به'}: ${m['other_name']}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(formatTimestamp(m['created_at'] as num),
              style: const TextStyle(fontSize: 12, color: Colors.grey)),
          if (student != null) ...[
            const SizedBox(height: 4),
            Text('درباره‌ی: $student', style: const TextStyle(fontSize: 12)),
          ],
          const Divider(height: 32),
          SelectableText('${m['body']}', style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 32),
          if (inbox)
            FilledButton.icon(
              onPressed: _reply,
              icon: const Icon(Icons.reply),
              label: const Text('پاسخ'),
            ),
        ],
      ),
    );
  }
}

class ComposeScreen extends StatefulWidget {
  const ComposeScreen({super.key, this.recipientId, this.recipientName});
  final int? recipientId;
  final String? recipientName;

  @override
  State<ComposeScreen> createState() => _ComposeScreenState();
}

class _ComposeScreenState extends State<ComposeScreen> {
  final _body = TextEditingController();
  List<Map<String, dynamic>> _contacts = [];
  int? _recipientId;
  String? _recipientName;
  bool _busy = false;
  bool _loadingContacts = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _recipientId = widget.recipientId;
    _recipientName = widget.recipientName;
    if (_recipientId == null) _loadContacts();
  }

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  Future<void> _loadContacts() async {
    setState(() => _loadingContacts = true);
    try {
      final r = await Api.instance.getCached('/messages/contacts');
      final list =
          ((r.data as Map)['contacts'] as List).cast<Map<String, dynamic>>();
      if (!mounted) return;
      setState(() {
        _contacts = list;
        _loadingContacts = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loadingContacts = false;
      });
    }
  }

  Future<void> _pickRecipient() async {
    if (_contacts.isEmpty) return;
    final picked = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('گیرنده'),
        children: [
          for (final c in _contacts)
            SimpleDialogOption(
              onPressed: () => Navigator.of(ctx).pop(c),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      '${c['name']} (${kRoleLabels[c['role']] ?? c['role']})'),
                  if ('${c['students'] ?? ''}'.isNotEmpty)
                    Text('${c['students']}',
                        style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
        ],
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _recipientId = (picked['id'] as num).toInt();
      _recipientName = '${picked['name']}';
    });
  }

  Future<void> _send() async {
    final text = _body.text.trim();
    if (_recipientId == null) {
      setState(() => _error = 'گیرنده را انتخاب کنید');
      return;
    }
    if (text.isEmpty) {
      setState(() => _error = 'متن پیام را بنویسید');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Api.instance
          .post('/messages', {'recipient_id': _recipientId, 'body': text});
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('پیام ارسال شد')));
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final fixed = widget.recipientId != null;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('پیام جدید')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.person_outline),
              title: Text(_recipientName ?? 'انتخاب گیرنده'),
              subtitle: fixed || _loadingContacts || _contacts.isNotEmpty
                  ? null
                  : const Text('گیرنده‌ای برای شما تعریف نشده است'),
              trailing: _loadingContacts
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : (fixed ? null : const Icon(Icons.arrow_drop_down)),
              onTap: fixed ? null : _pickRecipient,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _body,
            minLines: 5,
            maxLines: 10,
            maxLength: 2000,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              labelText: 'متن پیام',
              alignLabelWithHint: true,
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: TextStyle(color: scheme.error)),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy ? null : _send,
            icon: _busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.send),
            label: const Text('ارسال'),
          ),
        ],
      ),
    );
  }
}
