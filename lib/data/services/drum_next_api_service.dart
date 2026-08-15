import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/api_dtos.dart';

class ApiException implements Exception {
  const ApiException({required this.statusCode, required this.body});

  final int statusCode;
  final String body;

  @override
  String toString() => 'ApiException($statusCode)';
}

Uri normalizeEndpoint(String input) {
  final trimmed = input.trim().replaceFirst(RegExp(r'/+$'), '');
  if (trimmed.isEmpty) throw const FormatException('设备地址不能为空');
  final candidate = trimmed.contains('://') ? trimmed : 'http://$trimmed';
  final parsed = Uri.parse(candidate);
  if (!const {'http', 'https'}.contains(parsed.scheme) || parsed.host.isEmpty) {
    throw const FormatException('请输入有效的 HTTP 或 HTTPS 设备地址');
  }
  return Uri(
    scheme: parsed.scheme,
    host: parsed.host,
    port: parsed.hasPort ? parsed.port : 8000,
  );
}

class DrumNextApiService {
  DrumNextApiService({
    required this.client,
    this.timeout = const Duration(seconds: 8),
  });

  final http.Client client;
  final Duration timeout;
  Uri? _origin;

  Uri get origin {
    final value = _origin;
    if (value == null) throw StateError('尚未配置设备地址');
    return value;
  }

  void setEndpoint(String endpoint) {
    _origin = normalizeEndpoint(endpoint);
  }

  Uri _uri(String path) => origin.replace(path: '/api/v1$path');

  Uri _scoreUri(String scoreId) =>
      origin.replace(pathSegments: ['api', 'v1', 'scores', scoreId]);

  Future<HealthDto> getHealth() async {
    return HealthDto.fromJson(await _getObject('/health'));
  }

  Future<PlaybackSnapshotDto> getPlayback() async {
    return PlaybackSnapshotDto.fromJson(await _getObject('/playback'));
  }

  Future<List<ScoreSummaryDto>> getScores() async {
    final response = await _request('GET', _uri('/scores'));
    final decoded = jsonDecode(response.body);
    if (decoded is! List) throw const FormatException('曲库响应必须为数组');
    return decoded
        .map(
          (item) =>
              ScoreSummaryDto.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(growable: false);
  }

  Future<Map<String, dynamic>> getScore(String scoreId) async {
    final response = await _request('GET', _scoreUri(scoreId));
    return _decodeObject(response.body);
  }

  Future<LayoutDto> getLayout() async {
    return LayoutDto.fromJson(await _getObject('/layout'));
  }

  Future<EndingAnimationDto> getEndingAnimation() async {
    return EndingAnimationDto.fromJson(
      await _getObject('/settings/ending-animation'),
    );
  }

  Future<ProjectionVisualSettingsDto> getProjectionVisuals() async {
    return ProjectionVisualSettingsDto.fromJson(
      await _getObject('/settings/projection-visuals'),
    );
  }

  Future<PlaybackSnapshotDto> play() => _playbackCommand('/play');

  Future<PlaybackSnapshotDto> pause() => _playbackCommand('/pause');

  Future<PlaybackSnapshotDto> resume() => _playbackCommand('/resume');

  Future<PlaybackSnapshotDto> stop() => _playbackCommand('/stop');

  Future<PlaybackSnapshotDto> seek(double positionMs) {
    return _playbackCommand('/seek', body: {'positionMs': positionMs});
  }

  Future<PlaybackSnapshotDto> setSpeed(double speed) {
    return _playbackCommand('/speed', body: {'speed': speed});
  }

  Future<PlaybackSnapshotDto> selectScore(String scoreId) {
    return _playbackCommand('/score', body: {'scoreId': scoreId});
  }

  Future<LayoutDto> saveLayout(LayoutDto layout) async {
    return LayoutDto.fromJson(
      await _putObject('/layout', body: layout.toJson()),
    );
  }

  Future<LayoutDto> resetLayout() async {
    final response = await _request('POST', _uri('/layout/reset'));
    return LayoutDto.fromJson(_decodeObject(response.body));
  }

  Future<EndingAnimationDto> saveEndingAnimation(String style) async {
    return EndingAnimationDto.fromJson(
      await _putObject('/settings/ending-animation', body: {'style': style}),
    );
  }

  Future<ProjectionVisualSettingsDto> saveProjectionVisuals(
    ProjectionVisualSettingsDto settings,
  ) async {
    return ProjectionVisualSettingsDto.fromJson(
      await _putObject('/settings/projection-visuals', body: settings.toJson()),
    );
  }

  Future<PlaybackSnapshotDto> _playbackCommand(
    String action, {
    Map<String, dynamic>? body,
  }) async {
    final response = await _request(
      'POST',
      _uri('/playback$action'),
      body: body,
    );
    return PlaybackSnapshotDto.fromJson(_decodeObject(response.body));
  }

  Future<Map<String, dynamic>> _getObject(String path) async {
    final response = await _request('GET', _uri(path));
    return _decodeObject(response.body);
  }

  Future<Map<String, dynamic>> _putObject(
    String path, {
    required Map<String, dynamic> body,
  }) async {
    final response = await _request('PUT', _uri(path), body: body);
    return _decodeObject(response.body);
  }

  Future<http.Response> _request(
    String method,
    Uri uri, {
    Map<String, dynamic>? body,
  }) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (body != null) {
      headers['Content-Type'] = 'application/json; charset=UTF-8';
    }
    final future = switch (method) {
      'GET' => client.get(uri, headers: headers),
      'POST' => client.post(
        uri,
        headers: headers,
        body: body == null ? null : jsonEncode(body),
      ),
      'PUT' => client.put(uri, headers: headers, body: jsonEncode(body)),
      _ => throw UnsupportedError('不支持的 HTTP 方法: $method'),
    };
    final response = await future.timeout(timeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(statusCode: response.statusCode, body: response.body);
    }
    return response;
  }

  Map<String, dynamic> _decodeObject(String body) {
    final decoded = jsonDecode(body);
    if (decoded is! Map) throw const FormatException('接口响应必须为对象');
    return Map<String, dynamic>.from(decoded);
  }
}
