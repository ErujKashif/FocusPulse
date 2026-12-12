import 'package:flutter_test/flutter_test.dart';
import 'package:fproject/utils/haversine.dart';

void main() {
  test('Haversine computes zero distance for identical coordinates', () {
    final distance = Haversine.distanceMeters(33.6844, 73.0479, 33.6844, 73.0479);
    expect(distance, closeTo(0.0, 0.001));
  });

  test('Haversine formats meters and kilometers cleanly', () {
    expect(Haversine.formatDistance(450), '450 m');
    expect(Haversine.formatDistance(1550), '1.55 km');
  });
}
