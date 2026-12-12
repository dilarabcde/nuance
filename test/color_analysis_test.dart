import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:nuance/core/models/color_compatibility.dart';
import 'package:nuance/core/models/color_model.dart';
import 'package:nuance/features/assistant/color_analysis.dart';

void main() {
  const analysis = ColorAnalysis();

  ColorModel color(int id, String name, int red, int green, int blue) =>
      ColorModel(
        id: id,
        name: name,
        hex: '#000000',
        red: red,
        green: green,
        blue: blue,
      );

  test('averages RGB pixels only inside the requested region', () {
    final image = img.Image(width: 2, height: 2);
    image.setPixelRgb(0, 0, 255, 0, 0);
    image.setPixelRgb(1, 0, 0, 255, 0);
    image.setPixelRgb(0, 1, 0, 0, 255);
    image.setPixelRgb(1, 1, 255, 255, 255);

    final result = analysis.averageRegion(
      image,
      left: 0,
      top: 0,
      width: 2,
      height: 1,
    );

    expect(result.red, 128);
    expect(result.green, 128);
    expect(result.blue, 0);
    expect(result.hex, '#808000');
  });

  test('finds the nearest reference color by Euclidean RGB distance', () {
    final black = color(1, 'Siyah', 0, 0, 0);
    final red = color(2, 'Kırmızı', 200, 0, 0);

    final match = analysis.nearestColor(
      const RgbColor(red: 190, green: 5, blue: 0),
      [black, red],
    );

    expect(match?.color.name, 'Kırmızı');
    expect(match?.distance, closeTo(math.sqrt(125), 0.0001));
    expect(
      analysis.nearestColor(const RgbColor(red: 0, green: 0, blue: 0), []),
      isNull,
    );
  });

  test('intersects compatibility rules for all scanned colors', () {
    final first = color(1, 'Birinci', 10, 10, 10);
    final second = color(2, 'İkinci', 20, 20, 20);
    final common = color(3, 'Ortak', 30, 30, 30);
    final firstOnly = color(4, 'İlk renge özel', 40, 40, 40);
    final rules = [
      ColorCompatibility(colorId: 1, compatibleColorId: 3),
      ColorCompatibility(colorId: 1, compatibleColorId: 4),
      ColorCompatibility(colorId: 2, compatibleColorId: 3),
    ];

    final result = analysis.commonCompatibleColors(
      scannedColors: [first, second],
      allColors: [first, second, common, firstOnly],
      rules: rules,
    );

    expect(result.map((item) => item.name), ['Ortak']);
  });
}
