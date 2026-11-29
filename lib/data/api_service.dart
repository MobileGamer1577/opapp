// ═══════════════════════════════════════════════════════════════
//  api_service.dart – zentrale HTTP-Kommunikation
//
//  ✅ HIER ÄNDERN: Timeouts, Header
//  ❌ NICHT ÄNDERN: ApiException-Hierarchie / toString()-Override
//
//  ÄNDERUNGEN (Web-Kompatibilität):
//    - dart:io entfernt (SocketException) – existiert auf Flutter
//      Web nicht. Vorher konnte die Datei für Web gar nicht erst
//      kompiliert werden (Compile-Error, kein Laufzeitfehler!).
//    - SocketException-Catch durch http.ClientException ersetzt.
//      Das deckt auf Mobile weiterhin "kein Internet" ab, UND fängt
//      im Web zusätzlich CORS-Blockaden ab (der Browser verweigert
//      dann den Zugriff auf die Antwort, bevor wir den Statuscode
//      sehen – kommt als ClientException an, nicht als HTTP-Fehler).
//
//  ÄNDERUNGEN (Item-Datenbank-Update):
//    - NEU: get() akzeptiert optional zusätzliche Header
//      (headers: {...}). Wird für Supabase gebraucht (apikey-Header,
//      siehe ApiConstants.supabaseHeaders). Ohne Angabe verhält sich
//      get() exakt wie bisher – alle bestehenden Aufrufer bleiben
//      unverändert.
//
//  ÄNDERUNGEN (Erfolge-Update):
//    - NEU: post() – JSON-POST mit optionalem Body und zusätzlichen
//      Headern. Gleiche Fehlerbehandlung wie get() (HTTP ≠ 200 →
//      ServerException, kein Netz → NetworkException, …). Wird für das
//      Erzeugen des Verknüpfungscodes, das Trennen und das manuelle
//      Abhaken von Erfolgen gebraucht.
// ═══════════════════════════════════════════════════════════════

import 'dart:async' as async;
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/api_constants.dart';

// ─────────────────────────────────────────────────────────────
//  Typisierte API-Fehlerklassen
//  toString() gibt immer die lesbare Meldung zurück (nicht den Klassenname)
// ─────────────────────────────────────────────────────────────
sealed class ApiException implements Exception {
  const ApiException(this.message);
  final String message;

  @override
  String toString() => message; // ← Verhindert "Instance of 'NetworkException'"
}

class NetworkException extends ApiException {
  const NetworkException() : super('Keine Internetverbindung.');
}

class TimeoutException extends ApiException {
  const TimeoutException()
      : super('Server antwortet nicht. Bitte später versuchen.');
}

class ServerException extends ApiException {
  const ServerException(int code) : super('Serverfehler ($code).');
}

class ParseException extends ApiException {
  const ParseException() : super('Antwort konnte nicht verarbeitet werden.');
}

// ─────────────────────────────────────────────────────────────
//  ApiService – zentrale HTTP-Kommunikation
// ─────────────────────────────────────────────────────────────
class ApiService {
  final http.Client _client;

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  /// GET-Request → gibt geparste JSON-Daten zurück.
  /// [headers] werden zu den Standard-Headern hinzugefügt (und
  /// überschreiben diese bei gleichem Namen).
  /// Wirft [ApiException]-Unterklassen bei Fehlern.
  Future<dynamic> get(String url, {Map<String, String>? headers}) async {
    try {
      final uri = Uri.parse(url);
      final response = await _client.get(uri, headers: {
        'Accept': 'application/json',
        'User-Agent': 'OPAPP/1.0',
        ...?headers,
      }).timeout(ApiConstants.receiveTimeout);

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      } else {
        throw ServerException(response.statusCode);
      }
    } on http.ClientException {
      // Mobile: kein Internet / DNS-Fehler.
      // Web:    deckt zusätzlich CORS-Blockaden ab.
      throw const NetworkException();
    } on async.TimeoutException {
      throw const TimeoutException();
    } on FormatException {
      throw const ParseException();
    }
  }

  /// POST-Request mit JSON-Body (optional) → gibt geparste JSON-Daten
  /// zurück. [headers] werden zu den Standard-Headern hinzugefügt.
  /// Wirft [ApiException]-Unterklassen bei Fehlern (wie [get]).
  Future<dynamic> post(
    String url, {
    Map<String, String>? headers,
    Object? body,
  }) async {
    try {
      final uri = Uri.parse(url);
      final response = await _client
          .post(
            uri,
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'User-Agent': 'OPAPP/1.0',
              ...?headers,
            },
            body: body == null ? null : jsonEncode(body),
          )
          .timeout(ApiConstants.receiveTimeout);

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      } else {
        throw ServerException(response.statusCode);
      }
    } on http.ClientException {
      throw const NetworkException();
    } on async.TimeoutException {
      throw const TimeoutException();
    } on FormatException {
      throw const ParseException();
    }
  }

  void dispose() => _client.close();
}
