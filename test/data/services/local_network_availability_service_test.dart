import 'package:eidolux/data/services/local_network_availability_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LocalNetworkAvailabilityService', () {
    test('当前任一接口与设备同属 /24 时允许自动连接', () async {
      final service = LocalNetworkAvailabilityService(
        addressLoader: () async => ['10.0.2.15', '192.168.1.88'],
      );

      expect(
        await service.containsEndpointSegment('http://192.168.1.129:8000'),
        isTrue,
      );
    });

    test('所有接口均不在设备网段时跳过自动连接', () async {
      final service = LocalNetworkAvailabilityService(
        addressLoader: () async => ['10.0.2.15', '192.168.2.88'],
      );

      expect(
        await service.containsEndpointSegment('192.168.1.129:8000'),
        isFalse,
      );
    });

    test('IPv4 link-local 地址按 /16 网段匹配', () {
      expect(isSameLanSegment('169.254.7.20', '169.254.99.3'), isTrue);
    });

    test('主机名端点保留原自动连接行为', () async {
      var addressLookupCalled = false;
      final service = LocalNetworkAvailabilityService(
        addressLoader: () async {
          addressLookupCalled = true;
          return [];
        },
      );

      expect(
        await service.containsEndpointSegment('drumnext.local:8000'),
        isTrue,
      );
      expect(addressLookupCalled, isFalse);
    });

    test('平台不支持读取接口地址时保留原自动连接行为', () async {
      final service = LocalNetworkAvailabilityService(
        addressLoader: () async => null,
      );

      expect(await service.containsEndpointSegment('192.168.1.129'), isTrue);
    });
  });
}
