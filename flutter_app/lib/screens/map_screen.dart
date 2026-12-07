import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:path_provider/path_provider.dart';
import '../services/geo_api.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common_ui.dart';

class MapScreen extends StatefulWidget {
  final AppState state;
  const MapScreen({super.key, required this.state});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final _mapCtrl = MapController();
  bool _satellite = false;
  bool _heatOn = false;
  bool _heatAfter = false;
  double _heatOpacity = 0.55;
  final _airCtrl = TextEditingController(text: '38');
  Uint8List? _heatPng;
  LatLngBounds? _heatBounds;

  final _tokenCtrl = TextEditingController();
  String _fromDate = AppState.daysAgoStr(40);
  String _toDate = AppState.todayStr();
  String? _mapStatus;
  String? _ndviStatus;
  String? _weatherStatus;

  late TextEditingController _treesCtrl;
  late TextEditingController _shrubsCtrl;
  late TextEditingController _tpCtrl;
  late TextEditingController _spCtrl;

  @override
  void initState() {
    super.initState();
    final s = widget.state;
    _treesCtrl = TextEditingController(text: '${s.planTrees}');
    _shrubsCtrl = TextEditingController(text: '${s.planShrubs}');
    _tpCtrl = TextEditingController(text: '${s.treePrice}');
    _spCtrl = TextEditingController(text: '${s.shrubPrice}');
  }

  @override
  void dispose() {
    _airCtrl.dispose();
    _tokenCtrl.dispose();
    _treesCtrl.dispose();
    _shrubsCtrl.dispose();
    _tpCtrl.dispose();
    _spCtrl.dispose();
    super.dispose();
  }

  void _redrawHeat() {
    if (!_heatOn) return;
    LatLngBounds? b;
    try {
      b = _mapCtrl.camera.visibleBounds;
    } catch (_) {
      b = LatLngBounds(const LatLng(41.24, 69.18), const LatLng(41.38, 69.38));
    }
    final s = widget.state;
    final air = double.tryParse(_airCtrl.text) ?? 38.0;
    final pts = _heatAfter
        ? s.mapPlantingPoints
            .map((p) => (lat: p.point.latitude, lon: p.point.longitude, weight: p.isTree ? 6.0 : 2.0))
            .toList()
        : <({double lat, double lon, double weight})>[];

    final png = GeoApiService.renderHeatPng(
      north: b.north,
      south: b.south,
      west: b.west,
      east: b.east,
      airTemp: air,
      pts: pts,
      polygon: s.mapPolygon,
      greenPct: s.greenPct,
    );
    setState(() {
      _heatPng = png;
      _heatBounds = b;
    });
  }

  Future<void> _saveExportFile(String filename, String content) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final f = File('${dir.path}${Platform.pathSeparator}$filename');
      await f.writeAsString(content, encoding: utf8);
      widget.state.toast(widget.state.t('saved_file', [f.path]));
    } catch (e) {
      widget.state.toast(e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final polyArea = GeoApiService.polygonAreaMeters(s.mapPolygon);
    final budgetRows = s.computeBudget();
    final budgetTotal = s.computeBudgetTotal();
    final airVal = (double.tryParse(_airCtrl.text) ?? 38).round();

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        // 1. Map & Area Selection
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.t('m1_title'), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(s.t('m1_desc'), style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: !_satellite ? AppColors.leaf : AppColors.soft,
                        foregroundColor: !_satellite ? Colors.white : AppColors.deep2,
                        minimumSize: const Size(0, 38),
                      ),
                      onPressed: () => setState(() => _satellite = false),
                      child: Text(s.t('m_streets')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _satellite ? AppColors.leaf : AppColors.soft,
                        foregroundColor: _satellite ? Colors.white : AppColors.deep2,
                        minimumSize: const Size(0, 38),
                      ),
                      onPressed: () => setState(() => _satellite = true),
                      child: Text(s.t('m_sat')),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  height: 340,
                  child: RepaintBoundary(
                    child: FlutterMap(
                      mapController: _mapCtrl,
                    options: MapOptions(
                      initialCenter: s.mapPolygon.isNotEmpty
                          ? GeoApiService.centroid(s.mapPolygon)
                          : const LatLng(41.3111, 69.2797),
                      initialZoom: 12.5,
                      onTap: (_, pt) {
                        setState(() {
                          s.mapPolygon.add(pt);
                          s.mapPlantingPoints = [];
                          s.greenPct = null;
                          s.currentTempC = null;
                          _ndviStatus = s.t('nd_new');
                          if (s.mapPolygon.length >= 3) {
                            final a = GeoApiService.polygonAreaMeters(s.mapPolygon);
                            _mapStatus = s.t('ms_sel', [s.fmtNum(a)]);
                          } else {
                            _mapStatus = s.t('ms_start');
                          }
                        });
                        if (_heatOn) _redrawHeat();
                      },
                      onPositionChanged: (_, hasGesture) {
                        if (hasGesture && _heatOn) _redrawHeat();
                      },
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: _satellite
                            ? 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}'
                            : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'uz.urbanheat.ai',
                      ),
                      if (_heatOn && _heatPng != null && _heatBounds != null)
                        OverlayImageLayer(
                          overlayImages: [
                            OverlayImage(
                              bounds: _heatBounds!,
                              opacity: _heatOpacity,
                              imageProvider: MemoryImage(_heatPng!),
                            ),
                          ],
                        ),
                      if (s.mapPolygon.length >= 3)
                        PolygonLayer(
                          polygons: [
                            Polygon(
                              points: s.mapPolygon,
                              color: const Color(0xFFE6A23C).withValues(alpha: 0.22),
                              borderColor: const Color(0xFFE6A23C),
                              borderStrokeWidth: 2.5,
                            ),
                          ],
                        ),
                      if (s.mapPolygon.isNotEmpty)
                        MarkerLayer(
                          markers: s.mapPolygon
                              .map((pt) => Marker(
                                    point: pt,
                                    width: 14,
                                    height: 14,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFE6A23C),
                                        shape: BoxShape.circle,
                                        border: Border.all(color: Colors.white, width: 2),
                                      ),
                                    ),
                                  ))
                              .toList(),
                        ),
                      if (s.mapPlantingPoints.isNotEmpty)
                        CircleLayer(
                          circles: s.mapPlantingPoints
                              .map((p) => CircleMarker(
                                    point: p.point,
                                    radius: p.isTree ? 6 : 4,
                                    color: (p.isTree ? const Color(0xFF22C55E) : const Color(0xFFA3D977))
                                        .withValues(alpha: 0.9),
                                    borderColor: p.isTree ? const Color(0xFF136B39) : const Color(0xFF4E9A54),
                                    borderStrokeWidth: 1,
                                  ))
                              .toList(),
                        ),
                    ],
                  ),
                ),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  Pill(s.t('m_leg_plant')),
                  Pill(s.t('m_leg_border'), variant: 'heat'),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton(
                    onPressed: () {
                      if (s.mapPolygon.length < 3) {
                        s.toast(s.t('first_area'));
                        return;
                      }
                      final placed = s.generatePlantingPlan();
                      setState(() => _mapStatus = s.t('ms_plan', [placed]));
                      if (_heatOn) _redrawHeat();
                    },
                    child: Text(s.t('m_plan')),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.soft, foregroundColor: AppColors.deep2),
                    onPressed: () {
                      if (s.mapPolygon.isNotEmpty) {
                        setState(() {
                          s.mapPolygon.removeLast();
                          s.mapPlantingPoints = [];
                        });
                      }
                    },
                    child: Text(s.t('m_undo')),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.soft, foregroundColor: AppColors.deep2),
                    onPressed: () {
                      setState(() {
                        s.mapPolygon.clear();
                        s.mapPlantingPoints.clear();
                        s.greenPct = null;
                        _mapStatus = s.t('ms_none');
                      });
                      if (_heatOn) _redrawHeat();
                    },
                    child: Text(s.t('m_reset_poly')),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.soft, foregroundColor: AppColors.deep2),
                    onPressed: () {
                      setState(() {
                        s.mapPlantingPoints.clear();
                      });
                      if (_heatOn) _redrawHeat();
                    },
                    child: Text(s.t('m_clear')),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.soft, foregroundColor: AppColors.deep2),
                    onPressed: () {
                      if (s.mapPolygon.length < 3) {
                        s.toast(s.t('no_area'));
                        return;
                      }
                      final coords = s.mapPolygon.map((p) => [p.longitude, p.latitude]).toList();
                      coords.add(coords.first);
                      final geojson = {
                        'type': 'FeatureCollection',
                        'features': [
                          {
                            'type': 'Feature',
                            'geometry': {'type': 'Polygon', 'coordinates': [coords]},
                            'properties': {},
                          },
                          ...s.mapPlantingPoints.map((p) => {
                                'type': 'Feature',
                                'geometry': {
                                  'type': 'Point',
                                  'coordinates': [p.point.longitude, p.point.latitude],
                                },
                                'properties': {'purpose': 'proposed_planting', 'kind': p.isTree ? 'tree' : 'shrub'},
                              }),
                        ],
                      };
                      _saveExportFile('urbanheat-plan.geojson', const JsonEncoder.withIndent('  ').convert(geojson));
                    },
                    child: Text(s.t('m_geojson')),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.soft, foregroundColor: AppColors.deep2),
                    onPressed: () {
                      s.mode3d = 'ba';
                      s.navigate(2);
                    },
                    child: Text(s.t('m_to3d')),
                  ),
                ],
              ),
              StatusBox(_mapStatus ?? s.t('ms_start')),
            ],
          ),
        ),

        // Heat Island card
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(s.t('heat_title'), style: Theme.of(context).textTheme.titleLarge),
                  Pill(s.t('heat_pill'), variant: 'heat'),
                ],
              ),
              const SizedBox(height: 4),
              Text(s.t('heat_desc'), style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 8),
              Row(
                children: [
                  SizedBox(
                    width: 130,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.t('heat_air'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        TextField(
                          controller: _airCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => _redrawHeat(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.t('heat_opac'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        Slider(
                          value: _heatOpacity,
                          min: 0.2,
                          max: 0.9,
                          onChanged: (v) => setState(() => _heatOpacity = v),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.heat),
                    onPressed: () {
                      setState(() => _heatOn = !_heatOn);
                      if (_heatOn) {
                        _redrawHeat();
                      } else {
                        setState(() => _heatPng = null);
                      }
                    },
                    child: Text(s.t(_heatOn ? 'heat_off' : 'heat_on')),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Checkbox(
                        value: _heatAfter,
                        onChanged: (v) {
                          setState(() => _heatAfter = v ?? false);
                          _redrawHeat();
                        },
                      ),
                      Text(s.t('heat_after'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                height: 12,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF2C7BB6),
                      Color(0xFFABD9E9),
                      Color(0xFFFFFFBF),
                      Color(0xFFFDAE61),
                      Color(0xFFD7191C),
                      Color(0xFF7F0000),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('$airVal°', style: const TextStyle(fontSize: 11.5, color: AppColors.mut)),
                  Flexible(child: Text(s.t('heat_leg'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 11.5, color: AppColors.mut))),
                  Text('${airVal + 24}°+', style: const TextStyle(fontSize: 11.5, color: AppColors.mut)),
                ],
              ),
              StatusBox(s.t('heat_note'), isNote: true),
            ],
          ),
        ),

        // Area metrics card
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.t('met_title'), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 10),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 2.1,
                children: [
                  MetricBox(label: s.t('met_area'), value: polyArea > 0 ? s.fmtArea(polyArea) : '—'),
                  MetricBox(label: s.t('met_green'), value: s.greenPct != null ? '${s.greenPct!.toStringAsFixed(1)}%' : '—'),
                  MetricBox(label: s.t('met_temp'), value: s.currentTempC != null ? '${s.currentTempC!.toStringAsFixed(1)} °C' : '—'),
                  MetricBox(
                      label: s.t('met_pts'),
                      value: s.mapPlantingPoints.isEmpty ? '0' : '${s.mapPlantingPoints.length} / ${s.planTrees + s.planShrubs}'),
                ],
              ),
              const SizedBox(height: 8),
              Text(_weatherStatus ?? s.t('w_init'), style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 8),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.soft, foregroundColor: AppColors.deep2),
                onPressed: () async {
                  if (s.mapPolygon.length < 3) {
                    s.toast(s.t('first_area'));
                    return;
                  }
                  setState(() => _weatherStatus = s.t('w_load'));
                  final c = GeoApiService.centroid(s.mapPolygon);
                  try {
                    final w = await GeoApiService.fetchCurrentWeather(c.latitude, c.longitude);
                    s.currentTempC = w.temp;
                    s.weatherTime = w.time;
                    setState(() => _weatherStatus = s.t('w_ok', [w.time]));
                  } catch (e) {
                    setState(() => _weatherStatus = s.t('w_err', [e.toString()]));
                  }
                },
                child: Text(s.t('met_wbtn')),
              ),
              const SizedBox(height: 6),
              Text(s.t('met_note'), style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),

        // 2. Satellite NDVI
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(s.t('m2_title'), style: Theme.of(context).textTheme.titleLarge),
                  Pill(s.t('m2_pill')),
                ],
              ),
              const SizedBox(height: 4),
              Text(s.t('m2_desc'), style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 8),
              Text(s.t('m2_token'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              TextField(controller: _tokenCtrl, obscureText: true, decoration: InputDecoration(hintText: s.t('m2_tokph'))),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final d = await showDatePicker(
                          context: context,
                          initialDate: DateTime.tryParse(_fromDate) ?? DateTime.now(),
                          firstDate: DateTime(2018),
                          lastDate: DateTime.now(),
                        );
                        if (d != null) setState(() => _fromDate = AppState.dateStr(d));
                      },
                      child: Text('${s.t('m2_from')}: $_fromDate', style: const TextStyle(fontSize: 12)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final d = await showDatePicker(
                          context: context,
                          initialDate: DateTime.tryParse(_toDate) ?? DateTime.now(),
                          firstDate: DateTime(2018),
                          lastDate: DateTime.now(),
                        );
                        if (d != null) setState(() => _toDate = AppState.dateStr(d));
                      },
                      child: Text('${s.t('m2_to')}: $_toDate', style: const TextStyle(fontSize: 12)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton(
                    onPressed: () async {
                      if (s.mapPolygon.length < 3) {
                        s.toast(s.t('first_area'));
                        return;
                      }
                      final tok = _tokenCtrl.text.trim();
                      if (tok.isEmpty) {
                        setState(() => _ndviStatus = s.t('nd_tok'));
                        return;
                      }
                      setState(() => _ndviStatus = s.t('nd_proc'));
                      try {
                        final pct = await GeoApiService.fetchSentinelNdvi(
                          token: tok,
                          polygon: s.mapPolygon,
                          fromDate: _fromDate,
                          toDate: _toDate,
                        );
                        s.greenPct = pct;
                        setState(() => _ndviStatus = s.t('nd_res', [pct.toStringAsFixed(1)]));
                        if (_heatOn) _redrawHeat();
                        s.syncCurrentPlotToServer();
                      } catch (e) {
                        final msg = e.toString().contains('NO_PIXELS') ? s.t('nd_nopix') : s.t('nd_err', [e.toString()]);
                        setState(() => _ndviStatus = msg);
                      }
                    },
                    child: Text(s.t('m2_btn')),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.soft, foregroundColor: AppColors.deep2),
                    onPressed: () {
                      if (s.mapPolygon.length < 3) {
                        s.mapPolygon = [
                          const LatLng(41.3142, 69.2745),
                          const LatLng(41.3142, 69.2782),
                          const LatLng(41.3118, 69.2782),
                          const LatLng(41.3118, 69.2745),
                        ];
                      }
                      final c = GeoApiService.centroid(s.mapPolygon);
                      final n = ((c.latitude * 1000 + c.longitude * 1000).abs() % 18) + 16.4;
                      s.greenPct = n.clamp(12.0, 45.0);
                      s.currentTempC ??= 36.4;
                      setState(() {
                        _ndviStatus = s.t('nd_demo', [s.greenPct!.toStringAsFixed(1)]);
                        _mapStatus = s.t('ms_sel', [s.fmtNum(GeoApiService.polygonAreaMeters(s.mapPolygon))]);
                      });
                      if (_heatOn) _redrawHeat();
                      s.syncCurrentPlotToServer();
                    },
                    child: Text(s.t('m2_demo')),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF2FAF5),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFCDE8D7)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(s.t('met_green'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.mut)),
                        Text(
                          s.greenPct != null ? '${s.greenPct!.toStringAsFixed(1)}%' : '—',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.deep2),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: s.greenPct == null ? 0.0 : (s.greenPct! / 100.0).clamp(0.04, 1.0)),
                        duration: const Duration(milliseconds: 550),
                        curve: Curves.easeOutCubic,
                        builder: (_, v, _) => LinearProgressIndicator(
                          value: v,
                          minHeight: 8,
                          backgroundColor: const Color(0xFFE0ECE4),
                          valueColor: const AlwaysStoppedAnimation(AppColors.leaf),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(_ndviStatus ?? s.t('nd_init'), style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        ),

        // 3. Resident photos
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.t('m3_title'), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 10),
              InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () async {
                  final list = await ImagePicker().pickMultiImage();
                  if (list.isEmpty) return;
                  final bytesList = <Uint8List>[];
                  for (final xf in list) {
                    bytesList.add(await xf.readAsBytes());
                  }
                  setState(() => s.residentPhotos = bytesList);
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFFF6FBF8), Color(0xFFECF6EF)]),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF9FC7B4), width: 1.6),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
                        alignment: Alignment.center,
                        child: const Text('📷', style: TextStyle(fontSize: 21)),
                      ),
                      const SizedBox(height: 8),
                      Text(s.t('m3_dz_title'), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                      const SizedBox(height: 2),
                      Text(s.t('m3_dz_sub'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: AppColors.mut)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                s.residentPhotos.isEmpty ? s.t('ph_init') : s.t('ph_n', [s.residentPhotos.length]),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (s.residentPhotos.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: s.residentPhotos.take(12).map((b) {
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(b, width: 64, height: 64, fit: BoxFit.cover),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.soft, foregroundColor: AppColors.deep2),
                    onPressed: () {
                      if (s.residentPhotos.isEmpty) return;
                      s.navigate(3);
                      s.sendAiPhoto(s.residentPhotos.first);
                    },
                    child: Text(s.t('m3_toai')),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.soft, foregroundColor: AppColors.deep2),
                    onPressed: () {
                      if (s.residentPhotos.isEmpty) return;
                      s.navigate(2);
                      s.setPhoto3D(s.residentPhotos.first);
                    },
                    child: Text(s.t('m3_to3d')),
                  ),
                ],
              ),
            ],
          ),
        ),

        // 4. Greening plan
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.t('p4_title'), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(s.t('p4_scen'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              DropdownButtonFormField<String>(
                initialValue: s.scenario,
                items: [
                  DropdownMenuItem(value: 'econom', child: Text(s.t('sc_e'))),
                  DropdownMenuItem(value: 'standard', child: Text(s.t('sc_s'))),
                  DropdownMenuItem(value: 'max', child: Text(s.t('sc_m'))),
                ],
                onChanged: (v) {
                  if (v == null) return;
                  s.setScenario(v);
                  _treesCtrl.text = '${s.planTrees}';
                  _shrubsCtrl.text = '${s.planShrubs}';
                  setState(() {});
                },
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.t('p4_trees'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        TextField(
                          controller: _treesCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (v) => setState(() => s.planTrees = int.tryParse(v) ?? 0),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.t('p4_shrubs'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        TextField(
                          controller: _shrubsCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (v) => setState(() => s.planShrubs = int.tryParse(v) ?? 0),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.t('p4_tp'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        TextField(
                          controller: _tpCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (v) => setState(() => s.treePrice = int.tryParse(v) ?? 0),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.t('p4_sp'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        TextField(
                          controller: _spCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (v) => setState(() => s.shrubPrice = int.tryParse(v) ?? 0),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: s.includeIrrigation,
                onChanged: (v) => setState(() => s.includeIrrigation = v ?? true),
                title: Text(s.t('p4_irr'), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                controlAffinity: ListTileControlAffinity.leading,
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: s.includeCare,
                onChanged: (v) => setState(() => s.includeCare = v ?? true),
                title: Text(s.t('p4_care'), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                controlAffinity: ListTileControlAffinity.leading,
              ),
              const SizedBox(height: 4),
              Text(s.t('p4_cand'), style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(s.t('p4_cand_txt'), style: Theme.of(context).textTheme.bodySmall),
              StatusBox(s.t('p4_cool')),
            ],
          ),
        ),

        // 5. Budget
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.t('p5_title'), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              ...budgetRows.map((r) => Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFE5EEEA)))),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: Text(s.t(r.key), style: const TextStyle(fontSize: 13.5))),
                        Text('${s.fmtNum(r.cost)} ${s.t('sum')}', style: const TextStyle(fontWeight: FontWeight.w700)),
                      ],
                    ),
                  )),
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppColors.totalBg, borderRadius: BorderRadius.circular(12)),
                child: Text(
                  '${s.fmtNum(budgetTotal)} ${s.t('sum')}',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.totalInk),
                ),
              ),
              const SizedBox(height: 8),
              Text(s.t('p5_note'), style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: () {
                  final lines = [
                    '${s.t('c_item')};${s.t('c_sum')}',
                    ...budgetRows.map((r) => '${s.t(r.key)};${r.cost}'),
                    '${s.t('c_total')};$budgetTotal',
                  ];
                  _saveExportFile('urbanheat-smeta.csv', '\uFEFF${lines.join('\r\n')}');
                },
                child: Text(s.t('p5_csv')),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
