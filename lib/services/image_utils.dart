// lib/services/image_utils.dart
import 'dart:io';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageUtils {
  static Future<String> preprocessAndSave(String originalPath) async {
    try {
      final bytes = await File(originalPath).readAsBytes();
      img.Image? image = img.decodeImage(bytes);
      if (image == null) return originalPath;
      image = img.copyResize(image, width: image.width > 1200 ? 1200 : image.width);
      image = img.grayscale(image);
      image = img.adjustColor(image, contrast: 1.05);
      final dir = await getTemporaryDirectory();
      final outPath = '${dir.path}/proc_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await File(outPath).writeAsBytes(img.encodeJpg(image, quality: 85));
      return outPath;
    } catch (e) {
      return originalPath;
    }
  }

  static Future<void> deleteTemp(String path) async {
    final f = File(path);
    if (await f.exists()) await f.delete();
  }
}
