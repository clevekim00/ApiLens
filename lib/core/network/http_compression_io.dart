import 'dart:io';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';

/// ApiService owns content decoding, including limits on decompressed payloads.
void configureHttpCompression(Dio dio) {
  dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () => HttpClient()..autoUncompress = false);
}
