import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

class CellInfo {
  final Map<String, int> counts = {
    'veg': 0,
    'soil': 0,
    'hard': 0,
    'sky': 0,
    'white': 0,
    'yellow': 0,
    'win': 0,
  };
  int n = 0;
  double e = 0;
  int ax = 0;
}

class ImageAnalysis {
  final double veg;
  final double soil;
  final double hard;
  final double sky;
  final double white;
  final double yellow;
  final double win;
  final double lum;
  final bool dark;
  final double edge;
  final bool sharp;
  final double contrast;
  final List<String>? cells;
  final List<CellInfo>? info;

  ImageAnalysis({
    required this.veg,
    required this.soil,
    required this.hard,
    required this.sky,
    required this.white,
    required this.yellow,
    required this.win,
    required this.lum,
    required this.dark,
    required this.edge,
    required this.sharp,
    required this.contrast,
    this.cells,
    this.info,
  });

  bool checkTask(String taskKey) {
    switch (taskKey) {
      case 't_plant':
        return veg >= 0.06 && (soil + hard) >= 0.05;
      case 't_clean':
        return !dark && sharp;
      case 't_white':
        return white >= 0.02 && (veg + soil + yellow) >= 0.03;
      case 't_leaf':
        return (veg + yellow) >= 0.25;
      case 't_shade':
        return veg >= 0.10 && contrast > 0.18;
      case 't_water':
        return soil >= 0.04;
      case 't_mulch':
        return soil >= 0.05;
      default:
        return false;
    }
  }
}

class AnalyzedPhotoPayload {
  final ImageAnalysis analysis;
  final String ahash;
  const AnalyzedPhotoPayload(this.analysis, this.ahash);
}

class ImageAnalyzerService {
  static const int maxAnalyzeSize = 512;
  static const _keys = ['veg', 'soil', 'hard', 'sky', 'white', 'yellow', 'win'];

  static String classify(int r, int g, int b, int row, int rows) {
    final mx = math.max(r, math.max(g, b));
    final mn = math.min(r, math.min(g, b));
    final l = (mx + mn) / 510.0;
    final s = mx > 0 ? (mx - mn) / mx : 0.0;
    if (l < 0.15) return 'win';
    if (row < rows * 0.42 && b >= r && b >= g * 0.95 && l > 0.5) return 'sky';
    if (l > 0.8 && s < 0.14) return row < rows * 0.3 ? 'sky' : 'white';
    if (g > r * 1.04 && g >= b * 1.02 && s > 0.1) return 'veg';
    if (r >= g * 0.95 && g > r * 0.62 && g > b * 1.8 && s > 0.45 && l > 0.38) {
      return 'yellow';
    }
    if (r > g * 1.02 && g >= b * 0.95 && s > 0.14 && l < 0.6) return 'soil';
    return 'hard';
  }

  static img.Image? decodeAndResize(Uint8List bytes, int maxW) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return null;
    final cap = math.min(maxW, maxAnalyzeSize);
    if (decoded.width <= cap && decoded.height <= cap) return decoded;
    final scale = cap / math.max(decoded.width, decoded.height);
    final w = math.max(8, (decoded.width * scale).round());
    final h = math.max(8, (decoded.height * scale).round());
    return img.copyResize(decoded, width: w, height: h);
  }

  static AnalyzedPhotoPayload? _analyzeBytesSync(({Uint8List bytes, int maxW, int? gx, int? gy}) args) {
    final resized = decodeAndResize(args.bytes, args.maxW);
    if (resized == null) return null;
    final a = analyzeImage(resized, gx: args.gx, gy: args.gy);
    final h = ahash(resized);
    return AnalyzedPhotoPayload(a, h);
  }

  static Future<AnalyzedPhotoPayload?> analyzeBytesAsync(
    Uint8List bytes, {
    int maxW = maxAnalyzeSize,
    int? gx,
    int? gy,
  }) {
    return compute(_analyzeBytesSync, (bytes: bytes, maxW: maxW, gx: gx, gy: gy));
  }

  static ImageAnalysis analyzeImage(img.Image image, {int? gx, int? gy}) {
    final w = image.width;
    final h = image.height;
    final cnt = {for (final k in _keys) k: 0};
    var lum = 0.0;
    var edge = 0.0;
    final grey = Float64List(w * h);
    final hasGrid = gx != null && gy != null && gx > 0 && gy > 0;
    final cells = hasGrid ? List.generate(gx * gy, (_) => CellInfo()) : null;

    int ci(int x, int y) {
      final col = math.min(gx! - 1, (x / w * gx).floor());
      final row = math.min(gy! - 1, (y / h * gy).floor());
      return row * gx + col;
    }

    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final px = image.getPixel(x, y);
        final r = px.r.toInt();
        final g = px.g.toInt();
        final b = px.b.toInt();
        final c = classify(r, g, b, y, h);
        cnt[c] = (cnt[c] ?? 0) + 1;
        final l = (0.299 * r + 0.587 * g + 0.114 * b) / 255.0;
        grey[y * w + x] = l;
        lum += l;
        if (cells != null) {
          final q = cells[ci(x, y)];
          q.counts[c] = (q.counts[c] ?? 0) + 1;
          q.n++;
        }
      }
    }

    for (var y = 1; y < h; y++) {
      for (var x = 1; x < w; x++) {
        final v = grey[y * w + x];
        final ax = (v - grey[y * w + x - 1]).abs();
        final ay = (v - grey[(y - 1) * w + x]).abs();
        edge += ax + ay;
        if (cells != null) {
          final q = cells[ci(x, y)];
          q.e += ax + ay;
          if ((ax > 0.1 && ay < 0.03) || (ay > 0.1 && ax < 0.03)) {
            q.ax++;
          }
        }
      }
    }

    final total = (w * h).toDouble();
    final avgLum = lum / total;
    final avgEdge = edge / total;
    var sd = 0.0;
    for (var i = 0; i < grey.length; i++) {
      final d = grey[i] - avgLum;
      sd += d * d;
    }
    final contrast = math.sqrt(sd / total);

    List<String>? cellTypes;
    if (cells != null) {
      cellTypes = cells.map((c) {
        var best = 'hard';
        var bv = -1;
        for (final k in _keys) {
          final val = c.counts[k] ?? 0;
          if (val > bv) {
            bv = val;
            best = k;
          }
        }
        return best;
      }).toList();
    }

    return ImageAnalysis(
      veg: (cnt['veg'] ?? 0) / total,
      soil: (cnt['soil'] ?? 0) / total,
      hard: (cnt['hard'] ?? 0) / total,
      sky: (cnt['sky'] ?? 0) / total,
      white: (cnt['white'] ?? 0) / total,
      yellow: (cnt['yellow'] ?? 0) / total,
      win: (cnt['win'] ?? 0) / total,
      lum: avgLum,
      dark: avgLum < 0.2,
      edge: avgEdge,
      sharp: avgEdge > 0.035,
      contrast: contrast,
      cells: cellTypes,
      info: cells,
    );
  }

  static List<bool> plantMask(ImageAnalysis a, int gx, int gy) {
    final info = a.info!;
    final cells = a.cells!;
    final m = List<bool>.generate(info.length, (k) {
      final c = info[k];
      final n = c.n > 0 ? c.n : 1;
      final j = k ~/ gx;
      return (c.counts['soil'] ?? 0) / n >= 0.5 &&
          (c.counts['win'] ?? 0) / n < 0.2 &&
          c.ax / n < 0.1 &&
          j >= gy * 0.25 &&
          cells[k] != 'sky';
    });

    final seen = List<bool>.filled(m.length, false);
    for (var k = 0; k < m.length; k++) {
      if (!m[k] || seen[k]) continue;
      final comp = <int>[k];
      seen[k] = true;
      for (var q = 0; q < comp.length; q++) {
        final c = comp[q];
        final i = c % gx;
        final j = c ~/ gx;
        for (final d in const [
          [-1, 0],
          [1, 0],
          [0, -1],
          [0, 1],
        ]) {
          final na = i + d[0];
          final nb = j + d[1];
          if (na < 0 || nb < 0 || na >= gx || nb >= gy) continue;
          final kk = nb * gx + na;
          if (m[kk] && !seen[kk]) {
            seen[kk] = true;
            comp.add(kk);
          }
        }
      }
      if (comp.length < 3) {
        for (final c in comp) {
          m[c] = false;
        }
      }
    }
    return m;
  }

  static String ahash(img.Image image) {
    final small = img.copyResize(image, width: 8, height: 8);
    final vals = <int>[];
    var sum = 0;
    for (var y = 0; y < 8; y++) {
      for (var x = 0; x < 8; x++) {
        final p = small.getPixel(x, y);
        final v = p.r.toInt() + p.g.toInt() + p.b.toInt();
        vals.add(v);
        sum += v;
      }
    }
    final mean = sum / 64.0;
    return vals.map((v) => v > mean ? '1' : '0').join();
  }

  static img.Image demoYardImage() {
    final im = img.Image(width: 240, height: 180);
    // Sky
    img.fillRect(im, x1: 0, y1: 0, x2: 239, y2: 44, color: img.ColorRgb8(156, 200, 232));
    // Paving
    img.fillRect(im, x1: 0, y1: 45, x2: 239, y2: 179, color: img.ColorRgb8(141, 141, 136));
    // Soil beds
    img.fillRect(im, x1: 15, y1: 68, x2: 96, y2: 112, color: img.ColorRgb8(160, 120, 80));
    img.fillRect(im, x1: 142, y1: 128, x2: 224, y2: 165, color: img.ColorRgb8(160, 120, 80));
    // Veg
    img.fillRect(im, x1: 150, y1: 60, x2: 224, y2: 105, color: img.ColorRgb8(95, 158, 71));
    img.fillCircle(im, x: 52, y: 150, radius: 19, color: img.ColorRgb8(95, 158, 71));
    // Path
    img.fillRect(im, x1: 105, y1: 45, x2: 135, y2: 179, color: img.ColorRgb8(216, 212, 204));
    return im;
  }

  static ({double lat, double lon})? exifGPS(Uint8List bytes) {
    try {
      if (bytes.length < 12) return null;
      final bd = ByteData.sublistView(bytes);
      if (bd.getUint16(0, Endian.big) != 0xFFD8) return null;
      var o = 2;
      while (o < bytes.length - 4) {
        final marker = bd.getUint16(o, Endian.big);
        if (marker == 0xFFE1) {
          final s0 = o + 4;
          if (s0 + 10 > bytes.length) return null;
          if (bd.getUint32(s0, Endian.big) != 0x45786966) return null;
          final tf = s0 + 6;
          final le = bd.getUint16(tf, Endian.big) == 0x4949;
          final end = le ? Endian.little : Endian.big;
          int u16(int q) => bd.getUint16(q, end);
          int u32(int q) => bd.getUint32(q, end);
          final ifd0 = tf + u32(tf + 4);
          var gps = 0;
          final n0 = u16(ifd0);
          for (var i = 0; i < n0; i++) {
            final e = ifd0 + 2 + i * 12;
            if (u16(e) == 0x8825) gps = tf + u32(e + 8);
          }
          if (gps == 0) return null;
          String? latRef;
          String? lonRef;
          double? lat;
          double? lon;
          final ng = u16(gps);
          for (var i = 0; i < ng; i++) {
            final e = gps + 2 + i * 12;
            final tag = u16(e);
            if (tag == 1) latRef = String.fromCharCode(bytes[e + 8]);
            if (tag == 3) lonRef = String.fromCharCode(bytes[e + 8]);
            if (tag == 2 || tag == 4) {
              final q = tf + u32(e + 8);
              double rat(int k) {
                final num = u32(q + k * 8);
                final den = u32(q + k * 8 + 4);
                return den == 0 ? 0.0 : num / den;
              }

              final val = rat(0) + rat(1) / 60.0 + rat(2) / 3600.0;
              if (tag == 2) lat = val;
              if (tag == 4) lon = val;
            }
          }
          if (lat == null || lon == null || (lat == 0 && lon == 0)) return null;
          return (
            lat: lat * (latRef == 'S' ? -1 : 1),
            lon: lon * (lonRef == 'W' ? -1 : 1),
          );
        }
        if ((marker & 0xFF00) != 0xFF00) return null;
        o += 2 + bd.getUint16(o + 2, Endian.big);
      }
    } catch (_) {}
    return null;
  }
}
