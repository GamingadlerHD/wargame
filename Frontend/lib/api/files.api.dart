import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'auth.api.dart'; // authedApiCall

/// ---------------------------------------------------------------------
/// FILES API
/// ---------------------------------------------------------------------

class FilesApi {
  /// GET /files/:name
  /// Fetches a raw file (image, JSON, etc.) as bytes. Works for any
  /// content type since we request `responseType: bytes`.
  Future<Uint8List> getFile(String name) async {
    return authedApiCall(
      (dio) => dio.get<List<int>>(
        '/files/$name',
        options: Options(responseType: ResponseType.bytes),
      ),
      (response) => Uint8List.fromList(response.data!),
    );
  }
}

/// ---------------------------------------------------------------------
/// EXAMPLE USAGE
/// ---------------------------------------------------------------------
///
/// // Displaying an image fetched from the API:
/// final bytes = await FilesApi().getFile('myimage123');
/// Image.memory(bytes);
///
/// // Fetching a JSON asset (e.g. a geoJson map file):
/// import 'dart:convert';
/// final bytes = await FilesApi().getFile('mode-1-map');
/// final Map<String, dynamic> json = jsonDecode(utf8.decode(bytes));
