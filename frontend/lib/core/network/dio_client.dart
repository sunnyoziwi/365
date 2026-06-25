import 'dart:convert';
import 'package:frontend/core/contants/api_urls.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/core/error/exceptions.dart';

/// Đổi tên thành ApiClient để tránh conflict với dart:io.HttpClient
class ApiClient {
  final String _base;
  ApiClient({String? baseUrl}) : _base = baseUrl ?? kBaseUrl;

  Future<dynamic> get(String path) async {
    try {
      final r = await http.get(Uri.parse('$_base$path'));
      return _handle(r);
    } on http.ClientException {
      throw const NetworkException();
    }
  }

  Future<dynamic> post(String path, {Map<String, dynamic>? body}) async {
    try {
      final r = await http.post(
        Uri.parse('$_base$path'),
        headers: {'Content-Type': 'application/json'},
        body: body != null ? jsonEncode(body) : null,
      );
      return _handle(r);
    } on http.ClientException {
      throw const NetworkException();
    }
  }

  Future<dynamic> patch(String path, {Map<String, dynamic>? body}) async {
    try {
      final r = await http.patch(
        Uri.parse('$_base$path'),
        headers: {'Content-Type': 'application/json'},
        body: body != null ? jsonEncode(body) : null,
      );
      return _handle(r);
    } on http.ClientException {
      throw const NetworkException();
    }
  }

  Future<dynamic> delete(String path) async {
    try {
      final r = await http.delete(Uri.parse('$_base$path'));
      return _handle(r);
    } on http.ClientException {
      throw const NetworkException();
    }
  }

  dynamic _handle(http.Response r) {
    if (r.statusCode == 200 || r.statusCode == 201) return jsonDecode(r.body);
    if (r.statusCode == 404) throw const NotFoundException();
    throw ServerException(statusCode: r.statusCode);
  }
}