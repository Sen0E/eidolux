abstract interface class EndpointPreferencesRepository {
  Future<String?> readEndpoint();

  Future<void> saveEndpoint(String endpoint);

  Future<void> clearEndpoint();
}
