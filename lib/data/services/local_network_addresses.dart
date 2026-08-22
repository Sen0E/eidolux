import 'local_network_addresses_stub.dart'
    if (dart.library.io) 'local_network_addresses_io.dart'
    as platform;

Future<List<String>?> listLocalIpv4Addresses() =>
    platform.listLocalIpv4Addresses();
