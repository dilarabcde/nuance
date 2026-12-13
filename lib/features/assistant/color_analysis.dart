import 'dart:math' as math;

import 'package:image/image.dart' as img;

import '../../core/models/color_compatibility.dart';
import '../../core/models/color_model.dart';

/// RGB values measured from the selected area of a photo.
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
  final double distance;
}

/// Small, deterministic color calculations used by the Color Lab screen.
class ColorAnalysis {
  const ColorAnalysis();

  /// Averages pixels in the requested rectangle, clipping its far edges to
  /// the image. Coordinates and sizes are measured in decoded image pixels.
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

  /// Finds the closest seeded color with Euclidean RGB distance.
  ColorMatch? nearestColor(RgbColor measured, Iterable<ColorModel> colors) {
    ColorMatch? closest;
    for (final color in colors) {
      final redDifference = measured.red - color.red;
      final greenDifference = measured.green - color.green;
      final blueDifference = measured.blue - color.blue;
      final distance =
          (redDifference * redDifference +
                  greenDifference * greenDifference +
                  blueDifference * blueDifference)
              .toDouble();
      final match = ColorMatch(color: color, distance: distance);
      if (closest == null || distance < closest.distance) {
        closest = match;
      }
    }
    return closest == null
        ? null
        : ColorMatch(
            color: closest.color,
            distance: math.sqrt(closest.distance),
          );
  }

  /// Returns colors compatible with every scanned reference color.
  ///
  /// Compatibility is read in the direction stored in the table. The seed
  /// data currently inserts both directions for each rule.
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
