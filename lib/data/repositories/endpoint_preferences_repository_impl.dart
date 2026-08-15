import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/repositories/endpoint_preferences_repository.dart';

class EndpointPreferencesRepositoryImpl
    implements EndpointPreferencesRepository {
  EndpointPreferencesRepositoryImpl({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const endpointKey = 'drumnext.endpoint';

  final SharedPreferencesAsync _preferences;

  @override
  Future<String?> readEndpoint() => _preferences.getString(endpointKey);

  @override
  Future<void> saveEndpoint(String endpoint) =>
      _preferences.setString(endpointKey, endpoint);

  @override
  Future<void> clearEndpoint() => _preferences.remove(endpointKey);
}
