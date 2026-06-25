class ServerException implements Exception {
  final String message;
  final int?   statusCode;
  const ServerException({this.message = 'Server error', this.statusCode});
}

class NetworkException implements Exception {
  const NetworkException();
}

class NotFoundException implements Exception {
  const NotFoundException();
}