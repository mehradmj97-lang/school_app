import 'package:flutter/material.dart';

import 'api.dart';
import 'format.dart';
import 'widgets.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key, required this.student});
  final Map<String, dynamic> student;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  String? _term; // null یعنی همه‌ی نیم‌سال‌ها
  List<String> _terms = [];

  @override
  void initState() {
    super.initState();
    _loadTerms();
  }

  Future<void> _loadTerms() async {
    try {
      final r = await Api.instance.getCached('/terms');
      final list = ((r.data as Map)['terms'] as List).map((e) => '$e').toList();
      if (!mounted) return;
      setState(() => _terms = list);
    } catch (_) {
      // نبودن لیست نیم‌سال‌ها مانع نمایش کارنامه نیست
    }
  }

  String get _path {
    final code = Uri.encodeComponent('${widget.student['student_code']}');
    final term = _term;
    final query = term == null ? '' : '?term=${Uri.encodeQueryComponent(term)}';
    return '/students/$code/report$query';
  }

  @override
  Widget build(BuildContext context) {
    final name =
        '${widget.student['first_name']} ${widget.student['last_name']}';
    return Scaffold(
      appBar: AppBar(title: Text(name)),
      body: Column(
        children: [
          if (_terms.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: const Text('همه'),
                      selected: _term == null,
                      onSelected: (_) => setState(() => _term = null),
                    ),
                  ),
                  for (final t in _terms)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        label: Text(faDigits(t)),
                        selected: _term == t,
                        onSelected: (_) => setState(() => _term = t),
                      ),
                    ),
                ],
              ),
            ),
          Expanded(
            child: CachedView(
              key: ValueKey(_path),
              path: _path,
              builder: _buildReport,
            ),
          ),
        ],
      ),
    );
  }

  double? _classAverage(List<Map<String, dynamic>> all, String subject,
      String term) {
    for (final c in all) {
      if (c['subject'] == subject && c['term'] == term) {
        return (c['average'] as num?)?.toDouble();
      }
    }
    return null;
  }

  Widget _buildReport(BuildContext context, dynamic data) {
    final map = data as Map;
    final classes = (map['classes'] as List).map((e) => '$e').toList();
    final subjects = (map['subjects'] as List).cast<Map<String, dynamic>>();
    final classAverages =
        (map['class_averages'] as List).cast<Map<String, dynamic>>();
    final attendance = (map['attendance'] as List).cast<Map<String, dynamic>>();
    final overall = map['overall_average'] as num?;
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(12),
      children: [
        Card(
          color: scheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  classes.isEmpty ? 'کلاس: -' : 'کلاس: ${classes.join('، ')}',
                  style: TextStyle(color: scheme.onPrimaryContainer),
                ),
                const SizedBox(height: 8),
                Text(
                  'معدل کل: ${formatNumber(overall)}',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Text('حضور و غیاب',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ),
        if (attendance.isEmpty)
          const Text('هنوز حضور و غیابی ثبت نشده است.')
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final a in attendance)
                Chip(
                  label: Text(
                      '${kAttendanceLabels[a['status']] ?? a['status']}: ${faDigits(a['count'])}'),
                ),
            ],
          ),
        const Padding(
          padding: EdgeInsets.only(top: 16, bottom: 8),
          child: Text('نمرات',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ),
        if (subjects.isEmpty)
          const Text('هنوز نمره‌ای ثبت نشده است.')
        else
          for (final s in subjects) _subjectCard(s, classAverages),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _subjectCard(
      Map<String, dynamic> s, List<Map<String, dynamic>> classAverages) {
    final avg = (s['average'] as num?)?.toDouble() ?? 0;
    final classAvg = _classAverage(classAverages, '${s['subject']}', '${s['term']}');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('${s['subject']}',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600)),
                ),
                Text(formatNumber(avg),
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 4),
            Text('نیم‌سال: ${faDigits(s['term'])}',
                style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: (avg / 20).clamp(0.0, 1.0).toDouble(),
              minHeight: 8,
            ),
            if (classAvg != null) ...[
              const SizedBox(height: 6),
              Text('میانگین کلاس: ${formatNumber(classAvg)}',
                  style: const TextStyle(fontSize: 12)),
            ],
          ],
        ),
      ),
    );
  }
}
