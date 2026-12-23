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

  test('matches a bright red sample to the red reference', () {
    final black = color(1, 'Siyah', 0, 0, 0);
    final red = color(2, 'Kırmızı', 200, 0, 0);

    final match = analysis.nearestColor(
      const RgbColor(red: 190, green: 5, blue: 0),
      [black, red],
    );

    expect(match?.color.name, 'Kırmızı');
    expect(match!.distance, inInclusiveRange(0, 1));
    expect(
      analysis.nearestColor(const RgbColor(red: 0, green: 0, blue: 0), []),
      isNull,
    );
  });

  test('matches all 30 reference colors to themselves', () {
    final references = [
      color(1, 'Siyah', 0, 0, 0),
      color(2, 'Beyaz', 255, 255, 255),
      color(3, 'Gri', 128, 128, 128),
      color(4, 'Antrasit', 69, 69, 69),
      color(5, 'Krem', 244, 239, 223),
      color(6, 'Bej', 216, 195, 165),
      color(7, 'Kahverengi', 121, 85, 72),
      color(8, 'Camel', 193, 154, 107),
      color(9, 'Bordo', 128, 0, 32),
      color(10, 'Kırmızı', 220, 38, 38),
      color(11, 'Pembe', 234, 163, 189),
      color(12, 'Pudra', 216, 167, 167),
      color(13, 'Lacivert', 0, 0, 128),
      color(14, 'Mavi', 37, 99, 235),
      color(15, 'Açık Mavi', 165, 201, 229),
      color(16, 'Turkuaz', 64, 184, 175),
      color(17, 'Mor', 128, 77, 155),
      color(18, 'Lila', 199, 181, 229),
      color(19, 'Yeşil', 56, 131, 74),
      color(20, 'Haki', 114, 118, 76),
      color(21, 'Zeytin Yeşili', 128, 128, 0),
      color(22, 'Mint', 168, 217, 187),
      color(23, 'Sarı', 245, 213, 71),
      color(24, 'Hardal', 213, 160, 33),
      color(25, 'Turuncu', 232, 132, 50),
      color(26, 'Kiremit', 182, 92, 67),
      color(27, 'Mercan', 232, 131, 123),
      color(28, 'Vizon', 165, 151, 137),
      color(29, 'Füme', 104, 104, 104),
      color(30, 'Ekru', 237, 229, 212),
    ];

    // Palet değişirse her referans rengin hâlâ kendisiyle eşleştiğini kontrol ederim.
    for (final reference in references) {
      final match = analysis.nearestColor(
        RgbColor(
          red: reference.red,
          green: reference.green,
          blue: reference.blue,
        ),
        references,
      );

      expect(match?.color.name, reference.name, reason: reference.name);
    }
  });

  // Bu örnekler, koyu/mat renklerin griye kaymasını önleyen düzeltmeyi korur.
  test('does not classify a muted purple sample as gray', () {
    final anthracite = color(1, 'Antrasit', 69, 69, 69);
    final purple = color(2, 'Mor', 128, 77, 155);
    final lilac = color(3, 'Lila', 199, 181, 229);

    final match = analysis.nearestColor(
      const RgbColor(red: 80, green: 70, blue: 94),
      [anthracite, purple, lilac],
    );

    expect(match?.color.name, 'Lila');
  });

  test('keeps a dark blue sample in the blue color family', () {
    final anthracite = color(1, 'Antrasit', 69, 69, 69);
    final navy = color(2, 'Lacivert', 0, 0, 128);

    final match = analysis.nearestColor(
      const RgbColor(red: 30, green: 35, blue: 51),
      [anthracite, navy],
    );

    expect(match?.color.name, 'Lacivert');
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
