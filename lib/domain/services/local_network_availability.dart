abstract interface class LocalNetworkAvailability {
  /// Returns whether the current device has an address in the saved
  /// endpoint's LAN segment.
  ///
  /// Implementations should return `true` when the platform cannot inspect
  /// local interfaces, so unsupported platforms retain the normal connection
  /// behavior.
  Future<bool> containsEndpointSegment(String endpoint);
}
