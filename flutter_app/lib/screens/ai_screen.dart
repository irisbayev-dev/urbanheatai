import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../data/catalog.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common_ui.dart';

class AiScreen extends StatefulWidget {
  final AppState state;
  const AiScreen({super.key, required this.state});

  @override
  State<AiScreen> createState() => _AiScreenState();
}

class _AiScreenState extends State<AiScreen> {
  final _textCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  @override
  void dispose() {
    _textCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _pickPhoto({String? forTaskId}) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: Text(widget.state.t('cam_btn')),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: Text(widget.state.t('gal_btn')),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    final xf = await ImagePicker().pickImage(source: source);
    if (xf == null) return;
    final bytes = await xf.readAsBytes();
    if (forTaskId != null) {
      await widget.state.completeTask(forTaskId, bytes);
    } else {
      await widget.state.sendAiPhoto(bytes);
    }
    _scrollToBottom();
  }

  void _openTasksSheet(AppState s) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        maxChildSize: 0.9,
        minChildSize: 0.4,
        expand: false,
        builder: (_, ctrl) => ListView(
          controller: ctrl,
          padding: const EdgeInsets.all(16),
          children: [
            Text(s.t('ai_tasks'), style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(s.t('ai_tasks_desc'), style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 10),
            ...s.tasks.reversed.map((tk) {
              final k = tk['k'] as String;
              final isDone = tk['done'] == true;
              final def = taskDefs[k]!;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: isDone ? const Color(0xFFEEF8EE) : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.t(k), style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text('${s.t('ai_${def.mode}')} · +${def.reward} 💧',
                              style: const TextStyle(fontSize: 12.5, color: AppColors.mut)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (isDone)
                      Pill('✓ ${s.t('done')}')
                    else
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.soft, foregroundColor: AppColors.deep2),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _pickPhoto(forTaskId: tk['id'] as String);
                        },
                        child: Text(s.t('do_task')),
                      ),
                  ],
                ),
              );
            }),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.soft, foregroundColor: AppColors.deep2),
              onPressed: () {
                s.generateTask();
                Navigator.pop(ctx);
                _openTasksSheet(s);
              },
              child: Text(s.t('ai_newtask')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final logs = s.aiChatLog;
    final itemCount = logs.length + (s.aiTyping ? 1 : 0);
    _scrollToBottom();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SegmentedTabs(
                items: [
                  (id: 'insp', label: s.t('ai_insp')),
                  (id: 'bio', label: s.t('ai_bio')),
                  (id: 'adv', label: s.t('ai_adv')),
                ],
                selected: s.aiMode,
                onSelect: s.setAiMode,
              ),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.t('ai_${s.aiMode}'), style: Theme.of(context).textTheme.titleMedium),
                        Text(s.t('ai_${s.aiMode}_d'), maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ActionChip(
                    backgroundColor: AppColors.soft,
                    side: BorderSide.none,
                    label: Text('${s.t('ai_tasks')} (${s.tasks.where((x) => x['done'] != true).length})',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.deep2)),
                    onPressed: () => _openTasksSheet(s),
                  ),
                ],
              ),
              const SizedBox(height: 6),
            ],
          ),
        ),
        Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF6FAF5),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.line),
            ),
            child: ListView.builder(
              controller: _scrollCtrl,
              itemCount: itemCount,
              itemBuilder: (_, i) {
                if (i >= logs.length) {
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: AppColors.line),
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(14),
                          topRight: Radius.circular(14),
                          bottomRight: Radius.circular(14),
                          bottomLeft: Radius.circular(4),
                        ),
                      ),
                      child: const TypingDots(),
                    ),
                  );
                }
                final m = logs[i];
                final me = m.who == 'me';
                return Align(
                  alignment: me ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: me ? AppColors.leaf : Colors.white,
                      border: me ? null : Border.all(color: AppColors.line),
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(14),
                        topRight: const Radius.circular(14),
                        bottomLeft: Radius.circular(me ? 14 : 4),
                        bottomRight: Radius.circular(me ? 4 : 14),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!me)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 3),
                            child: Text(s.t('ai_${m.mode}'),
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.leaf)),
                          ),
                        Text(m.text, style: TextStyle(color: me ? Colors.white : AppColors.ink, fontSize: 14)),
                        if (m.imageBytes != null) ...[
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.memory(m.imageBytes!, width: 180, fit: BoxFit.cover),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        // Sticky chips & input bar fixed right above bottom nav
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _QuickChip(label: s.t('ai_chip1'), onTap: () => _pickPhoto()),
                    const SizedBox(width: 6),
                    _QuickChip(
                      label: s.t('ai_chip2'),
                      onTap: () {
                        s.sendAiText(s.t('ai_chip2').replaceFirst(RegExp(r'^\S+\s'), ''));
                        _scrollToBottom();
                      },
                    ),
                    const SizedBox(width: 6),
                    _QuickChip(
                      label: s.t('ai_chip3'),
                      onTap: () {
                        s.sendAiText(s.t('ai_chip3').replaceFirst(RegExp(r'^\S+\s'), ''));
                        _scrollToBottom();
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.soft,
                      foregroundColor: AppColors.deep2,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    onPressed: () => _pickPhoto(),
                    child: const Text('📷', style: TextStyle(fontSize: 18)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _textCtrl,
                      decoration: InputDecoration(hintText: s.t('ai_ph')),
                      onSubmitted: (v) {
                        s.sendAiText(v);
                        _textCtrl.clear();
                        _scrollToBottom();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () {
                      s.sendAiText(_textCtrl.text);
                      _textCtrl.clear();
                      _scrollToBottom();
                    },
                    child: Text(s.t('send')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _QuickChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.soft,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: const Color(0xFFCCE3D3)),
        ),
        child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.deep2)),
      ),
    );
  }
}
