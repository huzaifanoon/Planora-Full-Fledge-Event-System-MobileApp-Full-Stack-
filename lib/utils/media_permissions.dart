import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

/// Requests camera or gallery access before opening the image picker.
Future<bool> requestMediaPermission(ImageSource source) async {
  if (source == ImageSource.camera) {
    final status = await Permission.camera.request();
    return status.isGranted;
  }

  if (Platform.isAndroid) {
    var status = await Permission.photos.request();
    if (!status.isGranted && !status.isLimited) {
      status = await Permission.storage.request();
    }
    return status.isGranted || status.isLimited;
  }

  final status = await Permission.photos.request();
  return status.isGranted || status.isLimited;
}
