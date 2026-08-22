import '../../domain/services/local_network_availability.dart';
import 'local_network_addresses.dart';

class LocalNetworkAvailabilityService implements LocalNetworkAvailability {
  LocalNetworkAvailabilityService({
    Future<List<String>?> Function()? addressLoader,
    this.lookupTimeout = const Duration(seconds: 1),
  }) : _addressLoader = addressLoader ?? listLocalIpv4Addresses;

  final Future<List<String>?> Function() _addressLoader;
  final Duration lookupTimeout;

  @override
  Future<bool> containsEndpointSegment(String endpoint) async {
    final target = endpointIpv4Address(endpoint);

    // Hostnames and IPv6 endpoints cannot be mapped reliably to a local IPv4
    // segment without doing network I/O, so preserve the existing behavior.
    if (target == null) return true;

    try {
      final addresses = await _addressLoader().timeout(lookupTimeout);
      // Web does not expose network interface addresses. `null` distinguishes
      // an unsupported platform from a supported platform with no network.
      if (addresses == null) return true;
      return addresses.any((address) => isSameLanSegment(address, target));
    } catch (_) {
      // A failed native interface lookup gives no evidence that the saved LAN
      // is present, so avoid starting the potentially slow device request.
      return false;
    }
  }
}

String? endpointIpv4Address(String endpoint) {
  final value = endpoint.trim();
  if (value.isEmpty) return null;
  try {
    final candidate = value.contains('://') ? value : 'http://$value';
    final host = Uri.parse(candidate).host;
    return _parseIpv4(host) == null ? null : host;
  } on FormatException {
    return null;
  }
}

bool isSameLanSegment(String first, String second) {
  final firstOctets = _parseIpv4(first);
  final secondOctets = _parseIpv4(second);
  if (firstOctets == null || secondOctets == null) return false;

  // Most home and device LANs use /24. IPv4 link-local addresses use /16.
  final prefixOctets =
      firstOctets[0] == 169 &&
          firstOctets[1] == 254 &&
          secondOctets[0] == 169 &&
          secondOctets[1] == 254
      ? 2
      : 3;
  for (var index = 0; index < prefixOctets; index++) {
    if (firstOctets[index] != secondOctets[index]) return false;
  }
  return true;
}

List<int>? _parseIpv4(String input) {
  final parts = input.split('.');
  if (parts.length != 4) return null;
  final octets = <int>[];
  for (final part in parts) {
    if (part.isEmpty || (part.length > 1 && part.startsWith('0'))) return null;
    final octet = int.tryParse(part);
    if (octet == null || octet < 0 || octet > 255) return null;
    octets.add(octet);
  }
  return octets;
}
