import 'package:flutter/material.dart';

import 'format.dart';
import 'report_screen.dart';
import 'widgets.dart';

class ChildrenScreen extends StatelessWidget {
  const ChildrenScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return CachedView(
      path: '/students',
      builder: (context, data) {
        final students =
            ((data as Map)['students'] as List).cast<Map<String, dynamic>>();
        if (students.isEmpty) {
          return emptyList(
              'هنوز دانش‌آموزی به حساب شما متصل نشده است.\nلطفاً به مدرسه اطلاع دهید.');
        }
        return ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(12),
          itemCount: students.length,
          itemBuilder: (context, i) {
            final s = students[i];
            final name = '${s['first_name']} ${s['last_name']}';
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  child: Text('${s['first_name']}'.isEmpty
                      ? '?'
                      : '${s['first_name']}'.substring(0, 1)),
                ),
                title: Text(name),
                subtitle: Text('کد دانش‌آموزی: ${faDigits(s['student_code'])}'),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ReportScreen(student: s),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
