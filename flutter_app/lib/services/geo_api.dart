import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:latlong2/latlong.dart';
import '../data/catalog.dart';

class SoilInfo {
  final double clay;
  final double sand;
  final double? ph;
  final bool est;
  final String tex;
  const SoilInfo({required this.clay, required this.sand, this.ph, required this.est, required this.tex});
}

class ClimateInfo {
  final double rainMm;
  final double tmax;
  final int? year;
  final bool est;
  const ClimateInfo({required this.rainMm, required this.tmax, this.year, required this.est});
}

class SiteInfo {
  final double lat;
  final double lon;
  final String src; // gps, exif, def
  final String? defKey;
  final String? place;
  final SoilInfo soil;
  final ClimateInfo clim;

  const SiteInfo({
    required this.lat,
    required this.lon,
    required this.src,
    this.defKey,
    this.place,
    required this.soil,
    required this.clim,
  });
}

class GeoApiService {
  static const double earthRadius = 6378137.0;

  static double polygonAreaMeters(List<LatLng> ring) {
    if (ring.length < 3) return 0;
    var total = 0.0;
    for (var i = 0; i < ring.length; i++) {
      final p1 = ring[i];
      final p2 = ring[(i + 1) % ring.length];
      final lon1 = p1.longitude * math.pi / 180.0;
      final lon2 = p2.longitude * math.pi / 180.0;
      final lat1 = p1.latitude * math.pi / 180.0;
      final lat2 = p2.latitude * math.pi / 180.0;
      total += (lon2 - lon1) * (2 + math.sin(lat1) + math.sin(lat2));
    }
    return (total * earthRadius * earthRadius / 2.0).abs();
  }

  static LatLng centroid(List<LatLng> ring) {
    if (ring.isEmpty) return const LatLng(41.3111, 69.2797);
    var lat = 0.0;
    var lon = 0.0;
    for (final p in ring) {
      lat += p.latitude;
      lon += p.longitude;
    }
    return LatLng(lat / ring.length, lon / ring.length);
  }

  static bool pointInPolygon(double lat, double lon, List<LatLng> ring) {
    var inside = false;
    for (int i = 0, j = ring.length - 1; i < ring.length; j = i++) {
      final xi = ring[i].longitude, yi = ring[i].latitude;
      final xj = ring[j].longitude, yj = ring[j].latitude;
      final intersect = ((yi > lat) != (yj > lat)) &&
          (lon < (xj - xi) * (lat - yi) / ((yj - yi) == 0 ? 1e-12 : (yj - yi)) + xi);
      if (intersect) inside = !inside;
    }
    return inside;
  }

  static ({double minLat, double maxLat, double minLon, double maxLon}) bbox(List<LatLng> ring) {
    var minLat = 90.0, maxLat = -90.0, minLon = 180.0, maxLon = -180.0;
    for (final p in ring) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLon) minLon = p.longitude;
      if (p.longitude > maxLon) maxLon = p.longitude;
    }
    return (minLat: minLat, maxLat: maxLat, minLon: minLon, maxLon: maxLon);
  }

  // Heat Island Model
  static const _hotZones = [
    [41.3268, 69.2340, 7.0, 500.0],
    [41.2579, 69.2811, 8.0, 1200.0],
    [41.2280, 69.2230, 6.0, 1500.0],
    [41.2920, 69.2880, 5.0, 600.0],
    [41.2400, 69.3400, 5.0, 700.0],
    [41.3530, 69.2210, 4.0, 700.0],
    [41.2850, 69.2050, 3.0, 1400.0],
  ];
  static const _coolZones = [
    [41.3446, 69.3215, 8.0, 700.0],
    [41.3040, 69.2430, 6.0, 600.0],
    [41.3380, 69.3340, 5.0, 450.0],
    [41.3290, 69.2850, 4.0, 450.0],
    [41.3680, 69.2960, 3.0, 700.0],
  ];

  static double _hash2(int i, int j) {
    final h = math.sin(i * 127.1 + j * 311.7) * 43758.5453;
    return h - h.floor();
  }

  static double _vnoise(double x, double y) {
    final i = x.floor(), j = y.floor();
    final fx = x - i, fy = y - j;
    final u = fx * fx * (3 - 2 * fx);
    final v = fy * fy * (3 - 2 * fy);
    final a = _hash2(i, j);
    final b = _hash2(i + 1, j);
    final c = _hash2(i, j + 1);
    final d = _hash2(i + 1, j + 1);
    return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v;
  }

  static double heatAt(
    double lat,
    double lon,
    List<({double lat, double lon, double weight})> pts,
    bool insideWithNdvi,
    double? greenPct,
    double air,
  ) {
    const ky = 111320.0;
    final kx = ky * math.cos(lat * math.pi / 180.0);
    var t = air +
        9 +
        3 * (_vnoise(lon / 0.006, lat / 0.006) - 0.5) * 2 +
        2 * (_vnoise(lon / 0.0018, lat / 0.0018) - 0.5) * 2;
    for (final h in _hotZones) {
      final dx = (lon - h[1]) * kx, dy = (lat - h[0]) * ky;
      t += h[2] * math.exp(-(dx * dx + dy * dy) / (2 * h[3] * h[3]));
    }
    for (final c in _coolZones) {
      final dx = (lon - c[1]) * kx, dy = (lat - c[0]) * ky;
      t -= c[2] * math.exp(-(dx * dx + dy * dy) / (2 * c[3] * c[3]));
    }
    if (insideWithNdvi && greenPct != null) {
      t -= greenPct / 100.0 * 8 - 2;
    }
    for (final p in pts) {
      final dx = (lon - p.lon) * kx, dy = (lat - p.lat) * ky;
      final d2 = dx * dx + dy * dy;
      if (d2 < 4900) {
        final sig = p.weight > 3 ? 18.0 : 9.0;
        t -= p.weight * math.exp(-d2 / (2 * sig * sig));
      }
    }
    return t;
  }

  static const _rampStops = [
    (0.0, [44, 123, 182]),
    (0.2, [171, 217, 233]),
    (0.4, [255, 255, 191]),
    (0.6, [253, 174, 97]),
    (0.8, [215, 25, 28]),
    (1.0, [127, 0, 0]),
  ];

  static List<int> _rampColor(double v) {
    final clamped = v.clamp(0.0, 1.0);
    for (var i = 1; i < _rampStops.length; i++) {
      if (clamped <= _rampStops[i].$1) {
        final a = _rampStops[i - 1].$1;
        final ca = _rampStops[i - 1].$2;
        final b = _rampStops[i].$1;
        final cb = _rampStops[i].$2;
        final f = (clamped - a) / (b - a);
        return [
          (ca[0] + (cb[0] - ca[0]) * f).round(),
          (ca[1] + (cb[1] - ca[1]) * f).round(),
          (ca[2] + (cb[2] - ca[2]) * f).round(),
        ];
      }
    }
    return _rampStops.last.$2;
  }

  static Uint8List renderHeatPng({
    required double north,
    required double south,
    required double west,
    required double east,
    required double airTemp,
    required List<({double lat, double lon, double weight})> pts,
    List<LatLng>? polygon,
    double? greenPct,
  }) {
    const w = 96;
    const h = 76;
    final im = img.Image(width: w, height: h);
    final mn = airTemp;
    final mx = airTemp + 24;
    for (var y = 0; y < h; y++) {
      final lat = north - (y + 0.5) / h * (north - south);
      for (var x = 0; x < w; x++) {
        final lon = west + (x + 0.5) / w * (east - west);
        final ins = polygon != null && polygon.length >= 3 && greenPct != null
            ? pointInPolygon(lat, lon, polygon)
            : false;
        final temp = heatAt(lat, lon, pts, ins, greenPct, airTemp);
        final rgb = _rampColor((temp - mn) / (mx - mn));
        im.setPixelRgba(x, y, rgb[0], rgb[1], rgb[2], 255);
      }
    }
    return Uint8List.fromList(img.encodePng(im));
  }

  static Future<double> fetchCurrentTemp(double lat, double lon) async {
    final uri = Uri.parse(
        'https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lon&current=temperature_2m&timezone=auto');
    final r = await http.get(uri).timeout(const Duration(seconds: 10));
    if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
    final j = jsonDecode(r.body) as Map<String, dynamic>;
    return (j['current']['temperature_2m'] as num).toDouble();
  }

  static Future<({double temp, String time})> fetchCurrentWeather(double lat, double lon) async {
    final uri = Uri.parse(
        'https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lon&current=temperature_2m&timezone=auto');
    final r = await http.get(uri).timeout(const Duration(seconds: 10));
    if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
    final j = jsonDecode(r.body) as Map<String, dynamic>;
    return (
      temp: (j['current']['temperature_2m'] as num).toDouble(),
      time: j['current']['time'].toString(),
    );
  }

  static Future<({double speed, int dir})> fetchLiveWind(double lat, double lon) async {
    final uri = Uri.parse(
        'https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lon&current=wind_speed_10m,wind_direction_10m&wind_speed_unit=ms&timezone=auto');
    final r = await http.get(uri).timeout(const Duration(seconds: 10));
    if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
    final j = jsonDecode(r.body) as Map<String, dynamic>;
    return (
      speed: (j['current']['wind_speed_10m'] as num).toDouble(),
      dir: (j['current']['wind_direction_10m'] as num).round() % 360,
    );
  }

  static Future<double> fetchSentinelNdvi({
    required String token,
    required List<LatLng> polygon,
    required String fromDate,
    required String toDate,
  }) async {
    final coords = polygon.map((p) => [p.longitude, p.latitude]).toList();
    if (coords.first[0] != coords.last[0] || coords.first[1] != coords.last[1]) {
      coords.add(coords.first);
    }
    const evalscript = '''//VERSION=3
function setup(){return {input:[{bands:["B04","B08","dataMask"]}],output:[{id:"default",bands:["veg","valid"],sampleType:"FLOAT32"}]}}
function evaluatePixel(s){let n=(s.B08-s.B04)/(s.B08+s.B04+0.00001);return {default:[s.dataMask && n>=0.3?1:0,s.dataMask?1:0]}}''';
    final from = '${fromDate}T00:00:00Z';
    final to = '${toDate}T23:59:59Z';
    final body = {
      'input': {
        'bounds': {
          'geometry': {'type': 'Polygon', 'coordinates': [coords]},
          'properties': {'crs': 'http://www.opengis.net/def/crs/EPSG/0/4326'},
        },
        'data': [
          {
            'type': 'sentinel-2-l2a',
            'dataFilter': {'timeRange': {'from': from, 'to': to}, 'maxCloudCoverage': 25},
          }
        ],
      },
      'aggregation': {
        'timeRange': {'from': from, 'to': to},
        'aggregationInterval': {'of': 'P40D'},
        'evalscript': evalscript,
        'resx': 10,
        'resy': 10,
      },
      'calculations': {'default': {'statistics': {'default': {}}}},
    };

    final r = await http
        .post(
          Uri.parse('https://services.sentinel-hub.com/api/v1/statistics'),
          headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 20));
    if (r.statusCode != 200) {
      final msg = r.body.length > 220 ? r.body.substring(0, 220) : r.body;
      throw Exception('HTTP ${r.statusCode}: $msg');
    }
    final j = jsonDecode(r.body) as Map<String, dynamic>;
    var wv = 0.0;
    var wd = 0.0;
    for (final d in (j['data'] as List? ?? const [])) {
      final bands = d['outputs']?['default']?['bands'];
      if (bands == null) continue;
      final veg = bands['veg']?['stats'];
      final valid = bands['valid']?['stats'];
      if (veg != null && valid != null) {
        final n = (valid['sampleCount'] as num?)?.toDouble() ?? 0.0;
        wv += ((veg['mean'] as num).toDouble()) * n;
        wd += ((valid['mean'] as num).toDouble()) * n;
      }
    }
    if (wd == 0) throw Exception('NO_PIXELS');
    return 100.0 * wv / wd;
  }

  static Future<({double lat, double lon})?> tryDeviceGps() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return null;
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        return null;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      return (lat: pos.latitude, lon: pos.longitude);
    } catch (_) {
      return null;
    }
  }

  static bool _inCA(double lat, double lon) => lat > 35 && lat < 47 && lon > 52 && lon < 80;

  static Future<SiteInfo> loadSite(double lat, double lon, String src, String? defKey, String lang) async {
    final year = DateTime.now().year - 1;
    final nomUri = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat=$lat&lon=$lon&zoom=16&accept-language=$lang');
    final soilUri = Uri.parse(
        'https://rest.isric.org/soilgrids/v2.0/properties/query?lon=$lon&lat=$lat&property=clay&property=sand&property=phh2o&depth=0-5cm&value=mean');
    final climUri = Uri.parse(
        'https://archive-api.open-meteo.com/v1/archive?latitude=$lat&longitude=$lon&start_date=$year-01-01&end_date=$year-12-31&daily=temperature_2m_max,precipitation_sum&timezone=auto');

    String? place;
    SoilInfo? soil;
    ClimateInfo? clim;

    await Future.wait([
      http.get(nomUri, headers: {'User-Agent': 'UrbanHeatAI-Flutter/1.0'}).timeout(const Duration(seconds: 9)).then((r) {
        if (r.statusCode == 200) {
          final j = jsonDecode(r.body) as Map<String, dynamic>;
          final a = (j['address'] as Map?) ?? {};
          final parts = [
            a['road'] ?? a['pedestrian'] ?? a['neighbourhood'],
            a['suburb'] ?? a['city_district'],
            a['city'] ?? a['town'] ?? a['village'],
          ].whereType<String>().where((s) => s.isNotEmpty).toList();
          place = parts.isNotEmpty ? parts.join(', ') : j['display_name']?.toString();
        }
      }).catchError((_) {}),
      http.get(soilUri).timeout(const Duration(seconds: 14)).then((r) {
        if (r.statusCode == 200) {
          final j = jsonDecode(r.body) as Map<String, dynamic>;
          final layers = (j['properties']?['layers'] as List?) ?? [];
          final vals = <String, double>{};
          for (final l in layers) {
            final name = l['name']?.toString();
            final depths = l['depths'] as List?;
            final values = depths != null && depths.isNotEmpty ? depths[0]['values'] as Map? : null;
            final mean = values?['mean'];
            final unitMeasure = l['unit_measure'] as Map?;
            final factor = (unitMeasure?['d_factor'] as num?)?.toDouble() ?? 1.0;
            if (name != null && mean is num) {
              vals[name] = mean.toDouble() / (factor == 0 ? 1.0 : factor);
            }
          }
          if (vals['clay'] != null && vals['sand'] != null) {
            final clay = vals['clay']!;
            final sand = vals['sand']!;
            final tex = sand > 65 ? 'sand' : clay > 35 ? 'clay' : 'loam';
            soil = SoilInfo(clay: clay, sand: sand, ph: vals['phh2o'], est: false, tex: tex);
          }
        }
      }).catchError((_) {}),
      http.get(climUri).timeout(const Duration(seconds: 12)).then((r) {
        if (r.statusCode == 200) {
          final j = jsonDecode(r.body) as Map<String, dynamic>;
          final d = j['daily'];
          if (d != null) {
            final times = (d['time'] as List?) ?? [];
            final precs = (d['precipitation_sum'] as List?) ?? [];
            final tmaxs = (d['temperature_2m_max'] as List?) ?? [];
            var rain = 0.0;
            final mo = <String, List<double>>{};
            for (var i = 0; i < times.length; i++) {
              final pr = precs[i];
              final tx = tmaxs[i];
              if (pr is num) rain += pr.toDouble();
              if (tx is num) {
                final m = times[i].toString().substring(5, 7);
                (mo[m] ??= []).add(tx.toDouble());
              }
            }
            if (mo.isNotEmpty) {
              final mx = mo.values
                  .map((a) => a.reduce((x, y) => x + y) / a.length)
                  .reduce(math.max);
              clim = ClimateInfo(rainMm: rain, tmax: mx, year: year, est: false);
            }
          }
        }
      }).catchError((_) {}),
    ]);

    soil ??= _inCA(lat, lon)
        ? const SoilInfo(clay: 22, sand: 35, ph: 8.1, est: true, tex: 'loam')
        : const SoilInfo(clay: 25, sand: 40, ph: 7.0, est: true, tex: 'loam');
    clim ??= _inCA(lat, lon)
        ? const ClimateInfo(rainMm: 420, tmax: 36, est: true)
        : const ClimateInfo(rainMm: 600, tmax: 30, est: true);

    return SiteInfo(lat: lat, lon: lon, src: src, defKey: defKey, place: place, soil: soil!, clim: clim!);
  }

  static ({List<SpeciesInfo> trees, List<SpeciesInfo> shrubs}) recommendSpecies(SiteInfo? site) {
    final p = site?.clim.rainMm ?? 420.0;
    final tmax = site?.clim.tmax ?? 36.0;
    final tex = site?.soil.tex ?? 'loam';
    final ph = site?.soil.ph ?? 8.1;
    final arid = p < 250 ? 3 : (p < 500 ? 2 : 1);
    final heat = tmax >= 34;

    double score(SpeciesInfo sp) {
      return (sp.textures.contains(tex) ? 2.0 : -2.0) +
          (ph <= sp.maxPh ? 1.0 : -3.0) +
          (sp.drought >= arid ? 2.0 : -(arid - sp.drought) * 2.0) +
          (heat && sp.drought >= 2 ? 1.0 : 0.0) +
          (sp.needsIrrigation && arid >= 2 ? -1.0 : 0.0) +
          sp.bonus * 0.1;
    }

    List<SpeciesInfo> rank(String kind) {
      final items = speciesCatalog.where((s) => s.kind == kind).toList();
      items.sort((a, b) => score(b).compareTo(score(a)));
      return items;
    }

    return (trees: rank('tree').take(3).toList(), shrubs: rank('shrub').take(2).toList());
  }
}
