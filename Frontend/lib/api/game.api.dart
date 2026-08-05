// pubspec.yaml: dio (already required by auth.api.dart)
import 'package:dio/dio.dart';

import 'auth.api.dart'; // ApiClient, AuthException, authedApiCall

/// ---------------------------------------------------------------------
/// MODELS
/// ---------------------------------------------------------------------
/// Lightweight response models mirroring the backend entities.
/// Extend these with any additional fields your UI needs.

class Mode {
  final int id;
  final String name;
  final String description;
  final int maxPlayers;
  final bool isActive;
  final String thumbnailUrl;
  final String geoJsonUrl;
  final bool infiniteDrag;
  final double minZoom;
  final double maxZoom;
  final double cameraBoundXMin;
  final double cameraBoundXMax;
  final double cameraBoundYMin;
  final double cameraBoundYMax;

  Mode({
    required this.id,
    required this.name,
    required this.description,
    required this.maxPlayers,
    required this.isActive,
    required this.thumbnailUrl,
    required this.geoJsonUrl,
    required this.infiniteDrag,
    required this.minZoom,
    required this.maxZoom,
    required this.cameraBoundXMin,
    required this.cameraBoundXMax,
    required this.cameraBoundYMin,
    required this.cameraBoundYMax,
  });

  factory Mode.fromJson(Map<String, dynamic> json) => Mode(
    id: json['id'] as int,
    name: json['name'] as String,
    description: json['description'] as String,
    maxPlayers: json['maxPlayers'] as int,
    isActive: json['isActive'] as bool,
    thumbnailUrl: json['thumbnailUrl'] as String,
    geoJsonUrl: json['geoJsonUrl'] as String,
    infiniteDrag: json['infiniteDrag'] as bool,
    minZoom: json['minZoom'] as double,
    maxZoom: json['maxZoom'] as double,
    cameraBoundXMin: json['cameraBoundXMin'] as double,
    cameraBoundXMax: json['cameraBoundXMax'] as double,
    cameraBoundYMin: json['cameraBoundYMin'] as double,
    cameraBoundYMax: json['cameraBoundYMax'] as double,
  );
}

class Game {
  final int id;
  final int modeId;
  final Mode? mode;
  final int playerCount;

  Game({
    required this.id,
    required this.modeId,
    this.mode,
    this.playerCount = 0,
  });

  factory Game.fromJson(Map<String, dynamic> json) => Game(
    id: json['id'] as int,
    modeId: json['modeId'] as int,
    mode: json['mode'] != null
        ? Mode.fromJson(json['mode'] as Map<String, dynamic>)
        : null,
    playerCount: json['players'] is List ? (json['players'] as List).length : 0,
  );
}

class Player {
  final int id;
  final int userId;
  final int gameId;
  final String country;

  Player({
    required this.id,
    required this.userId,
    required this.gameId,
    required this.country,
  });

  factory Player.fromJson(Map<String, dynamic> json) => Player(
    id: json['id'] as int,
    userId: json['userId'] as int,
    gameId: json['gameId'] as int,
    country: json['country'] as String,
  );
}

class Territory {
  final int id;
  final int gameId;
  final String jsonPoligonId;
  final int? ownerId;
  final Player? owner;

  Territory({
    required this.id,
    required this.gameId,
    required this.ownerId,
    required this.jsonPoligonId,
    this.owner,
  });

  factory Territory.fromJson(Map<String, dynamic> json) => Territory(
    id: json['id'] as int,
    gameId: json['gameId'] as int,
    ownerId: json['ownerId'] as int?,
    jsonPoligonId: json['jsonPoligonId'].toString(),
    owner: json['owner'] != null
        ? Player.fromJson(json['owner'] as Map<String, dynamic>)
        : null,
  );
}

class Country {
  final String name;
  final String color;

  Country({required this.name, required this.color});

  factory Country.fromJson(Map<String, dynamic> json) =>
      Country(name: json['name'] as String, color: json['hexColor'] as String);
}

/// Thrown when a game-related request fails for a reason other than
/// an auth problem (already-full game, already-joined, not found, etc.).
class GameApiException implements Exception {
  final String message;
  GameApiException([this.message = 'Request failed']);
  @override
  String toString() => message;
}

/// ---------------------------------------------------------------------
/// GAME API
/// ---------------------------------------------------------------------
/// Mirrors GameController's routes. Every call goes through
/// [authedApiCall] so the bearer token is attached and a single silent
/// refresh-retry happens automatically on a 401.

class GameApi {
  String _extractMessage(DioException e, String fallback) {
    final data = e.response?.data;
    if (data is Map && data['message'] is String) {
      return data['message'] as String;
    }
    if (data is Map && data['message'] is List && data['message'].isNotEmpty) {
      return data['message'].first.toString();
    }
    return e.response?.statusMessage ?? fallback;
  }

  /// GET /game/modes/active
  Future<List<Mode>> getActiveModes() async {
    try {
      return await authedApiCall(
        (dio) => dio.get('/game/modes/active'),
        (response) => (response.data as List)
            .map((e) => Mode.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
    } on DioException catch (e) {
      throw GameApiException(_extractMessage(e, 'Failed to load modes'));
    }
  }

  /// GET /game/me
  /// Returns all games the current user is participating in.
  Future<List<Game>> getUserGames() async {
    try {
      return await authedApiCall(
        (dio) => dio.get('/game/me'),
        (response) => (response.data as List)
            .map((e) => Game.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
    } on DioException catch (e) {
      throw GameApiException(_extractMessage(e, 'Failed to load your games'));
    }
  }

  /// GET /game/joinable
  /// Returns all games that still have available space.
  Future<List<Game>> getJoinableGames() async {
    try {
      return await authedApiCall(
        (dio) => dio.get('/game/joinable'),
        (response) => (response.data as List)
            .map((e) => Game.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
    } on DioException catch (e) {
      throw GameApiException(
        _extractMessage(e, 'Failed to load joinable games'),
      );
    }
  }

  /// GET /game/:id/territories
  Future<List<Territory>> getGameTerritories(int gameId) async {
    try {
      return await authedApiCall(
        (dio) => dio.get('/game/$gameId/territories'),
        (response) => (response.data as List)
            .map((e) => Territory.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        throw GameApiException(_extractMessage(e, 'Game not found'));
      }
      throw GameApiException(_extractMessage(e, 'Failed to load territories'));
    }
  }

  Future<List<String>> getGameAvalableCountries(int gameId) async {
    try {
      return await authedApiCall(
        (dio) => dio.get('/game/$gameId/available-countries'),
        (response) => (response.data as List).map((e) => e.toString()).toList(),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        throw GameApiException(_extractMessage(e, 'Game not found'));
      }
      throw GameApiException(
        _extractMessage(e, 'Failed to load available countries'),
      );
    }
  }

  Future<List<Country>> getAllCountries() async {
    try {
      return await authedApiCall(
        (dio) => dio.get('/game/countries'),
        (response) => (response.data as List)
            .map((e) => Country.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
    } on DioException catch (e) {
      throw GameApiException(_extractMessage(e, 'Failed to load countries'));
    }
  }

  /// POST /game/:id/join
  /// Joins the current user to the given game, if it still has space.
  Future<Player> joinGame(int gameId, String country) async {
    try {
      return await authedApiCall(
        (dio) => dio.post('/game/$gameId/join/$country'),
        (response) => Player.fromJson(response.data as Map<String, dynamic>),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 400) {
        throw GameApiException(_extractMessage(e, 'Unable to join game'));
      }
      if (e.response?.statusCode == 404) {
        throw GameApiException(_extractMessage(e, 'Game not found'));
      }
      rethrow;
    }
  }
}
