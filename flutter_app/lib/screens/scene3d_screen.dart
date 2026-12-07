import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import '../data/catalog.dart';
import '../services/geo_api.dart';
import '../services/image_analyzer.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common_ui.dart';

class Scene3DScreen extends StatefulWidget {
  final AppState state;
  const Scene3DScreen({super.key, required this.state});

  @override
  State<Scene3DScreen> createState() => _Scene3DScreenState();
}

class _Scene3DScreenState extends State<Scene3DScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  double _yaw = 0.62;
  double _pitch = 0.62;
  double _zoom = 1.0;

  double _scanTime = 0.0;
  DateTime _lastTick = DateTime.now();
  bool _baPlaying = false;
  String? _windStatus;

  // Cached photo analysis
  img.Image? _cachedPhoto;
  ImageAnalysis? _cachedAnalysis;
  List<bool>? _baseMask;
  int _gx = 24;
  int _gy = 18;

  // Wind particles
  final List<_WindParticle> _particles = List.generate(280, (i) => _WindParticle(i));

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: const Duration(seconds: 10))
      ..addListener(_tick)
      ..repeat();
    _rebuildPhotoCache();
  }

  void _tick() {
    final now = DateTime.now();
    final dt = (now.difference(_lastTick).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastTick = now;

    if (widget.state.mode3d == 'photo') {
      _scanTime += dt;
    } else if (widget.state.mode3d == 'wind') {
      _stepWind(dt);
    } else if (widget.state.mode3d == 'ba' && _baPlaying) {
      widget.state.baValue = (widget.state.baValue + dt / 4.0).clamp(0.0, 1.0);
      if (widget.state.baValue >= 1.0) _baPlaying = false;
    }
    if (mounted) setState(() {});
  }

  void _rebuildPhotoCache() {
    final src = widget.state.photo3dImage ?? ImageAnalyzerService.demoYardImage();
    if (identical(src, _cachedPhoto) && _cachedAnalysis != null) return;
    _cachedPhoto = src;
    _gx = 20;
    _gy = math.max(10, (20 * src.height / src.width).round());
    final small = ImageAnalyzerService.decodeAndResize(
          Uint8List.fromList(img.encodePng(src)),
          180,
        ) ??
        src;
    _cachedAnalysis = ImageAnalyzerService.analyzeImage(small, gx: _gx, gy: _gy);
    _baseMask = ImageAnalyzerService.plantMask(_cachedAnalysis!, _gx, _gy);
    _scanTime = 0.0;
  }

  void _stepWind(double dt) {
    final rad = widget.state.windDir * math.pi / 180.0;
    final dx = -math.sin(rad);
    final dz = math.cos(rad);
    final sp = widget.state.windSpeed * 1.6;
    final layout = _buildSiteLayout();
    final trees = layout.plants.where((p) => p.tree).toList();

    for (final p in _particles) {
      p.vx += (dx * sp - p.vx) * dt * 1.2;
      p.vz += (dz * sp - p.vz) * dt * 1.2;
      p.vy += (0 - p.vy) * dt * 0.8;

      for (final b in layout.bld) {
        final hw = b.w / 2 + 0.8;
        final hd = b.d / 2 + 0.8;
        final ox = p.x - b.x;
        final oz = p.z - b.z;
        if (ox.abs() < hw && oz.abs() < hd && p.y < b.h + 1.2) {
          if (hw - ox.abs() < hd - oz.abs()) {
            p.x = b.x + (ox >= 0 ? 1 : -1) * hw;
            p.vx *= 0.2;
            p.vz += (oz >= 0 ? 1 : -1) * sp * 0.6;
          } else {
            p.z = b.z + (oz >= 0 ? 1 : -1) * hd;
            p.vz *= 0.2;
            p.vx += (ox >= 0 ? 1 : -1) * sp * 0.6;
          }
          p.vy += sp * 0.25;
          p.heat = math.min(1.0, p.heat + dt * 0.5);
        }
      }

      var cooled = false;
      if (widget.state.windShowTrees && p.y < 4.2) {
        for (final t in trees) {
          final ex = p.x - t.x;
          final ez = p.z - t.z;
          if (ex * ex + ez * ez < 3.2) {
            cooled = true;
            break;
          }
        }
      }
      if (cooled) {
        p.vx *= 1 - dt * 2.2;
        p.vz *= 1 - dt * 2.2;
        p.heat = math.max(0.0, p.heat - dt * 1.6);
      } else if (p.y < 3) {
        p.heat = math.min(1.0, p.heat + dt * 0.08);
      }

      p.x += p.vx * dt;
      p.y = (p.y + p.vy * dt).clamp(0.2, 16.0);
      p.z += p.vz * dt;
      if (p.x.abs() > 42 || p.z.abs() > 42) {
        p.respawn(dx, dz);
      }
    }
  }

  _SiteLayout _buildSiteLayout() {
    final s = widget.state;
    if (s.mapPolygon.length >= 3) {
      final c = GeoApiService.centroid(s.mapPolygon);
      const ky = 111320.0;
      final kx = ky * math.cos(c.latitude * math.pi / 180.0);
      final pts = s.mapPolygon.map((p) => [(p.longitude - c.longitude) * kx, -(p.latitude - c.latitude) * ky]).toList();
      var ext = 1.0;
      for (final p in pts) {
        ext = math.max(ext, math.max(p[0].abs(), p[1].abs()));
      }
      final sc = 20.0 / ext;
      final ring = pts.map((p) => Offset(p[0] * sc, p[1] * sc)).toList();
      final plants = <_SitePlant>[];
      if (s.mapPlantingPoints.isNotEmpty) {
        for (final p in s.mapPlantingPoints.take(120)) {
          plants.add(_SitePlant(
            (p.point.longitude - c.longitude) * kx * sc,
            -(p.point.latitude - c.latitude) * ky * sc,
            p.isTree,
          ));
        }
      } else {
        for (var x = -18.0; x <= 18.0; x += 4.5) {
          for (var z = -18.0; z <= 18.0; z += 4.5) {
            if (_inRing(x, z, ring)) plants.add(_SitePlant(x, z, ((x + z).round()) % 8 == 0));
          }
        }
      }
      final blds = List.generate(6, (i) {
        final a = i / 6 * math.pi * 2 + 0.3;
        return _SiteBld(math.cos(a) * 28, math.sin(a) * 28, 7 + (i % 3) * 2.5, 7 + ((i + 1) % 3) * 2.5, 7 + (i % 4) * 3.0);
      });
      return _SiteLayout(
        ring: ring,
        plants: plants,
        bld: blds,
        areaM: GeoApiService.polygonAreaMeters(s.mapPolygon),
        userSite: true,
      );
    }

    final plants = <_SitePlant>[];
    for (var x = -15.0; x <= 15.0; x += 5) {
      plants.add(_SitePlant(x, -9, true));
      plants.add(_SitePlant(x, 10, true));
    }
    for (var z = -4.0; z <= 5.0; z += 4.5) {
      plants.add(_SitePlant(-15, z, true));
      plants.add(_SitePlant(15, z, true));
    }
    for (var x = -9.0; x <= 9.0; x += 3) {
      plants.add(_SitePlant(x, -6, false));
      plants.add(_SitePlant(x, 7, false));
    }
    return _SiteLayout(
      ring: const [Offset(-18, -12), Offset(18, -12), Offset(18, 13), Offset(-18, 13)],
      plants: plants,
      bld: const [
        _SiteBld(0, -19, 24, 7, 9),
        _SiteBld(-29, 0, 7, 30, 15),
        _SiteBld(29, 2, 7, 26, 12),
        _SiteBld(-12, 24, 12, 7, 6),
        _SiteBld(14, 24, 12, 7, 7),
      ],
      areaM: 36 * 25 * 4.0,
      userSite: false,
    );
  }

  static bool _inRing(double x, double z, List<Offset> ring) {
    var c = false;
    for (int i = 0, j = ring.length - 1; i < ring.length; j = i++) {
      final xi = ring[i].dx, zi = ring[i].dy;
      final xj = ring[j].dx, zj = ring[j].dy;
      if ((zi > z) != (zj > z) && x < (xj - xi) * (z - zi) / (zj - zi) + xi) {
        c = !c;
      }
    }
    return c;
  }

  bool _isBldCell(ImageAnalysis a, int k) {
    final c = a.cells![k];
    final q = a.info![k];
    final j = k ~/ _gx;
    return c == 'win' || q.ax / (q.n > 0 ? q.n : 1) > 0.12 || ((c == 'hard' || c == 'white') && j < _gy * 0.45);
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    _rebuildPhotoCache();
    final a = _cachedAnalysis!;
    final base = _baseMask!;
    final effectiveMask = List<bool>.generate(base.length, (k) => s.photo3dOverrides[k] ?? base[k]);
    final layout = _buildSiteLayout();
    final recs = GeoApiService.recommendSpecies(s.site3d);

    // Compute photo plan counts
    final occ = <int>{};
    final treeCells = <int>[];
    final shrubCells = <int>[];
    bool nearOcc(int i, int j, int r) {
      for (var da = -r; da <= r; da++) {
        for (var db = -r; db <= r; db++) {
          if (occ.contains((j + db) * _gx + (i + da))) return true;
        }
      }
      return false;
    }

    for (var j = 0; j < _gy; j++) {
      for (var i = 0; i < _gx; i++) {
        final k = j * _gx + i;
        if (effectiveMask[k] && treeCells.length < 60 && !nearOcc(i, j, 2)) {
          occ.add(k);
          treeCells.add(k);
        }
      }
    }
    for (var j = 0; j < _gy; j++) {
      for (var i = 0; i < _gx; i++) {
        final k = j * _gx + i;
        if (!effectiveMask[k] || occ.contains(k) || shrubCells.length >= 80) continue;
        final isEdge = const [[-1, 0], [1, 0], [0, -1], [0, 1]].any((d) {
          final na = i + d[0], nb = j + d[1];
          return na < 0 || nb < 0 || na >= _gx || nb >= _gy || !effectiveMask[nb * _gx + na];
        });
        if (isEdge && !nearOcc(i, j, 1)) {
          occ.add(k);
          shrubCells.add(k);
        }
      }
    }

    final plantableCount = effectiveMask.where((v) => v).length;
    final totalCells = a.cells!.length;
    final bldCount = List.generate(totalCells, (k) => _isBldCell(a, k) ? 1 : 0).reduce((x, y) => x + y);
    final hardCount = List.generate(totalCells, (k) {
      final c = a.cells![k];
      return (!effectiveMask[k] && !_isBldCell(a, k) && (c == 'hard' || c == 'white')) ? 1 : 0;
    }).reduce((x, y) => x + y);

    final treesBaCount = layout.plants.where((p) => p.tree).length;
    final shrubsBaCount = layout.plants.length - treesBaCount;
    final cov = math.min(0.85, (treesBaCount * 40 + shrubsBaCount * 3) / layout.areaM);

    String hudText;
    if (s.mode3d == 'photo') {
      hudText = '${s.t('d3_photo')}\n${s.t('z_ok')}: ${(100 * plantableCount / totalCells).round()}%\n🌳 ${treeCells.length} · 🌿 ${shrubCells.length}';
    } else if (s.mode3d == 'wind') {
      hudText = '${s.t('d3_wind')}\n${s.t('w_dir')}: ${s.windDir}° · ${s.windSpeed} ${s.t('ms')}';
    } else {
      final idx = (100 * (1 - 0.55 * cov * s.baValue)).round();
      hudText = '${s.baValue < 0.5 ? s.t('ba_before') : s.t('ba_after')} · ${(s.baValue * 100).round()}%\n🌳 ${(treesBaCount * math.min(1.0, s.baValue * 1.2)).round()} · ${s.t('ba_idx')}: $idx';
    }

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        SegmentedTabs(
          items: [
            (id: 'photo', label: s.t('d3_photo')),
            (id: 'wind', label: s.t('d3_wind')),
            (id: 'ba', label: s.t('d3_ba')),
          ],
          selected: s.mode3d,
          onSelect: (m) => setState(() {
            s.mode3d = m;
            if (m == 'photo') _scanTime = 0.0;
          }),
        ),

        // 3D Viewport Card
        CardBox(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  height: 290,
                  width: double.infinity,
                  child: GestureDetector(
                    onPanUpdate: (d) {
                      setState(() {
                        _yaw += d.delta.dx * 0.01;
                        _pitch = (_pitch + d.delta.dy * 0.008).clamp(0.22, 1.35);
                      });
                    },
                    onTapUp: s.mode3d == 'photo'
                        ? (details) {
                            final box = context.findRenderObject() as RenderBox?;
                            if (box == null) return;
                            final w = box.size.width - 20;
                            const h = 290.0;
                            final k = _hitTestPhotoCell(details.localPosition, Size(w, h), a);
                            if (k != null && a.cells![k] != 'sky') {
                              setState(() {
                                s.photo3dOverrides[k] = !effectiveMask[k];
                              });
                            }
                          }
                        : null,
                    child: Stack(
                      children: [
                        RepaintBoundary(
                          child: CustomPaint(
                            size: Size.infinite,
                            painter: _Scene3DPainter(
                              mode: s.mode3d,
                              yaw: _yaw,
                              pitch: _pitch,
                              zoom: _zoom,
                              analysis: a,
                              gx: _gx,
                              gy: _gy,
                              mask: effectiveMask,
                              treeCells: treeCells,
                              shrubCells: shrubCells,
                              recs: recs,
                              scanTime: _scanTime,
                              isBldFn: (k) => _isBldCell(a, k),
                              layout: layout,
                              particles: _particles,
                              windShowTrees: s.windShowTrees,
                              baValue: s.baValue,
                              shimmerPhase: _anim.value,
                            ),
                          ),
                        ),
                        Positioned(
                          left: 8,
                          top: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                            decoration: BoxDecoration(
                              color: AppColors.deep.withValues(alpha: 0.86),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(hudText, style: const TextStyle(color: Colors.white, fontSize: 11.5, height: 1.3)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  const Icon(Icons.zoom_in, size: 18, color: AppColors.mut),
                  Expanded(
                    child: Slider(
                      value: _zoom,
                      min: 0.6,
                      max: 1.8,
                      onChanged: (v) => setState(() => _zoom = v),
                    ),
                  ),
                ],
              ),
              Text(s.t('d3_ctrl'), style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),

        // Mode-specific controls
        if (s.mode3d == 'photo')
          CardBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.t('d3_photo'), style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(s.t('d3_photo_desc'), style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.soft, foregroundColor: AppColors.deep2),
                      onPressed: () async {
                        final xf = await ImagePicker().pickImage(source: ImageSource.camera);
                        if (xf != null) {
                          await s.setPhoto3D(await xf.readAsBytes());
                          _rebuildPhotoCache();
                        }
                      },
                      icon: const Icon(Icons.photo_camera, size: 18),
                      label: Text(s.t('cam_btn')),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.soft, foregroundColor: AppColors.deep2),
                      onPressed: () async {
                        final xf = await ImagePicker().pickImage(source: ImageSource.gallery);
                        if (xf != null) {
                          await s.setPhoto3D(await xf.readAsBytes());
                          _rebuildPhotoCache();
                        }
                      },
                      icon: const Icon(Icons.photo_library, size: 18),
                      label: Text(s.t('gal_btn')),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.drop),
                      onPressed: () => s.ensureSite3D(force: true),
                      child: Text(s.t('geo_btn')),
                    ),
                  ],
                ),
                if (s.site3dStatus != null) StatusBox(s.site3dStatus!),
                if (s.site3d != null) _buildSiteInfo(s, s.site3d!, recs),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ElevatedButton(
                      onPressed: () async {
                        if (s.photo3dImage == null) {
                          final xf = await ImagePicker().pickImage(source: ImageSource.camera);
                          if (xf != null) await s.setPhoto3D(await xf.readAsBytes());
                        }
                        await s.ensureSite3D();
                        setState(() => _scanTime = 0.0);
                      },
                      child: Text(s.t('d3_scan')),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.soft, foregroundColor: AppColors.deep2),
                      onPressed: () {
                        s.photo3dImage = null;
                        s.photo3dBytes = null;
                        s.photo3dOverrides = {};
                        _cachedPhoto = null;
                        _rebuildPhotoCache();
                        setState(() {});
                      },
                      child: Text(s.t('d3_demo')),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _zoneRow(s.t('z_ok'), (100 * plantableCount / totalCells).round(), const Color(0xFF9BE15D)),
                _zoneRow(s.t('z_veg'), (a.veg * 100).round(), const Color(0xFF1E7A46)),
                _zoneRow(s.t('z_soil'), (a.soil * 100).round(), const Color(0xFFB07A45)),
                _zoneRow(s.t('z_no'), (100 * hardCount / totalCells).round(), const Color(0xFFFF8C42)),
                _zoneRow(s.t('z_bld'), (100 * bldCount / totalCells).round(), const Color(0xFFE53935)),
                _zoneRow(s.t('z_sky'), (a.sky * 100).round(), const Color(0xFF6AB7FF)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: MetricBox(label: s.t('sc_trees'), value: '${treeCells.length}')),
                    const SizedBox(width: 8),
                    Expanded(child: MetricBox(label: s.t('sc_shrubs'), value: '${shrubCells.length}')),
                  ],
                ),
                if (treeCells.isEmpty && shrubCells.isEmpty) StatusBox(s.t('sc_none')),
                const SizedBox(height: 6),
                Text('${s.t('sc_rule')} ${s.t('sc_tap')}', style: Theme.of(context).textTheme.bodySmall),
                StatusBox(s.t('d3_photo_note'), isNote: true),
              ],
            ),
          )
        else if (s.mode3d == 'wind')
          CardBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.t('d3_wind'), style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(s.t('d3_wind_desc'), style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 8),
                Text('${s.t('w_dir')}: ${s.windDir}°', style: const TextStyle(fontWeight: FontWeight.w700)),
                Slider(
                  value: s.windDir.toDouble(),
                  min: 0,
                  max: 359,
                  onChanged: (v) => setState(() => s.windDir = v.round()),
                ),
                Text('${s.t('w_spd')}: ${s.windSpeed} ${s.t('ms')}', style: const TextStyle(fontWeight: FontWeight.w700)),
                Slider(
                  value: s.windSpeed,
                  min: 0.5,
                  max: 12,
                  divisions: 23,
                  onChanged: (v) => setState(() => s.windSpeed = v),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: s.windShowTrees,
                  onChanged: (v) => setState(() => s.windShowTrees = v ?? true),
                  title: Text(s.t('w_trees'), style: const TextStyle(fontWeight: FontWeight.w600)),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.drop),
                  onPressed: () async {
                    final c = s.mapPolygon.length >= 3
                        ? GeoApiService.centroid(s.mapPolygon)
                        : null;
                    final lat = c?.latitude ?? 41.3111;
                    final lon = c?.longitude ?? 69.2797;
                    try {
                      final w = await GeoApiService.fetchLiveWind(lat, lon);
                      s.windSpeed = ((w.speed * 2).round() / 2).clamp(0.5, 12.0);
                      s.windDir = w.dir;
                      setState(() => _windStatus = s.t('w_rok', [w.speed, w.dir]));
                    } catch (e) {
                      setState(() => _windStatus = s.t('w_err', [e.toString()]));
                    }
                  },
                  child: Text(s.t('w_real')),
                ),
                StatusBox(_windStatus ?? s.t(layout.userSite ? 'w_site' : 'w_demo')),
                StatusBox(s.t('w_note'), isNote: true),
              ],
            ),
          )
        else
          CardBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.t('d3_ba'), style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(s.t('d3_ba_desc'), style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.heat),
                      onPressed: () => setState(() {
                        _baPlaying = false;
                        s.baValue = 0.0;
                      }),
                      child: Text(s.t('ba_before')),
                    ),
                    ElevatedButton(
                      onPressed: () => setState(() {
                        _baPlaying = false;
                        s.baValue = 1.0;
                      }),
                      child: Text(s.t('ba_after')),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.soft, foregroundColor: AppColors.deep2),
                      onPressed: () => setState(() {
                        s.baValue = 0.0;
                        _baPlaying = true;
                      }),
                      child: Text(s.t('ba_play')),
                    ),
                  ],
                ),
                Slider(
                  value: s.baValue,
                  min: 0,
                  max: 1,
                  onChanged: (v) => setState(() {
                    _baPlaying = false;
                    s.baValue = v;
                  }),
                ),
                Row(
                  children: [
                    Expanded(child: MetricBox(label: s.t('ba_cov'), value: '${(cov * 100 * s.baValue).round()}%')),
                    const SizedBox(width: 8),
                    Expanded(
                        child: MetricBox(
                            label: s.t('ba_idx'), value: '${(100 * (1 - 0.55 * cov * s.baValue)).round()}')),
                  ],
                ),
                StatusBox(s.t('ba_note'), isNote: true),
              ],
            ),
          ),
      ],
    );
  }

  int? _hitTestPhotoCell(Offset tap, Size size, ImageAnalysis a) {
    final w = 32.0;
    final h = w * _gy / _gx;
    int? bestK;
    var bestDist = 26.0;
    for (var j = 0; j < _gy; j++) {
      for (var i = 0; i < _gx; i++) {
        final x = -w / 2 + (i + 0.5) * w / _gx;
        final z = -h / 2 + (j + 0.5) * h / _gy;
        final p = _Scene3DPainter.project(x, 0.2, z, _yaw, _pitch, _zoom, size);
        final d = (p - tap).distance;
        if (d < bestDist) {
          bestDist = d;
          bestK = j * _gx + i;
        }
      }
    }
    return bestK;
  }

  Widget _zoneRow(String label, int pct, Color col) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(width: 14, height: 14, decoration: BoxDecoration(color: col, borderRadius: BorderRadius.circular(4))),
          const SizedBox(width: 8),
          Expanded(child: Text(label)),
          Text('$pct%', style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _buildSiteInfo(
    AppState s,
    SiteInfo site,
    ({List<SpeciesInfo> trees, List<SpeciesInfo> shrubs}) recs,
  ) {
    final src = site.src == 'gps'
        ? s.t('geo_src_gps')
        : (site.src == 'exif' ? s.t('geo_src_exif') : s.t('geo_src_def', [s.t(site.defKey ?? 'geo_def_tk')]));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StatusBox(
          '📍 ${s.t('geo_place')}: ${site.place ?? '${site.lat.toStringAsFixed(4)}, ${site.lon.toStringAsFixed(4)}'}\n'
          '$src\n'
          '🟫 ${s.t('geo_soil')}: ${s.t('geo_soil_v', [s.t('tex_${site.soil.tex}'), site.soil.clay.round(), site.soil.sand.round(), site.soil.ph?.toStringAsFixed(1) ?? '—'])} (${site.soil.est ? s.t('geo_est') : s.t('geo_sg')})\n'
          '☀️ ${s.t('geo_clim')}: ${s.t('geo_clim_v', [site.clim.rainMm.round(), site.clim.tmax.round()])} (${site.clim.est ? s.t('geo_est') : s.t('geo_om', [site.clim.year ?? ''])})',
          isNote: true,
        ),
        const SizedBox(height: 10),
        Text(s.t('geo_rec'), style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 6),
        ...recs.trees.followedBy(recs.shrubs).map((sp) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 14,
                    height: 14,
                    margin: const EdgeInsets.only(top: 3),
                    decoration: BoxDecoration(color: sp.color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${s.tTri(sp.name)} · ${sp.kind == 'tree' ? s.t('rp_tree') : s.t('rp_shrub')}',
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 3),
                        Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: [
                            if (sp.drought == 3) Pill(s.t('tg_dry')),
                            if (sp.saltTolerant) Pill(s.t('tg_salt')),
                            if (sp.needsIrrigation) Pill(s.t('tg_irr')),
                            if (sp.maxPh >= 8.5) Pill(s.t('tg_alk')),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )),
        Text(s.t('geo_note'), style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _SitePlant {
  final double x, z;
  final bool tree;
  const _SitePlant(this.x, this.z, this.tree);
}

class _SiteBld {
  final double x, z, w, d, h;
  const _SiteBld(this.x, this.z, this.w, this.d, this.h);
}

class _SiteLayout {
  final List<Offset> ring;
  final List<_SitePlant> plants;
  final List<_SiteBld> bld;
  final double areaM;
  final bool userSite;
  const _SiteLayout({
    required this.ring,
    required this.plants,
    required this.bld,
    required this.areaM,
    required this.userSite,
  });
}

class _WindParticle {
  double x = 0, y = 2, z = 0, vx = 0, vy = 0, vz = 0, heat = 0.7;
  _WindParticle(int i) {
    final r = math.Random(i * 37 + 11);
    x = (r.nextDouble() - 0.5) * 76;
    z = (r.nextDouble() - 0.5) * 76;
    y = 0.4 + r.nextDouble() * 8;
    heat = 0.55 + r.nextDouble() * 0.45;
  }

  void respawn(double dx, double dz) {
    final r = math.Random();
    final px = -dz, pz = dx;
    final o = (r.nextDouble() - 0.5) * 76;
    x = -dx * 38 + px * o;
    z = -dz * 38 + pz * o;
    y = 0.4 + r.nextDouble() * 8;
    vx = dx;
    vy = 0;
    vz = dz;
    heat = 0.55 + r.nextDouble() * 0.45;
  }
}

class _Scene3DPainter extends CustomPainter {
  final String mode;
  final double yaw;
  final double pitch;
  final double zoom;
  final ImageAnalysis analysis;
  final int gx;
  final int gy;
  final List<bool> mask;
  final List<int> treeCells;
  final List<int> shrubCells;
  final ({List<SpeciesInfo> trees, List<SpeciesInfo> shrubs}) recs;
  final double scanTime;
  final bool Function(int k) isBldFn;
  final _SiteLayout layout;
  final List<_WindParticle> particles;
  final bool windShowTrees;
  final double baValue;
  final double shimmerPhase;

  _Scene3DPainter({
    required this.mode,
    required this.yaw,
    required this.pitch,
    required this.zoom,
    required this.analysis,
    required this.gx,
    required this.gy,
    required this.mask,
    required this.treeCells,
    required this.shrubCells,
    required this.recs,
    required this.scanTime,
    required this.isBldFn,
    required this.layout,
    required this.particles,
    required this.windShowTrees,
    required this.baValue,
    required this.shimmerPhase,
  });

  static Offset project(double x, double y, double z, double yaw, double pitch, double zoom, Size size) {
    final cy = math.cos(yaw), sy = math.sin(yaw);
    final cp = math.cos(pitch), sp = math.sin(pitch);
    final x1 = x * cy - z * sy;
    final z1 = x * sy + z * cy;
    final y2 = y * cp - z1 * sp;
    final z2 = y * sp + z1 * cp;
    final dist = 68.0;
    final persp = dist / math.max(12.0, dist - z2);
    final sc = math.min(size.width, size.height) * 0.018 * zoom * persp;
    return Offset(size.width / 2 + x1 * sc, size.height * 0.56 - y2 * sc);
  }

  static double depthOf(double x, double y, double z, double yaw, double pitch) {
    final cy = math.cos(yaw), sy = math.sin(yaw);
    final sp = math.sin(pitch);
    final z1 = x * sy + z * cy;
    return y * sp + z1 * math.cos(pitch);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final bg = mode == 'ba'
        ? Color.lerp(const Color(0xFFF3DCC0), const Color(0xFFCFE8F3), baValue)!
        : const Color(0xFFCFE8F3);
    canvas.drawRect(Offset.zero & size, Paint()..color = bg);

    if (mode == 'photo') {
      _paintPhotoScene(canvas, size);
    } else {
      _paintSiteScene(canvas, size);
    }
  }

  void _paintPhotoScene(Canvas canvas, Size size) {
    const w = 32.0;
    final h = w * gy / gx;
    const scanDur = 2.6;
    final sx = -w / 2 + math.min(1.0, scanTime / scanDur) * (w + 1);

    // Draw base slab
    final c0 = project(-w / 2, 0, -h / 2, yaw, pitch, zoom, size);
    final c1 = project(w / 2, 0, -h / 2, yaw, pitch, zoom, size);
    final c2 = project(w / 2, 0, h / 2, yaw, pitch, zoom, size);
    final c3 = project(-w / 2, 0, h / 2, yaw, pitch, zoom, size);
    canvas.drawPath(
      Path()..addPolygon([c0, c1, c2, c3], true),
      Paint()..color = const Color(0xFF5B4632),
    );

    // Draw classified grid cells
    final cw = w / gx;
    final ch = h / gy;
    for (var j = 0; j < gy; j++) {
      for (var i = 0; i < gx; i++) {
        final k = j * gx + i;
        final x0 = -w / 2 + i * cw;
        final z0 = -h / 2 + j * ch;
        final c = analysis.cells![k];
        final revealed = x0 < sx;
        Color col;
        if (!revealed) {
          col = c == 'veg'
              ? const Color(0xFF4D8842)
              : (c == 'soil' ? const Color(0xFF9E774D) : (c == 'sky' ? const Color(0xFF9AC5E4) : const Color(0xFF9E9D98)));
        } else {
          if (mask[k]) {
            col = const Color(0xFF9BE15D);
          } else if (c == 'sky') {
            col = const Color(0xFF6AB7FF);
          } else if (c == 'veg') {
            col = const Color(0xFF1E7A46);
          } else if (isBldFn(k)) {
            col = const Color(0xFFE53935);
          } else if (c == 'soil') {
            col = const Color(0xFFB07A45);
          } else {
            col = const Color(0xFFFF8C42);
          }
        }
        final yElev = c == 'veg' ? 0.25 : 0.05;
        final p0 = project(x0, yElev, z0, yaw, pitch, zoom, size);
        final p1 = project(x0 + cw, yElev, z0, yaw, pitch, zoom, size);
        final p2 = project(x0 + cw, yElev, z0 + ch, yaw, pitch, zoom, size);
        final p3 = project(x0, yElev, z0 + ch, yaw, pitch, zoom, size);
        canvas.drawPath(Path()..addPolygon([p0, p1, p2, p3], true), Paint()..color = col);
      }
    }

    // Scan beam
    if (scanTime < scanDur + 0.2) {
      final b0 = project(sx, 0, -h / 2, yaw, pitch, zoom, size);
      final b1 = project(sx, 4.5, -h / 2, yaw, pitch, zoom, size);
      final b2 = project(sx, 4.5, h / 2, yaw, pitch, zoom, size);
      final b3 = project(sx, 0, h / 2, yaw, pitch, zoom, size);
      canvas.drawPath(
        Path()..addPolygon([b0, b1, b2, b3], true),
        Paint()..color = const Color(0xFF5FF0FF).withValues(alpha: 0.48),
      );
    }

    // Depth-sorted plants
    final items = <({double d, double x, double z, bool tree, SpeciesInfo sp, double scale})>[];
    for (var n = 0; n < treeCells.length; n++) {
      final k = treeCells[n];
      final i = k % gx, j = k ~/ gx;
      final x = -w / 2 + (i + 0.5) * cw;
      final z = -h / 2 + (j + 0.5) * ch;
      final st = (scanDur + 0.6) + (x + w / 2) / w * 2.0;
      final prog = ((scanTime - st) / 1.2).clamp(0.0, 1.0);
      final ease = 1 - math.pow(1 - prog, 3).toDouble();
      if (ease > 0.02) {
        items.add((
          d: depthOf(x, 0, z, yaw, pitch),
          x: x,
          z: z,
          tree: true,
          sp: recs.trees[n % recs.trees.length],
          scale: ease * 0.9,
        ));
      }
    }
    for (var n = 0; n < shrubCells.length; n++) {
      final k = shrubCells[n];
      final i = k % gx, j = k ~/ gx;
      final x = -w / 2 + (i + 0.5) * cw;
      final z = -h / 2 + (j + 0.5) * ch;
      final st = (scanDur + 0.6) + (x + w / 2) / w * 2.0;
      final prog = ((scanTime - st) / 1.2).clamp(0.0, 1.0);
      final ease = 1 - math.pow(1 - prog, 3).toDouble();
      if (ease > 0.02) {
        items.add((
          d: depthOf(x, 0, z, yaw, pitch),
          x: x,
          z: z,
          tree: false,
          sp: recs.shrubs[n % recs.shrubs.length],
          scale: ease,
        ));
      }
    }
    items.sort((a, b) => a.d.compareTo(b.d));
    for (final it in items) {
      _drawPlant3D(canvas, size, it.x, it.z, it.tree, it.sp.color, it.scale);
    }
  }

  void _paintSiteScene(Canvas canvas, Size size) {
    final baseCol = mode == 'ba'
        ? Color.lerp(const Color(0xFFA49A8C), const Color(0xFF8F8F8A), baValue)!
        : const Color(0xFF8F8F8A);
    final groundCol = mode == 'ba'
        ? Color.lerp(const Color(0xFFC9A27A), const Color(0xFF5FAE5A), math.min(1.0, baValue * 1.4))!
        : const Color(0xFF6FB35A);

    // Base ground
    final bPts = [
      project(-42, 0, -42, yaw, pitch, zoom, size),
      project(42, 0, -42, yaw, pitch, zoom, size),
      project(42, 0, 42, yaw, pitch, zoom, size),
      project(-42, 0, 42, yaw, pitch, zoom, size),
    ];
    canvas.drawPath(Path()..addPolygon(bPts, true), Paint()..color = baseCol);

    // Site polygon
    if (layout.ring.length >= 3) {
      final rPts = layout.ring.map((p) => project(p.dx, 0.05, p.dy, yaw, pitch, zoom, size)).toList();
      canvas.drawPath(Path()..addPolygon(rPts, true), Paint()..color = groundCol);
      canvas.drawPath(
        Path()..addPolygon(rPts, true),
        Paint()
          ..color = const Color(0xFFE6A23C)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }

    // Collect depth-sorted drawables (buildings + plants)
    final drawables = <({double d, VoidCallback draw})>[];
    for (var i = 0; i < layout.bld.length; i++) {
      final b = layout.bld[i];
      drawables.add((
        d: depthOf(b.x, b.h / 2, b.z, yaw, pitch),
        draw: () => _drawBox3D(canvas, size, b, i % 2 == 0 ? const Color(0xFFE9E2D6) : const Color(0xFFD7CFC2)),
      ));
    }

    final showPlants = mode == 'wind' ? windShowTrees : true;
    if (showPlants) {
      for (var i = 0; i < layout.plants.length; i++) {
        final p = layout.plants[i];
        var sc = 1.0;
        if (mode == 'ba') {
          final delay = (i % 7) * 0.07;
          final k = ((baValue - delay) / 0.45).clamp(0.0, 1.0);
          sc = 1 - math.pow(1 - k, 3).toDouble();
          if (sc <= 0.02) continue;
        }
        final col = p.tree
            ? (i % 3 == 0 ? const Color(0xFF5CBF5E) : const Color(0xFF3F9F4A))
            : const Color(0xFF6FB24F);
        drawables.add((
          d: depthOf(p.x, 1.5, p.z, yaw, pitch),
          draw: () => _drawPlant3D(canvas, size, p.x, p.z, p.tree, col, sc),
        ));
      }
    }

    drawables.sort((a, b) => a.d.compareTo(b.d));
    for (final dr in drawables) {
      dr.draw();
    }

    // Wind streaks
    if (mode == 'wind') {
      final pPaint = Paint()..strokeWidth = 2.0..strokeCap = StrokeCap.round;
      for (final p in particles) {
        final a = project(p.x, p.y, p.z, yaw, pitch, zoom, size);
        final b = project(p.x - p.vx * 0.45, p.y - p.vy * 0.45, p.z - p.vz * 0.45, yaw, pitch, zoom, size);
        final r = (30 + p.heat * 224).round().clamp(0, 255);
        final g = (178 - p.heat * 64).round().clamp(0, 255);
        final bl = (255 - p.heat * 230).round().clamp(0, 255);
        pPaint.color = Color.fromARGB(215, r, g, bl);
        canvas.drawLine(a, b, pPaint);
      }
    }

    // Heat shimmer particles in BA mode
    if (mode == 'ba' && baValue < 0.95) {
      final alpha = (0.65 * (1 - baValue)).clamp(0.0, 1.0);
      final hPaint = Paint()..color = const Color(0xFFFF5A1F).withValues(alpha: alpha);
      for (var i = 0; i < 65; i++) {
        final x = ((math.sin(i * 19.3) * 0.5) * 34);
        final z = ((math.cos(i * 27.1) * 0.5) * 28);
        final y = ((shimmerPhase * 4 + i * 0.23) % 1.0) * 6.0;
        final pt = project(x, y, z, yaw, pitch, zoom, size);
        canvas.drawCircle(pt, 2.2, hPaint);
      }
    }
  }

  void _drawBox3D(Canvas canvas, Size size, _SiteBld b, Color wallCol) {
    final x0 = b.x - b.w / 2, x1 = b.x + b.w / 2;
    final z0 = b.z - b.d / 2, z1 = b.z + b.d / 2;
    final h = b.h;
    final b0 = project(x0, 0, z0, yaw, pitch, zoom, size);
    final b1 = project(x1, 0, z0, yaw, pitch, zoom, size);
    final b2 = project(x1, 0, z1, yaw, pitch, zoom, size);
    final b3 = project(x0, 0, z1, yaw, pitch, zoom, size);
    final t0 = project(x0, h, z0, yaw, pitch, zoom, size);
    final t1 = project(x1, h, z0, yaw, pitch, zoom, size);
    final t2 = project(x1, h, z1, yaw, pitch, zoom, size);
    final t3 = project(x0, h, z1, yaw, pitch, zoom, size);

    final faces = [
      (d: depthOf(b.x, h / 2, z0, yaw, pitch), pts: [b0, b1, t1, t0], col: wallCol),
      (d: depthOf(b.x, h / 2, z1, yaw, pitch), pts: [b3, b2, t2, t3], col: wallCol.withValues(alpha: 0.92)),
      (d: depthOf(x0, h / 2, b.z, yaw, pitch), pts: [b0, b3, t3, t0], col: Color.lerp(wallCol, Colors.black, 0.08)!),
      (d: depthOf(x1, h / 2, b.z, yaw, pitch), pts: [b1, b2, t2, t1], col: Color.lerp(wallCol, Colors.black, 0.14)!),
      (d: depthOf(b.x, h, b.z, yaw, pitch) + 0.5, pts: [t0, t1, t2, t3], col: const Color(0xFF9AA4A8)),
    ]..sort((a, b) => a.d.compareTo(b.d));

    for (final f in faces) {
      canvas.drawPath(Path()..addPolygon(f.pts, true), Paint()..color = f.col);
    }
  }

  void _drawPlant3D(Canvas canvas, Size size, double x, double z, bool isTree, Color leafCol, double scale) {
    final base = project(x, 0, z, yaw, pitch, zoom, size);
    if (!isTree) {
      final top = project(x, 0.65 * scale, z, yaw, pitch, zoom, size);
      final rad = (base - top).distance.clamp(2.5, 16.0);
      canvas.drawCircle(top, rad, Paint()..color = leafCol);
      return;
    }
    final trunkTop = project(x, 1.5 * scale, z, yaw, pitch, zoom, size);
    final crownCenter = project(x, 2.3 * scale, z, yaw, pitch, zoom, size);
    final crownR = (base - trunkTop).distance.clamp(4.0, 26.0) * 0.88;
    canvas.drawLine(
      base,
      trunkTop,
      Paint()
        ..color = const Color(0xFF7A5230)
        ..strokeWidth = math.max(1.5, crownR * 0.24)
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(crownCenter, crownR, Paint()..color = leafCol);
    canvas.drawCircle(
      crownCenter.translate(-crownR * 0.25, -crownR * 0.22),
      crownR * 0.65,
      Paint()..color = Color.lerp(leafCol, Colors.white, 0.16)!,
    );
  }

  @override
  bool shouldRepaint(covariant _Scene3DPainter old) => true;
}
