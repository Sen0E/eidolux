import 'dart:math' as math;

import 'package:eidolux/ui/core/widgets/drum_coordinate_mapper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DrumCoordinateMapper', () {
    test('16:9 投影坐标映射到方形画布后保持圆形外环', () {
      const projectionPoints = <Offset>[
        Offset(.5000, .1481),
        Offset(.6547, .2806),
        Offset(.6927, .5778),
        Offset(.5854, .8167),
        Offset(.4141, .8167),
        Offset(.3068, .5778),
        Offset(.3448, .2806),
      ];

      final radii = projectionPoints.map((point) {
        final mapped = DrumCoordinateMapper.projectionToCanvas(point);
        final delta = mapped - const Offset(.5, .5);
        return math.sqrt(delta.dx * delta.dx + delta.dy * delta.dy);
      }).toList();

      expect(radii.reduce(math.max) - radii.reduce(math.min), lessThan(.003));
      expect(radii.first, closeTo(.352, .003));
    });

    test('显示坐标反向转换后恢复原 API 坐标', () {
      const projectionPoint = Offset(.6547, .2806);

      final canvasPoint = DrumCoordinateMapper.projectionToCanvas(
        projectionPoint,
      );
      final restored = DrumCoordinateMapper.canvasToProjection(canvasPoint);

      expect(restored.dx, closeTo(projectionPoint.dx, 1e-9));
      expect(restored.dy, closeTo(projectionPoint.dy, 1e-9));
    });

    test('非方形预览也按照目标画布宽高比换算', () {
      const point = Offset(.65, .5);
      final mapped = DrumCoordinateMapper.projectionToCanvas(
        point,
        canvasAspectRatio: 2,
      );

      expect(mapped.dx, closeTo(.633333, 1e-6));
      expect(mapped.dy, .5);
    });
  });
}
