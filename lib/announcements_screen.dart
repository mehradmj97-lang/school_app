import 'package:flutter/material.dart';

import 'format.dart';
import 'widgets.dart';

class AnnouncementsScreen extends StatelessWidget {
  const AnnouncementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return CachedView(
      path: '/announcements',
      builder: (context, data) {
        final items = ((data as Map)['announcements'] as List)
            .cast<Map<String, dynamic>>();
        if (items.isEmpty) return emptyList('اطلاعیه‌ای وجود ندارد.');
        return ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(12),
          itemCount: items.length,
          itemBuilder: (context, i) {
            final a = items[i];
            final author = a['author_name'];
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${a['title']}',
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text('${a['body']}'),
                    const SizedBox(height: 12),
                    Text(
                      [
                        formatTimestamp(a['created_at'] as num),
                        audienceText(a),
                        if (author != null) '$author',
                      ].join('  •  '),
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
