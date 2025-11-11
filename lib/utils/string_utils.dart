// lib/utils/string_utils.dart

/// تطبيع الاسم العربي — إزالة التشكيل، تطبيع الألف والهمزات، حذف التمديد، تحويل للحروف الصغيرة، حذف مسافات زائدة
String normalizeArabic(String input) {
  if (input == null) return '';
  var s = input.trim().toLowerCase();

  // إزالة تشكيل (harakat)
  const harakat = [
    '\u0610','\u0611','\u0612','\u0613','\u0614','\u0615','\u0616','\u0617','\u0618','\u0619','\u061A',
    '\u064B','\u064C','\u064D','\u064E','\u064F','\u0650','\u0651','\u0652','\u0653','\u0654','\u0655'
  ];
  harakat.forEach((ch) { s = s.replaceAll(ch, ''); });

  // إزالة tatweel
  s = s.replaceAll('\u0640', '');

  // تطبيع الهمزة و الألف
  s = s.replaceAll('إ', 'ا');
  s = s.replaceAll('أ', 'ا');
  s = s.replaceAll('آ', 'ا');
  s = s.replaceAll('ى', 'ي'); // خيار: أو نطبع ى -> ا حسب رغبتك
  s = s.replaceAll('ئ', 'ي');
  s = s.replaceAll('ؤ', 'و');

  // تطبيع taa marbuta
  s = s.replaceAll('ة', 'ه');

  // إزالة علامات غير الحروف/أرقام (نترك مسافات)
  s = s.replaceAll(RegExp(r'[^\u0600-\u06FFa-z0-9\s]'), '');

  // تقليل المسافات المتكررة
  s = s.replaceAll(RegExp(r'\s+'), ' ').trim();

  return s;
}

/// Levenshtein distance (classic)
int levenshteinDistance(String s, String t) {
  if (s == t) return 0;
  if (s.isEmpty) return t.length;
  if (t.isEmpty) return s.length;
  final v0 = List<int>.generate(t.length + 1, (i) => i);
  final v1 = List<int>.filled(t.length + 1, 0);
  for (var i = 0; i < s.length; i++) {
    v1[0] = i + 1;
    for (var j = 0; j < t.length; j++) {
      final cost = s[i] == t[j] ? 0 : 1;
      v1[j + 1] = [
        v1[j] + 1,
        v0[j + 1] + 1,
        v0[j] + cost
      ].reduce((a, b) => a < b ? a : b);
    }
    for (var j = 0; j < v0.length; j++) v0[j] = v1[j];
  }
  return v1[t.length];
}

/// similarity score between 0..1 (1==identical)
double similarityScore(String a, String b) {
  if (a.isEmpty && b.isEmpty) return 1.0;
  if (a.isEmpty || b.isEmpty) return 0.0;
  final dist = levenshteinDistance(a, b);
  final maxLen = a.length > b.length ? a.length : b.length;
  return 1.0 - (dist / maxLen);
}
