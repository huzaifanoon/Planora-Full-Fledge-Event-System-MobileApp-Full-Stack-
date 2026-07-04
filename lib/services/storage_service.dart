import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class StorageServiceException implements Exception {
  const StorageServiceException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => 'StorageServiceException: $message';
}

class StorageService {
  StorageService();

  final String _imgbbApiKey = '07b5929db95735c159249b8c677b4454';
  
  final StreamController<double> _uploadProgressController =
      StreamController<double>.broadcast();

  Stream<double> get uploadProgress => _uploadProgressController.stream;

  Future<String> uploadProfileImage(String userId, File imageFile) {
    return _uploadFile(
      imageFile: imageFile,
      errorMessage: 'Could not upload profile image.',
    );
  }

  Future<String> uploadEventImage(String eventId, File imageFile) {
    return _uploadFile(
      imageFile: imageFile,
      errorMessage: 'Could not upload event image.',
    );
  }

  Future<String> uploadVendorPortfolioImage(String vendorId, File imageFile) {
    return _uploadFile(
      imageFile: imageFile,
      errorMessage: 'Could not upload vendor portfolio image.',
    );
  }

  Future<void> deleteFile(String url) async {
    // ImgBB API doesn't support deleting without a delete hash which we don't save.
    // For this free setup, we will just safely ignore deletions.
    return;
  }

  Future<String> _uploadFile({
    required File imageFile,
    required String errorMessage,
  }) async {
    try {
      _uploadProgressController.add(0.2);

      final url = Uri.parse('https://api.imgbb.com/1/upload');
      final request = http.MultipartRequest('POST', url);
      
      request.fields['key'] = _imgbbApiKey;
      request.files.add(await http.MultipartFile.fromPath('image', imageFile.path));

      _uploadProgressController.add(0.6);

      final response = await request.send();
      final responseData = await response.stream.toBytes();
      final result = String.fromCharCodes(responseData);
      final jsonResponse = jsonDecode(result);

      if (response.statusCode == 200 && jsonResponse['success'] == true) {
        _uploadProgressController.add(1.0);
        return jsonResponse['data']['url']; // Return the direct image URL from ImgBB
      } else {
        throw Exception(
          'ImgBB API returned error: ${jsonResponse['error']['message'] ?? 'Unknown error'}',
        );
      }
    } catch (error, stackTrace) {
      _throwStorageError(errorMessage, error, stackTrace);
    }
  }

  Never _throwStorageError(
    String message,
    Object error,
    StackTrace stackTrace,
  ) {
    Error.throwWithStackTrace(
      StorageServiceException(message, error),
      stackTrace,
    );
  }
}
