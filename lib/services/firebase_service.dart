// lib/services/firebase_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// خدمة تغليفية لجميع عمليات Firebase المستخدمة في التطبيق.
/// - Auth (signIn, signOut, currentUser)
/// - Firestore: persons collection (search by id, add, delete, get latest)
/// - fetchNameCandidates: تقليص المرشحين للبحث الضبابي بالاسم
/// - auditLogs: تسجيل عمليات الإنشاء والحذف
class FirebaseService {
  final FirebaseAuth auth = FirebaseAuth.instance;
  final FirebaseFirestore db = FirebaseFirestore.instance;

  // ----------------- Authentication -----------------

  /// تسجيل الدخول بواسطة email/password
  Future<UserCredential> signIn(String email, String password) {
    return auth.signInWithEmailAndPassword(email: email, password: password);
  }

  /// تسجيل الخروج
  Future<void> signOut() => auth.signOut();

  /// المستخدم الحالي (أو null)
  User? get currentUser => auth.currentUser;

  // ----------------- Authorization helper -----------------

  /// هل المستخدم الحالي 'admin' بناءً على مستند users/{uid}.role == 'admin'
  Future<bool> isAdmin() async {
    try {
      final user = auth.currentUser;
      if (user == null) return false;
      final doc = await db.collection('users').doc(user.uid).get();
      if (!doc.exists) return false;
      final data = doc.data();
      if (data == null) return false;
      final role = data['role'];
      return role != null && role.toString().toLowerCase() == 'admin';
    } catch (e) {
      print('FirebaseService.isAdmin error: $e');
      return false;
    }
  }

  // ----------------- Persons (persons collection) -----------------

  /// البحث بدقة عن شخص بواسطة رقم الهوية (11 رقم) — يعيد أول مستند إن وجد أو null
  Future<QueryDocumentSnapshot<Map<String, dynamic>>?> findPersonById(String idNumber) async {
    try {
      final q = await db.collection('persons').where('idNumber', isEqualTo: idNumber).limit(1).get();
      if (q.docs.isNotEmpty) {
        return q.docs.first as QueryDocumentSnapshot<Map<String, dynamic>>;
      }
      return null;
    } catch (e) {
      print('findPersonById error: $e');
      rethrow;
    }
  }

  /// إضافة شخص (payload مرن) — يضع createdAt و fullName_lower إن وُجد fullName
  Future<DocumentReference<Map<String, dynamic>>> addPerson(Map<String, dynamic> person) async {
    try {
      // تهيئة الحقول المساعدة
      if (person['fullName'] != null && person['fullName'] is String) {
        person['fullName_lower'] = (person['fullName'] as String).toLowerCase();
      }
      person['createdAt'] = FieldValue.serverTimestamp();

      final docRef = await db.collection('persons').add(person);

      // سجلّ العملية في auditLogs (محاولة فقط — لا نوقف العملية الأساسية لو فشل)
      await _logAudit(
        action: 'create',
        actorUid: auth.currentUser?.uid,
        actorEmail: auth.currentUser?.email,
        targetIdNumber: person['idNumber']?.toString(),
        targetDocId: docRef.id,
        before: null,
        after: person,
      );

      return docRef;
    } catch (e) {
      print('addPerson error: $e');
      rethrow;
    }
  }

  /// حذف سجل person عبر Reference — يسجل قبل الحذف الحالة السابقة
  Future<void> deletePersonByDocRef(DocumentReference ref) async {
    try {
      final snapshot = await ref.get();
      final beforeData = snapshot.exists ? (snapshot.data() as Map<String, dynamic>?) : null;
      final targetIdNumber = beforeData != null ? beforeData['idNumber'] : null;

      await ref.delete();

      await _logAudit(
        action: 'delete',
        actorUid: auth.currentUser?.uid,
        actorEmail: auth.currentUser?.email,
        targetIdNumber: targetIdNumber?.toString(),
        targetDocId: ref.id,
        before: beforeData,
        after: null,
      );
    } catch (e) {
      print('deletePersonByDocRef error: $e');
      rethrow;
    }
  }

  /// جلب أحدث السجلات مرتبة تنازلياً حسب createdAt (آخر الإضافات)
  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> getLatestPersons({int limit = 10}) async {
    try {
      final q = await db.collection('persons').orderBy('createdAt', descending: true).limit(limit).get();
      return q.docs.cast<QueryDocumentSnapshot<Map<String, dynamic>>>();
    } catch (e) {
      print('getLatestPersons error: $e');
      rethrow;
    }
  }

  // ----------------- Name candidates for fuzzy search -----------------

  /// جلب مرشحين للأسماء بناءً على بادئة لتقليص النتائج قبل التطبيق المحلي للتشابه
  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> fetchNameCandidates(String query, {int limit = 50}) async {
    try {
      final q = query.trim();
      if (q.isEmpty) return [];
      // استخدم أول حرفين لتقليص — قابل للتعديل
      final key = q.length <= 2 ? q.toLowerCase() : q.substring(0, 2).toLowerCase();
      final snap = await db
          .collection('persons')
          .orderBy('fullName_lower')
          .startAt([key])
          .endAt([key + '\uf8ff'])
          .limit(limit)
          .get();
      return snap.docs.cast<QueryDocumentSnapshot<Map<String, dynamic>>>();
    } catch (e) {
      print('fetchNameCandidates error: $e');
      rethrow;
    }
  }

  // ----------------- Audit logging -----------------

  /// دالة مساعدة لتسجيل عمليات الإنشاء والحذف في مجموعة auditLogs
  Future<void> _logAudit({
    required String action,
    String? actorUid,
    String? actorEmail,
    String? targetIdNumber,
    String? targetDocId,
    Map<String, dynamic>? before,
    Map<String, dynamic>? after,
  }) async {
    try {
      final payload = <String, dynamic>{
        'action': action,
        'actorUid': actorUid,
        'actorEmail': actorEmail,
        'targetIdNumber': targetIdNumber,
        'targetDocId': targetDocId,
        'before': before,
        'after': after,
        'timestamp': FieldValue.serverTimestamp(),
      };
      await db.collection('auditLogs').add(payload);
    } catch (e) {
      print('Failed to write audit log: $e');
      // لا نرمي الخطأ لعدم تعطيل العملية الأساسية
    }
  }
}
