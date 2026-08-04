import 'dart:html' as html;

class AccessTokenStorage {
  static const _storageKey = 'wargame.accessToken';

  String? readAccessToken() => html.window.localStorage[_storageKey];

  void writeAccessToken(String? token) {
    if (token == null || token.isEmpty) {
      html.window.localStorage.remove(_storageKey);
      return;
    }

    html.window.localStorage[_storageKey] = token;
  }
}
