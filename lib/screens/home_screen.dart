// lib/screens/home_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/firebase_service.dart';
import '../screens/camera_screen.dart';
import '../widgets/person_card.dart';
import '../providers/auth_provider.dart';
import '../utils/string_utils.dart';

class HomeScreen extends StatefulWidget {
  static const routeName = '/home';
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Controllers
  final TextEditingController idCtrl = TextEditingController();
  final TextEditingController nameCtrl = TextEditingController();

  // State
  bool _processing = false;
  bool _loadingLatest = true;
  bool _loadingSearch = false;
  String? _message;
  dynamic _foundDoc;
  List<dynamic> _searchResults = [];
  List<dynamic> _latestDocs = [];

  final FirebaseService _fb = FirebaseService();

  @override
  void initState() {
    super.initState();
    // تأجيل تحميل latest إلى ما بعد أن يجهز الـ provider (لكن نقوم بتحميلها أيضاً هنا)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadLatest();
    });
  }

  @override
  void dispose() {
    idCtrl.dispose();
    nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadLatest() async {
    setState(() {
      _loadingLatest = true;
      _latestDocs = [];
    });
    try {
      final docs = await _fb.getLatestPersons(limit: 10);
      setState(() {
        _latestDocs = docs;
      });
    } catch (e) {
      print('HomeScreen._loadLatest error: $e');
    } finally {
      setState(() {
        _loadingLatest = false;
      });
    }
  }

  // فتح الكاميرا والحصول على id/name ثم تنفيذ البحث بالأولوية
  Future<void> _openCameraAndExtract() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CameraScreen()),
    );

    if (result == null) return;

    final String? id = (result['id'] as String?)?.trim();
    final String? name = (result['name'] as String?)?.trim();

    if (id != null && id.isNotEmpty) {
      idCtrl.text = id;
      await _searchById(id);
      if (_foundDoc == null && name != null && name.isNotEmpty) {
        nameCtrl.text = name;
        await _searchByName(name);
      }
      return;
    }

    if (name != null && name.isNotEmpty) {
      nameCtrl.text = name;
      await _searchByName(name);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('لم يتم استخراج رقم أو اسم من الصورة.')));
    }
  }

  Future<void> _searchById(String id) async {
    if (!RegExp(r'^\d{11}$').hasMatch(id)) {
      setState(() {
        _message = 'رقم الهوية يجب أن يتكون من 11 رقمًا.';
        _foundDoc = null;
      });
      return;
    }
    setState(() {
      _processing = true;
      _message = 'جارٍ البحث عن: $id';
      _foundDoc = null;
      _searchResults = [];
    });
    try {
      final doc = await _fb.findPersonById(id);
      if (doc != null) {
        setState(() {
          _foundDoc = doc;
          _message = 'تم العثور على السجل.';
        });
      } else {
        setState(() {
          _foundDoc = null;
          _message = 'الرقم غير موجود.';
        });
      }
    } catch (e) {
      print('HomeScreen._searchById error: $e');
      setState(() {
        _message = 'حصل خطأ أثناء البحث بالهوية.';
      });
    } finally {
      setState(() {
        _processing = false;
      });
    }
  }

  Future<void> _searchByName(String name) async {
    final q = name.trim();
    if (q.isEmpty) {
      setState(() {
        _message = 'ادخل اسمًا للبحث.';
        _searchResults = [];
      });
      return;
    }

    setState(() {
      _loadingSearch = true;
      _message = null;
      _searchResults = [];
      _foundDoc = null;
    });

    try {
      final candidates = await _fb.fetchNameCandidates(q, limit: 200);
      final normQuery = normalizeArabic(q);

      final scored = <Map<String, dynamic>>[];
      for (final doc in candidates) {
        final Map<String, dynamic> data = (doc.data() as Map<String, dynamic>);
        final fullName = (data['fullName'] ?? '').toString();
        final fullLower = (data['fullName_lower'] ?? fullName.toLowerCase()).toString();
        final normFull = normalizeArabic(fullLower);
        final score = similarityScore(normQuery, normFull);
        scored.add({'doc': doc, 'score': score, 'fullName': fullName});
      }

      scored.sort((a, b) => (b['score'] as double).compareTo(a['score'] as double));
      const double threshold = 0.45;
      final filtered = scored.where((s) => (s['score'] as double) >= threshold).toList();

      setState(() {
        _searchResults = filtered.take(20).map((s) => s['doc']).toList();
        if (_searchResults.isEmpty) _message = 'لا توجد نتائج مطابقة بدرجة كافية.';
        else _message = 'عرض ${_searchResults.length} نتيجة تقريبية.';
      });
    } catch (e) {
      print('HomeScreen._searchByName error: $e');
      setState(() {
        _message = 'حصل خطأ أثناء البحث بالاسم.';
      });
    } finally {
      setState(() {
        _loadingSearch = false;
      });
    }
  }

  Future<void> _onManualSearchByIdPressed() async {
    final id = idCtrl.text.trim();
    await _searchById(id);
  }

  Future<void> _onManualSearchByNamePressed() async {
    final name = nameCtrl.text.trim();
    await _searchByName(name);
  }

  Future<void> _onDeletedFromCard() async {
    await _loadLatest();
    setState(() {
      _foundDoc = null;
      _searchResults = [];
      _message = 'تم الحذف.';
    });
  }

  @override
  Widget build(BuildContext context) {
    // نستخدم Consumer حتى تُعاد بناء الواجهة فور تغيّر AuthProvider
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        // طباعة تشخيصية قصيرة
        // (تفيد لمعرفة إن كان المستخدم محمّلًا وصلاحيات الأدمن)
        print('[HomeScreen] auth.loading=${auth.loading}, user=${auth.user?.uid}, isAdmin=${auth.isAdmin}');

        // أثناء تحميل حالة المصادقة نعرض مؤشر انتظار واضح (لا نعطي واجهة ناقصة)
        if (auth.loading) {
          return Scaffold(
            appBar: AppBar(title: Text('فحص رقم الهوية')),
            body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [CircularProgressIndicator(), SizedBox(height: 12), Text('جارٍ تحميل حالة المستخدم...')])),
          );
        }

        final isGuest = auth.user == null;
        final isAdmin = auth.user != null && auth.isAdmin;

        return Scaffold(
          appBar: AppBar(
            title: Text('فحص رقم الهوية'),
            actions: [
              if (!isGuest)
                IconButton(
                  icon: Icon(Icons.logout),
                  tooltip: 'تسجيل خروج',
                  onPressed: () async {
                    await auth.signOut();
                    // عند signOut سيُحدّث الـ provider الحالة
                  },
                ),
              // زر تطوير مؤقت (dev only) — احذفه في الإنتاج
              IconButton(
                icon: Icon(Icons.admin_panel_settings),
                tooltip: 'Toggle admin (dev only)',
                onPressed: () {
                  // لاحظ: هذا يغيّر الحالة محليًا للاختبار فقط
                  auth.isAdmin = !auth.isAdmin;
                  print('[DEV] HomeScreen toggled isAdmin -> ${auth.isAdmin}');
                  auth.notifyListeners();
                },
              ),
            ],
          ),
          body: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              children: [
                // أعلى: زر الكاميرا + إدخال ID + زر بحث
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: _processing ? null : _openCameraAndExtract,
                      icon: Icon(Icons.camera_alt),
                      label: Text('التقاط/قراءة'),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: idCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(labelText: 'رقم الهوية (11 رقم)'),
                      ),
                    ),
                    SizedBox(width: 8),
                    ElevatedButton(onPressed: _processing ? null : _onManualSearchByIdPressed, child: Text('بحث')),
                  ],
                ),

                SizedBox(height: 8),

                // حقل البحث بالاسم
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: nameCtrl,
                        decoration: InputDecoration(labelText: 'بحث بالاسم (قُم بتعديل الاسم المقترح)'),
                      ),
                    ),
                    SizedBox(width: 8),
                    ElevatedButton(onPressed: _loadingSearch ? null : _onManualSearchByNamePressed, child: Text('بحث بالاسم')),
                  ],
                ),

                SizedBox(height: 12),

                if (_processing) LinearProgressIndicator(),
                if (_message != null) Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text(_message!)),

                Expanded(child: _buildResultsArea(isAdmin: isAdmin)),
              ],
            ),
          ),
          floatingActionButton: isAdmin
              ? FloatingActionButton(
                  onPressed: () async {
                    final added = await Navigator.pushNamed(context, '/add-person');
                    if (added == true) _loadLatest();
                  },
                  child: Icon(Icons.person_add),
                  tooltip: 'إضافة سجل (Admin)',
                )
              : null,
        );
      },
    );
  }

  Widget _buildResultsArea({required bool isAdmin}) {
    if (_foundDoc != null) {
      return ListView(children: [
        PersonCard(doc: _foundDoc, canDelete: isAdmin, onDeleted: _onDeletedFromCard),
      ]);
    }

    if (_searchResults.isNotEmpty) {
      return ListView.builder(
        itemCount: _searchResults.length,
        itemBuilder: (ctx, i) {
          final doc = _searchResults[i];
          return PersonCard(
            doc: doc,
            canDelete: isAdmin,
            onDeleted: () {
              setState(() {
                _searchResults.removeAt(i);
              });
              _loadLatest();
            },
          );
        },
      );
    }

    if (_loadingLatest) {
      return Center(child: CircularProgressIndicator());
    }

    if (_latestDocs.isEmpty) {
      return Center(child: Text('لا توجد إضافات بعد'));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(padding: EdgeInsets.symmetric(vertical: 6), child: Text('أحدث 10 إضافات', style: TextStyle(fontWeight: FontWeight.bold))),
        Expanded(
          child: ListView.builder(
            itemCount: _latestDocs.length,
            itemBuilder: (ctx, i) {
              final doc = _latestDocs[i];
              return PersonCard(
                doc: doc,
                canDelete: isAdmin,
                onDeleted: () {
                  _loadLatest();
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
