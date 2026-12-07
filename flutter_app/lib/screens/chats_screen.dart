import 'package:flutter/material.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common_ui.dart';

class ChatsScreen extends StatefulWidget {
  final AppState state;
  const ChatsScreen({super.key, required this.state});

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  final _msgCtrl = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  int _lastT(Map<String, dynamic> c) {
    final msgs = c['msgs'] as List?;
    if (msgs == null || msgs.isEmpty) return 0;
    return (msgs.last['t'] as num?)?.toInt() ?? 0;
  }

  String _msgText(Map<String, dynamic> m) =>
      m['x'] != null ? widget.state.t(m['x'].toString()) : (m['txt'] ?? '').toString();

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final openId = s.openChatId;
    final currentChat = openId != null ? s.chats[openId] : null;

    if (currentChat != null) {
      final msgs = (currentChat['msgs'] as List).cast<Map<String, dynamic>>();
      final isTyping = s.chatTyping[openId] == true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
      });
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: CardBox(
          child: Column(
            children: [
              Row(
                children: [
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.soft,
                      foregroundColor: AppColors.deep2,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    onPressed: () {
                      s.openChatId = null;
                      s.navigate(6);
                    },
                    child: Text(s.t('ch_back')),
                  ),
                  const SizedBox(width: 8),
                  AvatarBadge(avatarId: (currentChat['av'] ?? 'leaf').toString(), size: 40),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.chatTitle(currentChat),
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
                        Text(
                          isTyping
                              ? s.t('ch_typing')
                              : (currentChat['type'] == 'dm'
                                  ? s.t('ch_dm')
                                  : s.t('ch_members', [s.fmtNum((currentChat['members'] as num?) ?? 0)])),
                          style: TextStyle(fontSize: 12, color: isTyping ? AppColors.leaf : AppColors.mut),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: const Color(0xFFF6FAF5), borderRadius: BorderRadius.circular(14)),
                  child: ListView.builder(
                    controller: _scroll,
                    itemCount: msgs.length + (isTyping ? 1 : 0),
                    itemBuilder: (_, i) {
                      if (i >= msgs.length) {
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
                      final m = msgs[i];
                      final me = m['me'] == 1;
                      final pending = m['pending'] == true;
                      final dt = DateTime.fromMillisecondsSinceEpoch((m['t'] as num).toInt());
                      final tm = '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

                      if (me) {
                        return Align(
                          alignment: Alignment.centerRight,
                          child: Container(
                            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.74),
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [AppColors.deep2, AppColors.leaf],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.only(
                                topLeft: Radius.circular(16),
                                topRight: Radius.circular(16),
                                bottomLeft: Radius.circular(16),
                                bottomRight: Radius.circular(4),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(_msgText(m), style: const TextStyle(color: Colors.white, fontSize: 14)),
                                const SizedBox(height: 3),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      tm,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        color: Colors.white.withValues(alpha: 0.78),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Icon(
                                      pending ? Icons.access_time_rounded : Icons.done_all_rounded,
                                      size: 13,
                                      color: Colors.white.withValues(alpha: 0.85),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      return Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AvatarBadge(avatarId: (m['av'] ?? 'sprout').toString(), size: 28),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Container(
                                  constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.68),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    border: Border.all(color: AppColors.line),
                                    borderRadius: const BorderRadius.only(
                                      topLeft: Radius.circular(16),
                                      topRight: Radius.circular(16),
                                      bottomLeft: Radius.circular(4),
                                      bottomRight: Radius.circular(16),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      if (currentChat['type'] != 'dm' && m['f'] != null)
                                        Padding(
                                          padding: const EdgeInsets.only(bottom: 2),
                                          child: Text(
                                            m['f'].toString(),
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.leaf,
                                            ),
                                          ),
                                        ),
                                      Text(_msgText(m), style: const TextStyle(color: AppColors.ink, fontSize: 14)),
                                      const SizedBox(height: 3),
                                      Align(
                                        alignment: Alignment.bottomRight,
                                        widthFactor: 1,
                                        child: Text(
                                          tm,
                                          style: const TextStyle(fontSize: 10.5, color: AppColors.mut),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgCtrl,
                      decoration: InputDecoration(hintText: s.t('ch_ph')),
                      onSubmitted: (v) {
                        s.sendChatMessage(openId!, v);
                        _msgCtrl.clear();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () {
                      s.sendChatMessage(openId!, _msgCtrl.text);
                      _msgCtrl.clear();
                    },
                    child: Text(s.t('send')),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    final list = s.chats.values.toList()..sort((a, b) => _lastT(b).compareTo(_lastT(a)));
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      children: [
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.t('ch_title'), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(s.t('ch_hint'), style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 10),
              ...list.map((c) {
                final msgs = (c['msgs'] as List).cast<Map<String, dynamic>>();
                final last = msgs.isNotEmpty ? msgs.last : null;
                final preview = last == null
                    ? '—'
                    : '${last['me'] == 1 ? '${s.t('you')}: ' : (last['f'] != null ? '${last['f'].toString().split(' ').first}: ' : '')}${_msgText(last)}';
                final unread = (c['unread'] as num?)?.toInt() ?? 0;
                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => s.openChat(c['id'].toString()),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                    child: Row(
                      children: [
                        AvatarBadge(avatarId: (c['av'] ?? 'leaf').toString(), size: 44),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(s.chatTitle(c), style: const TextStyle(fontWeight: FontWeight.w800)),
                              Text(preview, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: AppColors.mut)),
                            ],
                          ),
                        ),
                        if (unread > 0) Pill('$unread', variant: 'heat'),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }
}
