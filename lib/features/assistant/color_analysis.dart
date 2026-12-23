import 'dart:math' as math;

import 'package:image/image.dart' as img;

import '../../core/models/color_compatibility.dart';
import '../../core/models/color_model.dart';

/// Fotoğraftaki seçili alandan ölçülen RGB değerleri.
class RgbColor {
  const RgbColor({required this.red, required this.green, required this.blue});

  final int red;
  final int green;
  final int blue;

  String get hex =>
      '#${red.toRadixString(16).padLeft(2, '0')}'
              '${green.toRadixString(16).padLeft(2, '0')}'
              '${blue.toRadixString(16).padLeft(2, '0')}'
          .toUpperCase();
}

class ColorMatch {
  const ColorMatch({required this.color, required this.distance});

  final ColorModel color;

  /// Değer küçüldükçe referans renkle eşleşme daha yakındır.
  final double distance;
}

/// Renk Laboratuvarı ekranında kullanılan renk hesapları.
class ColorAnalysis {
  const ColorAnalysis();

  /// Verilen bölgedeki piksellerin RGB ortalamasını alır.
  /// Bölge fotoğrafın dışına taşarsa sınırları fotoğraf içinde tutar.
  RgbColor averageRegion(
    img.Image image, {
    required int left,
    required int top,
    required int width,
    required int height,
  }) {
    if (width <= 0 || height <= 0) {
      throw ArgumentError('Bölge genişliği ve yüksekliği pozitif olmalı.');
    }

    final startX = left.clamp(0, image.width).toInt();
    final startY = top.clamp(0, image.height).toInt();
    final endX = (left + width).clamp(0, image.width).toInt();
    final endY = (top + height).clamp(0, image.height).toInt();
    if (startX >= endX || startY >= endY) {
      throw ArgumentError('Seçilen bölge fotoğrafın dışında.');
    }

    var redTotal = 0;
    var greenTotal = 0;
    var blueTotal = 0;
    var pixelCount = 0;

    for (var y = startY; y < endY; y++) {
      for (var x = startX; x < endX; x++) {
        final pixel = image.getPixel(x, y);
        redTotal += pixel.r.toInt();
        greenTotal += pixel.g.toInt();
        blueTotal += pixel.b.toInt();
        pixelCount++;
      }
    }

    return RgbColor(
      red: (redTotal / pixelCount).round(),
      green: (greenTotal / pixelCount).round(),
      blue: (blueTotal / pixelCount).round(),
    );
  }

  /// Ton, doygunluk ve parlaklığa göre en yakın referans rengi bulur.
  ///
  /// Renkli örneklerde ton farkını da hesaba katıyorum. Griye yakın örneklerde
  /// ton kararsız olabildiği için doygunluk ve parlaklık daha belirleyici.
  ColorMatch? nearestColor(RgbColor measured, Iterable<ColorModel> colors) {
    ColorMatch? closest;
    final measuredHsv = _toHsv(
      measured.red.toDouble(),
      measured.green.toDouble(),
      measured.blue.toDouble(),
    );

    for (final color in colors) {
      final referenceHsv = _toHsv(
        color.red.toDouble(),
        color.green.toDouble(),
        color.blue.toDouble(),
      );
      final distance = _hsvDistance(measuredHsv, referenceHsv);
      final match = ColorMatch(color: color, distance: distance);
      if (closest == null || distance < closest.distance) {
        closest = match;
      }
    }
    return closest;
  }

  _HsvColor _toHsv(double red, double green, double blue) {
    final r = red / 255;
    final g = green / 255;
    final b = blue / 255;
    final maximum = math.max(r, math.max(g, b));
    final minimum = math.min(r, math.min(g, b));
    final delta = maximum - minimum;

    var hue = 0.0;
    if (delta > 0) {
      if (maximum == r) {
        hue = 60 * ((g - b) / delta % 6);
      } else if (maximum == g) {
        hue = 60 * ((b - r) / delta + 2);
      } else {
        hue = 60 * ((r - g) / delta + 4);
      }
    }

    return _HsvColor(
      hue: hue,
      saturation: maximum == 0 ? 0 : delta / maximum,
      value: maximum,
    );
  }

  double _hsvDistance(_HsvColor first, _HsvColor second) {
    final saturationDifference = (first.saturation - second.saturation).abs();
    final valueDifference = (first.value - second.value).abs();

    // Griye yakın örneklerde ton anlamlı değil. Renkli örneğin griyle
    // yalnızca parlaklığı yakın diye eşleşmesini de bu ceza engelliyor.
    if (first.saturation < 0.12) {
      return 0.30 * saturationDifference + 0.70 * valueDifference;
    }

    final rawHueDifference = (first.hue - second.hue).abs();
    final hueDifference = math.min(rawHueDifference, 360 - rawHueDifference);
    final hueComponent = second.saturation < 0.12 ? 0.5 : hueDifference / 180;

    return 0.55 * hueComponent +
        0.25 * saturationDifference +
        0.20 * valueDifference;
  }

  /// Taranan tüm referans renkleriyle uyumlu ortak renkleri döndürür.
  ///
  /// Kayıtlar yönlü tutulduğu için veritabanında iki yön de ekleniyor.
  List<ColorModel> commonCompatibleColors({
    required Iterable<ColorModel> scannedColors,
    required Iterable<ColorModel> allColors,
    required Iterable<ColorCompatibility> rules,
  }) {
    final scannedIds = scannedColors
        .map((color) => color.id)
        .whereType<int>()
        .toSet();
    if (scannedIds.isEmpty) return const [];

    Set<int>? commonIds;
    for (final scannedId in scannedIds) {
      final compatibleIds = rules
          .where((rule) => rule.colorId == scannedId)
          .map((rule) => rule.compatibleColorId)
          .toSet();
      commonIds = commonIds == null
          ? compatibleIds
          : commonIds.intersection(compatibleIds);
      if (commonIds.isEmpty) return const [];
    }

    return allColors
        .where(
          (color) =>
              color.id != null &&
              commonIds!.contains(color.id) &&
              !scannedIds.contains(color.id),
        )
        .toList(growable: false);
  }
}

class _HsvColor {
  const _HsvColor({
    required this.hue,
    required this.saturation,
    required this.value,
  });

  final double hue;
  final double saturation;
  final double value;
}
