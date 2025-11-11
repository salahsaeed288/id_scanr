// lib/screens/audit_logs_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuditLogsScreen extends StatefulWidget {
  static const routeName = '/audit-logs';
  const AuditLogsScreen({super.key});
  @override
  _AuditLogsScreenState createState() => _AuditLogsScreenState();
}

class _AuditLogsScreenState extends State<AuditLogsScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('سجل العمليات')),
      body: StreamBuilder<QuerySnapshot>(
        stream: _db
            .collection('auditLogs')
            .orderBy('timestamp', descending: true)
            .limit(200)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError)
            return Center(child: Text('خطأ في تحميل السجلات'));
          if (!snapshot.hasData)
            return Center(child: CircularProgressIndicator());
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) return Center(child: Text('لا توجد سجلات بعد'));
          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (ctx, i) {
              final d = docs[i].data() as Map<String, dynamic>;
              final action = d['action'] ?? '---';
              final actor = d['actorEmail'] ?? d['actorUid'] ?? 'مجهول';
              final idNum = d['targetIdNumber'] ?? '---';
              final ts = d['timestamp'] != null
                  ? (d['timestamp'] as Timestamp).toDate().toLocal().toString()
                  : '—';
              return ListTile(
                leading: Icon(
                  action == 'create' ? Icons.add : Icons.delete,
                  color: action == 'create' ? Colors.green : Colors.red,
                ),
                title: Text('$action — $idNum'),
                subtitle: Text('بواسطة: $actor\nالوقت: $ts'),
                onTap: () {
                  // عرض تفاصيل قبل/بعد في حوار
                  showDialog(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: Text('تفاصيل السجل'),
                      content: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Action: $action'),
                            SizedBox(height: 8),
                            Text('Actor: $actor'),
                            SizedBox(height: 8),
                            Text('ID: $idNum'),
                            SizedBox(height: 8),
                            Text('Timestamp: $ts'),
                            SizedBox(height: 12),
                            Text('قبل:'),
                            Text(
                              d['before'] != null
                                  ? d['before'].toString()
                                  : '—',
                            ),
                            SizedBox(height: 8),
                            Text('بعد:'),
                            Text(
                              d['after'] != null ? d['after'].toString() : '—',
                            ),
                          ],
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text('إغلاق'),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
