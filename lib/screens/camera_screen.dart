// lib/screens/camera_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../services/image_utils.dart';
// ocr_service not used here; ML Kit used directly

/// شاشة التقاط الصورة + استخراج رقم الهوية والاسم ثم إرجاع النتيجة للصفحة السابقة.
/// عند التأكيد (تأكيد الصورة) تقوم الشاشة بمعالجة الصورة وملء result
/// وتعيد Map<String, dynamic> عبر Navigator.pop(context, result);
/// result keys: 'id' (String?، 11 رقم أو null), 'name' (String?، أو null), 'ocrText' (String raw OCR), 'imagePath' (String original path)
class CameraScreen extends StatefulWidget {
  static const routeName = '/camera-screen';
  const CameraScreen({super.key});
  @override
  _CameraScreenState createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  final ImagePicker _picker = ImagePicker();
  XFile? _pickedFile;
  bool _processing = false;
  String? _ocrText;
  String? _idCandidate;
  String? _nameCandidate;
  String? _error;

  @override
  void initState() {
    super.initState();
    // افتح الكاميرا مباشرة بعد فتح الشاشة
    WidgetsBinding.instance.addPostFrameCallback((_) => _captureImage());
  }

  Future<void> _captureImage() async {
    setState(() {
      _error = null;
      _pickedFile = null;
      _ocrText = null;
      _idCandidate = null;
      _nameCandidate = null;
    });
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (file == null) {
        // المستخدم ألغى الالتقاط -> ارجع null
        if (!mounted) return;
        Navigator.of(context).pop(null);
        return;
      }
      setState(() {
        _pickedFile = file;
      });
    } catch (e) {
      setState(() {
        _error = 'خطأ أثناء فتح الكاميرا: $e';
      });
    }
  }

  Future<void> _processImageAndExtract() async {
    if (_pickedFile == null) return;
    setState(() {
      _processing = true;
      _error = null;
      _ocrText = null;
      _idCandidate = null;
      _nameCandidate = null;
    });

    String? processedPath;
    try {
      // 1) معالجة محلية للصور (تصغير، grayscale، إلخ)
      processedPath = await ImageUtils.preprocessAndSave(_pickedFile!.path);

      // 2) استخدم ML Kit مباشرة للحصول على النص الكامل
      final inputImage = InputImage.fromFilePath(processedPath);
      final textRecognizer = TextRecognizer(
        script: TextRecognitionScript.latin,
      );
      final recognized = await textRecognizer.processImage(inputImage);
      await textRecognizer.close();

      final rawText = recognized.text;
      _ocrText = rawText;

      // 3) بحث عن ID (11 رقم) أولاً
      final idMatch = RegExp(r'\b\d{11}\b').firstMatch(rawText);
      if (idMatch != null) {
        _idCandidate = idMatch.group(0);
      } else {
        _idCandidate = null;
      }

      // 4) اقتراح اسم: نبحث عن أطول سطر يحتوي أحرف عربية/لاتينية أكثر من أرقام
      String? nameCand;
      for (final block in recognized.blocks) {
        for (final line in block.lines) {
          final s = line.text.trim();
          final letters = RegExp(r'[A-Za-z\u0600-\u06FF]').allMatches(s).length;
          final digits = RegExp(r'\d').allMatches(s).length;
          if (s.length >= 3 && letters > digits) {
            if (nameCand == null || s.length > nameCand.length) {
              nameCand = s;
            }
          }
        }
      }
      _nameCandidate = nameCand;

      // 5) بناء الناتج وإرجاعه (لا نحذف الملف الأصلي هنا، لكن نحذف الملف المعالج)
      final result = <String, dynamic>{
        'id': _idCandidate,
        'name': _nameCandidate,
        'ocrText': _ocrText,
        'imagePath': _pickedFile!.path,
      };

      // احذف الملف المعالج وليس الملف الأصلي (المستخدم قد يحتاجه).
      if (processedPath != _pickedFile!.path) {
        await ImageUtils.deleteTemp(processedPath);
      }

      // قم بإرجاع النتائج إلى الشاشة السابقة
      if (!mounted) return;
      Navigator.of(context).pop(result);
    } catch (e, st) {
      print('processImage error: $e\n$st');
      setState(() {
        _error = 'خطأ أثناء المعالجة: $e';
      });
    } finally {
      if (mounted)
        setState(() {
          _processing = false;
        });
    }
  }

  void _retake() {
    _captureImage();
  }

  void _cancel() {
    Navigator.of(context).pop(null);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('التقاط البطاقة وقراءة النص'),
        actions: [IconButton(icon: Icon(Icons.close), onPressed: _cancel)],
      ),
      body: _pickedFile == null
          ? Center(
              child: _error != null
                  ? Text(_error!, style: TextStyle(color: Colors.red))
                  : CircularProgressIndicator(),
            )
          : Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(
                        File(_pickedFile!.path),
                        fit: BoxFit.contain,
                        width: double.infinity,
                      ),
                    ),
                  ),
                  SizedBox(height: 8),
                  if (_processing) LinearProgressIndicator(),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _processing
                              ? null
                              : _processImageAndExtract,
                          icon: Icon(Icons.search),
                          label: Text('استخراج/بحث'),
                        ),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _processing ? null : _retake,
                          icon: Icon(Icons.camera_alt),
                          label: Text('إعادة التقاط'),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  // عرض التوقعات السريعة قبل الإرجاع (اختياري)
                  if (_ocrText != null) ...[
                    Text(
                      'نص OCR (مقتطف):',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 6),
                    Text(
                      _ocrText!.length > 200
                          ? _ocrText!.substring(0, 200) + '...'
                          : _ocrText!,
                    ),
                    SizedBox(height: 6),
                  ],
                  if (_idCandidate != null)
                    Text('رقم الهوية المقترح: $_idCandidate'),
                  if (_nameCandidate != null)
                    Text('الاسم المقترح: $_nameCandidate'),
                ],
              ),
            ),
    );
  }
}
