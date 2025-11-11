// lib/widgets/person_card.dart
import 'package:flutter/material.dart';
import '../services/firebase_service.dart';

class PersonCard extends StatelessWidget {
  final dynamic doc; // DocumentSnapshot
  final bool canDelete;
  final VoidCallback? onDeleted;

  const PersonCard({super.key, required this.doc, this.canDelete = false, this.onDeleted});

  @override
  Widget build(BuildContext context) {
    final data = doc.data();
    return Card(
      child: ListTile(
        title: Text(data['fullName'] ?? '---'),
        subtitle: Text('الجريمة: ${data['crimeType'] ?? '---'}\nرقم الهوية: ${data['idNumber'] ?? '---'}'),
        isThreeLine: true,
        trailing: canDelete
            ? IconButton(
                icon: Icon(Icons.delete, color: Colors.red),
                onPressed: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: Text('تأكيد الحذف'),
                      content: Text('هل أنت متأكد من حذف هذا السجل؟'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(context, false), child: Text('إلغاء')),
                        TextButton(onPressed: () => Navigator.pop(context, true), child: Text('حذف')),
                      ],
                    ),
                  );
                  if (confirm == true) {
                    final fb = FirebaseService();
                    await fb.deletePersonByDocRef(doc.reference);
                    if (onDeleted != null) onDeleted!();
                  }
                },
              )
            : null,
      ),
    );
  }
}
