import 'package:flutter/material.dart';
import '../data/catalog.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common_ui.dart';

class ShopScreen extends StatefulWidget {
  final AppState state;
  const ShopScreen({super.key, required this.state});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  String _mode = 'merch';
  String _recKindId = recycleKinds.first.id;
  final _kgCtrl = TextEditingController(text: '2');
  int _pointIdx = 0;

  @override
  void dispose() {
    _kgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final se = AppState.seasonOf();
    final seas = seasonMerch[se] ?? const [];

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        SegmentedTabs(
          items: [
            (id: 'merch', label: s.t('sh_merch')),
            (id: 'recycle', label: s.t('sh_rec')),
            (id: 'orders', label: s.t('sh_orders')),
          ],
          selected: _mode,
          onSelect: (m) => setState(() => _mode = m),
        ),
        if (_mode == 'merch') ...[
          CardBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(s.t('sh_season', [s.t('se_$se')]), style: Theme.of(context).textTheme.titleLarge),
                    Pill(s.t('sh_left', [AppState.seasonDaysLeft()]), variant: 'gold'),
                  ],
                ),
                const SizedBox(height: 10),
                _merchGrid(s, seas, seasonal: true),
              ],
            ),
          ),
          CardBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.t('sh_all'), style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 10),
                _merchGrid(s, coreMerch, seasonal: false),
              ],
            ),
          ),
        ] else if (_mode == 'recycle') ...[
          CardBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.t('sh_rec'), style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(s.t('sh_rec_desc'), style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 10),
                Text(s.t('sh_type'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                DropdownButtonFormField<String>(
                  initialValue: _recKindId,
                  items: recycleKinds
                      .map((r) => DropdownMenuItem(value: r.id, child: Text('${s.t(r.key)} — ${s.t('sh_rate', [r.rate])}')))
                      .toList(),
                  onChanged: (v) => setState(() => _recKindId = v ?? recycleKinds.first.id),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    SizedBox(
                      width: 110,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.t('sh_kg'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          TextField(controller: _kgCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.t('sh_point'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          DropdownButtonFormField<int>(
                            initialValue: _pointIdx,
                            isExpanded: true,
                            items: List.generate(
                              dropOffPoints.length,
                              (i) => DropdownMenuItem(value: i, child: Text(s.tTri(dropOffPoints[i]), overflow: TextOverflow.ellipsis)),
                            ),
                            onChanged: (v) => setState(() => _pointIdx = v ?? 0),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () {
                    final rk = recycleKinds.firstWhere((r) => r.id == _recKindId);
                    final kg = (double.tryParse(_kgCtrl.text.replaceAll(',', '.')) ?? 1.0).clamp(0.5, 200.0);
                    final code = s.createRecycleRequest(rk, kg, _pointIdx);
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(s.t('sh_rec')),
                        content: Text(s.t('sh_req', [code])),
                        actions: [
                          TextButton(
                            onPressed: () {
                              Navigator.pop(ctx);
                              setState(() => _mode = 'orders');
                            },
                            child: Text(s.t('close')),
                          ),
                        ],
                      ),
                    );
                  },
                  child: Text(s.t('sh_send')),
                ),
              ],
            ),
          ),
          CardBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('♻', style: TextStyle(fontSize: 20)),
                const SizedBox(height: 6),
                ...recycleKinds.map((r) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Expanded(child: Text(s.t(r.key), style: const TextStyle(fontWeight: FontWeight.w600))),
                          Pill(s.t('sh_rate', [r.rate]), variant: 'blue'),
                        ],
                      ),
                    )),
              ],
            ),
          ),
        ] else ...[
          CardBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.t('sh_orders'), style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                if (s.orders.isEmpty && s.recRequests.isEmpty)
                  Text(s.t('sh_noorders'), style: Theme.of(context).textTheme.bodySmall)
                else ...[
                  ...s.orders.map((o) {
                    final dt = DateTime.fromMillisecondsSinceEpoch((o['t'] as num).toInt());
                    return Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.line))),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.soft),
                            alignment: Alignment.center,
                            child: Text((o['e'] ?? '🎁').toString(), style: const TextStyle(fontSize: 20)),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(s.tTri(o['n']), style: const TextStyle(fontWeight: FontWeight.w800)),
                                Text(AppState.dateStr(dt), style: const TextStyle(fontSize: 12.5, color: AppColors.mut)),
                              ],
                            ),
                          ),
                          Pill((o['c'] ?? '').toString(), variant: 'gold'),
                        ],
                      ),
                    );
                  }),
                  ...List.generate(s.recRequests.length, (i) {
                    final r = s.recRequests[i];
                    final rk = recycleKinds.firstWhere((x) => x.id == r['id']);
                    final ok = r['ok'] == true;
                    final kg = (r['kg'] as num).toDouble();
                    final ptIdx = (r['p'] as num).toInt();
                    return Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.line))),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFDCF0FB)),
                                alignment: Alignment.center,
                                child: const Text('♻', style: TextStyle(fontSize: 20)),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('${s.t(rk.key)} · $kg ${s.lang == 'ru' ? 'кг' : 'kg'}',
                                        style: const TextStyle(fontWeight: FontWeight.w800)),
                                    Text(
                                      '${s.tTri(dropOffPoints[ptIdx])} · ${ok ? s.t('sh_okd') : s.t('sh_pend')}',
                                      style: const TextStyle(fontSize: 12.5, color: AppColors.mut),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Pill((r['c'] ?? '').toString(), variant: 'gold'),
                              if (ok)
                                Pill('+${(kg * rk.rate).round()} 💧', variant: 'blue')
                              else
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.soft,
                                    foregroundColor: AppColors.deep2,
                                    minimumSize: const Size(0, 36),
                                  ),
                                  onPressed: () => s.confirmRecycle(i),
                                  child: Text(s.t('sh_conf')),
                                ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _merchGrid(AppState s, List<MerchItem> items, {required bool seasonal}) {
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += 2) {
      final left = items[i];
      final right = i + 1 < items.length ? items[i + 1] : null;
      rows.add(
        Padding(
          padding: EdgeInsets.only(bottom: i + 2 < items.length ? 10 : 0),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _UzumMerchCard(state: s, item: left, seasonal: seasonal)),
                const SizedBox(width: 10),
                Expanded(
                  child: right != null
                      ? _UzumMerchCard(state: s, item: right, seasonal: seasonal)
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

class _UzumMerchCard extends StatefulWidget {
  final AppState state;
  final MerchItem item;
  final bool seasonal;
  const _UzumMerchCard({required this.state, required this.item, required this.seasonal});

  @override
  State<_UzumMerchCard> createState() => _UzumMerchCardState();
}

class _UzumMerchCardState extends State<_UzumMerchCard> {
  int _variantIdx = 0;
  int _pageIdx = 0;
  late final PageController _pageCtrl;

  @override
  void initState() {
    super.initState();
    _pageCtrl = PageController();
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  Color _parseHex(String hex) {
    final clean = hex.replaceAll('#', '');
    final val = int.tryParse(clean.length == 6 ? 'FF$clean' : clean, radix: 16);
    return Color(val ?? 0xFF1F8A4C);
  }

  Widget _buildImage(String src, String emoji) {
    if (src.startsWith('merch/')) {
      return Image.asset(
        'assets/$src',
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Center(child: Text(emoji, style: const TextStyle(fontSize: 36))),
      );
    }
    return Image.network(
      src,
      fit: BoxFit.cover,
      loadingBuilder: (_, child, progress) {
        if (progress == null) return child;
        return Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.leaf.withValues(alpha: 0.6),
            ),
          ),
        );
      },
      errorBuilder: (_, _, _) => Center(child: Text(emoji, style: const TextStyle(fontSize: 36))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final p = widget.item;
    final variants = p.variants;
    final activeVar = variants.isNotEmpty ? variants[_variantIdx.clamp(0, variants.length - 1)] : null;
    final images = activeVar != null && activeVar.images.isNotEmpty ? activeVar.images : [p.imageUrl];
    final owned = activeVar != null && s.isMerchVariantOwned(p.id, activeVar.hex);
    final canBuy = !owned && s.drops >= p.price;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
        boxShadow: const [BoxShadow(color: Color(0x0D0B3D2E), blurRadius: 12, offset: Offset(0, 3))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Uzum-style swipeable image gallery with dots & price/status badges
          SizedBox(
            height: 152,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: widget.seasonal
                          ? const [Color(0xFFDFF1FF), Color(0xFFEEF7FF)]
                          : const [Color(0xFFE7F3E9), Color(0xFFD4ECD9)],
                    ),
                  ),
                  child: PageView.builder(
                    controller: _pageCtrl,
                    itemCount: images.length,
                    onPageChanged: (idx) => setState(() => _pageIdx = idx),
                    itemBuilder: (_, idx) => _buildImage(images[idx], p.emoji),
                  ),
                ),
                // Top-left status badge
                Positioned(
                  top: 7,
                  left: 7,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0B3D2E).withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      s.tTri(p.badge),
                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Color(0xFF9BD35A)),
                    ),
                  ),
                ),
                // Top-right drop price pill
                Positioned(
                  top: 7,
                  right: 7,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(99),
                      boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 6)],
                    ),
                    child: Text(
                      '💧 ${p.price}',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.deep),
                    ),
                  ),
                ),
                // Bottom-center slide indicator dots
                if (images.length > 1)
                  Positioned(
                    bottom: 7,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.34),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(images.length, (i) {
                            final on = i == _pageIdx;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              width: on ? 13 : 5,
                              height: 5,
                              decoration: BoxDecoration(
                                color: on ? Colors.white : Colors.white.withValues(alpha: 0.55),
                                borderRadius: BorderRadius.circular(99),
                              ),
                            );
                          }),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Card body
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Color swatches
                  if (variants.isNotEmpty) ...[
                    Row(
                      children: [
                        ...List.generate(variants.length, (i) {
                          final v = variants[i];
                          final sel = i == _variantIdx;
                          return GestureDetector(
                            onTap: () {
                              if (_variantIdx == i) return;
                              setState(() {
                                _variantIdx = i;
                                _pageIdx = 0;
                              });
                              if (_pageCtrl.hasClients) {
                                _pageCtrl.jumpToPage(0);
                              }
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              margin: const EdgeInsets.only(right: 6),
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: sel ? AppColors.leaf : AppColors.line,
                                  width: sel ? 2 : 1,
                                ),
                              ),
                              child: Container(
                                width: 14,
                                height: 14,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _parseHex(v.hex),
                                  border: Border.all(color: Colors.black.withValues(alpha: 0.14), width: 0.8),
                                ),
                              ),
                            ),
                          );
                        }),
                        const SizedBox(width: 2),
                        Expanded(
                          child: Text(
                            s.tTri(activeVar!.colorName),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.mut),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                  ],
                  Text(
                    s.tTri(p.name),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.8, height: 1.25, color: AppColors.ink),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    s.tTri(p.mat),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: AppColors.mut, height: 1.25),
                  ),
                  const Spacer(),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        backgroundColor: owned ? AppColors.soft : AppColors.leaf,
                        foregroundColor: owned ? AppColors.deep2 : Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                        textStyle: const TextStyle(fontSize: 11.8, fontWeight: FontWeight.w800),
                      ),
                      onPressed: canBuy
                          ? () {
                              final code = s.redeemMerch(p, variant: activeVar);
                              if (code != null) {
                                showDialog(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: Text(s.t('sh_buy')),
                                    content: Text(s.t('sh_ok', [code])),
                                    actions: [
                                      TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.t('close'))),
                                    ],
                                  ),
                                );
                              }
                            }
                          : (owned ? () {} : null),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(owned ? s.t('sh_bought') : s.t('sh_buy_drops', [p.price])),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
