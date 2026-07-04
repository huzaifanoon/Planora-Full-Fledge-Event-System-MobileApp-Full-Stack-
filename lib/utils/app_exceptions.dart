class AppExceptions implements Exception {
  final String message;
  final String? prefix;

  AppExceptions([this.message = '', this.prefix]);

  @override
  String toString() {
    return "${prefix ?? ''}${message.isNotEmpty ? message : 'An error occurred'}";
  }
}

class AuthException extends AppExceptions {
  AuthException([String message = '']) : super(message, 'Authentication Error: ');
}

class NetworkException extends AppExceptions {
  NetworkException([String message = '']) : super(message, 'Network Error: ');
}

class StorageException extends AppExceptions {
  StorageException([String message = '']) : super(message, 'Storage Error: ');
}

class ValidationException extends AppExceptions {
  ValidationException([String message = '']) : super(message, 'Validation Error: ');
}
