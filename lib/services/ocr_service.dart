// lib/services/ocr_service.dart
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrService {
  final TextRecognizer _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  Future<String?> extractIdFromImagePath(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final recognized = await _recognizer.processImage(inputImage);
    final text = recognized.text ?? ' ';
    // نبحث عن 11 رقم متتالي
    final regex = RegExp(r'\b\d{11}\b');
    final match = regex.firstMatch(text);
    String? candidate = match?.group(0);

    if (candidate == null) {
      final cleaned = text.replaceAll(RegExp(r'[\s\-]'), '');
      final m2 = RegExp(r'\d{11}').firstMatch(cleaned);
      candidate = m2?.group(0);
    }
    return candidate;
  }

  Future<void> dispose() async {
    _recognizer.close();
  }
}
