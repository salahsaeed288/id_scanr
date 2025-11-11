// lib/screens/add_person_screen.dart  (مقتطف كامل مع الحفظ المرن)
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/firebase_service.dart';
import '../providers/auth_provider.dart';
// removed unused import

class AddPersonScreen extends StatefulWidget {
  static const routeName = '/add-person';
  const AddPersonScreen({super.key});
  @override
  _AddPersonScreenState createState() => _AddPersonScreenState();
}

class _AddPersonScreenState extends State<AddPersonScreen> {
  final _nameCtrl = TextEditingController();
  final _idCtrl = TextEditingController();
  final _crimeCtrl = TextEditingController();
  final _vehiclePlateCtrl = TextEditingController();
  final _vehicleTypeCtrl = TextEditingController();
  final _vehicleColorCtrl = TextEditingController();

  bool _saving = false;
  String? _msg;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final arg = ModalRoute.of(context)?.settings.arguments;
    if (arg != null) {
      if (arg is String) {
        // legacy: id path
        if (RegExp(r'^\d{11}$').hasMatch(arg)) _idCtrl.text = arg;
      } else if (arg is Map) {
        if (arg['id'] != null && RegExp(r'^\d{11}$').hasMatch(arg['id']))
          _idCtrl.text = arg['id'];
        if (arg['name'] != null) _nameCtrl.text = arg['name'];
        if (arg['path'] != null) {
          // optional: you can set image path to upload later
        }
      }
    }
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    final idn = _idCtrl.text.trim();
    final crime = _crimeCtrl.text.trim();
    final plate = _vehiclePlateCtrl.text.trim();
    final vtype = _vehicleTypeCtrl.text.trim();
    final vcolor = _vehicleColorCtrl.text.trim();

    // validation rule: allow if at least one significant field present
    final hasName = name.isNotEmpty;
    final hasId = RegExp(r'^\d{11}$').hasMatch(idn);
    final hasVehicle = plate.isNotEmpty;

    if (!hasName && !hasId && !hasVehicle) {
      setState(() {
        _msg =
            'يجب أن تدخل الاسم أو رقم الهوية الصحيح (11 رقم) أو رقم اللوحة على الأقل.';
      });
      return;
    }

    setState(() {
      _saving = true;
      _msg = null;
    });

    final fb = FirebaseService();
    final user = fb.currentUser;

    final payload = <String, dynamic>{
      'fullName': hasName ? name : null,
      'idNumber': hasId ? idn : null,
      'crimeType': crime.isNotEmpty ? crime : null,
      'vehiclePlate': plate.isNotEmpty ? plate : null,
      'vehicleType': vtype.isNotEmpty ? vtype : null,
      'vehicleColor': vcolor.isNotEmpty ? vcolor : null,
      'createdBy': user?.uid ?? 'unknown',
      // createdAt and fullName_lower are set in FirebaseService.addPerson
    };

    // remove nulls to avoid saving empty fields
    payload.removeWhere((k, v) => v == null);

    try {
      await fb.addPerson(payload);
      if (!mounted) return;
      setState(() {
        _msg = 'تمت الإضافة بنجاح.';
      });
      Navigator.pop(context, true);
    } catch (e) {
      setState(() {
        _msg = 'حدث خطأ أثناء الحفظ: $e';
      });
    } finally {
      setState(() {
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    if (!auth.isAdmin || auth.user == null) {
      // عرض تحذير إن حاول غير admin الوصول
      return Scaffold(
        appBar: AppBar(title: Text('إضافة شخص')),
        body: Center(child: Text('أنت غير مخول لإضافة سجلات.')),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text('إضافة / تعديل سجل')),
      body: Padding(
        padding: EdgeInsets.all(12),
        child: ListView(
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(labelText: 'الاسم الرباعي (اختياري)'),
            ),
            TextField(
              controller: _idCtrl,
              decoration: InputDecoration(
                labelText: 'رقم الهوية (11 رقم) (اختياري)',
              ),
            ),
            TextField(
              controller: _crimeCtrl,
              decoration: InputDecoration(labelText: 'نوع الجريمة (اختياري)'),
            ),
            Divider(),
            Text(
              'معلومات المركبة (اختياري):',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            TextField(
              controller: _vehiclePlateCtrl,
              decoration: InputDecoration(labelText: 'رقم اللوحة'),
            ),
            TextField(
              controller: _vehicleTypeCtrl,
              decoration: InputDecoration(labelText: 'نوع السيارة'),
            ),
            TextField(
              controller: _vehicleColorCtrl,
              decoration: InputDecoration(labelText: 'لون السيارة'),
            ),
            SizedBox(height: 12),
            if (_msg != null) Text(_msg!, style: TextStyle(color: Colors.red)),
            ElevatedButton(
              onPressed: _saving ? null : _save,
              child: _saving ? CircularProgressIndicator() : Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }
}
