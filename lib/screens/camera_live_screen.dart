// lib/screens/camera_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// شاشة الكاميرا البسيطة.
/// - تفتح الكاميرا لالتقاط صورة (باستخدام image_picker).
/// - تعرض معاينة للصورة الملتقطة.
/// - يوفر أزرار: تأكيد (إرجاع مسار الملف للصفحة السابقة)، إعادة التقاط، إلغاء.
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
  String? _error;

  @override
  void initState() {
    super.initState();
    // ابدأ الالتقاط فور فتح الشاشة (اختياري). إن رغبت يمكن استبداله بزر.
    WidgetsBinding.instance.addPostFrameCallback((_) => _captureImage());
  }

  Future<void> _captureImage() async {
    setState(() {
      _processing = true;
      _error = null;
    });
    try {
      final XFile? picked = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80, // جودة مناسبة للـ OCR مع تقليل الحجم
      );
      if (picked == null) {
        // المستخدم ألغى الالتقاط
        setState(() {
          _processing = false;
        });
        return;
      }
      setState(() {
        _pickedFile = picked;
      });
    } catch (e) {
      setState(() {
        _error = 'خطأ أثناء فتح الكاميرا: $e';
      });
    } finally {
      setState(() {
        _processing = false;
      });
    }
  }

  void _confirmAndReturn() {
    if (_pickedFile != null) {
      Navigator.of(context).pop(_pickedFile!.path);
    } else {
      Navigator.of(context).pop(null);
    }
  }

  void _cancelAndReturn() {
    Navigator.of(context).pop(null);
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = _pickedFile != null;
    return Scaffold(
      appBar: AppBar(
        title: Text('التقاط البطاقة'),
        actions: [
          IconButton(
            icon: Icon(Icons.close),
            onPressed: _cancelAndReturn,
          )
        ],
      ),
      body: Center(
        child: _processing
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text('جارٍ فتح الكاميرا...'),
                ],
              )
            : Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  children: [
                    Expanded(
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: hasImage
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.file(File(_pickedFile!.path), fit: BoxFit.contain),
                              )
                            : Center(child: Text('لم يتم التقاط صورة بعد')),
                      ),
                    ),
                    if (_error != null) Padding(padding: EdgeInsets.only(top:8), child: Text(_error!, style: TextStyle(color: Colors.red))),
                    SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _captureImage,
                            icon: Icon(Icons.camera_alt),
                            label: Text(hasImage ? 'إعادة التقاط' : 'التقاط'),
                          ),
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: hasImage ? _confirmAndReturn : null,
                            icon: Icon(Icons.check),
                            label: Text('تأكيد'),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.grey.shade200),
                      onPressed: _cancelAndReturn,
                      child: Text('إلغاء'),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
