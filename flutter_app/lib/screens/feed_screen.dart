import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../i18n.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common_ui.dart';

class FeedScreen extends StatefulWidget {
  final AppState state;
  const FeedScreen({super.key, required this.state});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final Set<String> _openComments = {};
  final Map<String, TextEditingController> _commentCtrls = {};
  final Map<String, bool> _sendingComment = {};
  final Set<String> _heartBurst = {};
  final Set<String> _repostedByMe = {};

  @override
  void initState() {
    super.initState();
    if (widget.state.feedPosts.isEmpty && !widget.state.feedLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.state.loadFeedPosts();
      });
    }
  }

  @override
  void dispose() {
    for (final c in _commentCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _ctrlFor(String postId) =>
      _commentCtrls.putIfAbsent(postId, () => TextEditingController());

  String _relTime(AppState s, dynamic createdAt) {
    final dt = DateTime.tryParse((createdAt ?? '').toString());
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return s.t('feed_just_now');
    if (diff.inMinutes < 60) return s.t('feed_min_ago', [diff.inMinutes]);
    if (diff.inHours < 24) return s.t('feed_hr_ago', [diff.inHours]);
    return s.t('feed_day_ago', [diff.inDays]);
  }

  void _openComposer({Map<String, dynamic>? quotePost, ImageSource? autoPick}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PostComposerSheet(
        state: widget.state,
        quotePost: quotePost,
        initialPick: autoPick,
      ),
    );
  }

  Future<void> _copyPostLink(Map<String, dynamic> post, {bool isRepost = false}) async {
    final id = (post['id'] ?? '').toString();
    final url = 'https://urbanheatai.vercel.app/#feed${id.isNotEmpty ? '-$id' : ''}';
    await Clipboard.setData(ClipboardData(text: url));
    widget.state.toast(widget.state.t(isRepost ? 'feed_reposted' : 'feed_copied'));
  }

  void _openRepostMenu(Map<String, dynamic> post) {
    final s = widget.state;
    final id = (post['id'] ?? '').toString();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        padding: EdgeInsets.fromLTRB(16, 12, 16, 18 + MediaQuery.of(ctx).padding.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: AppColors.line, borderRadius: BorderRadius.circular(99)),
            ),
            const SizedBox(height: 12),
            ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              leading: const CircleAvatar(
                backgroundColor: AppColors.soft,
                child: Icon(Icons.repeat_rounded, color: AppColors.leaf),
              ),
              title: Text(s.t('feed_repost'), style: const TextStyle(fontWeight: FontWeight.w700)),
              onTap: () async {
                Navigator.pop(ctx);
                if (id.isNotEmpty) {
                  setState(() => _repostedByMe.add(id));
                  await s.repostFeedPost(id);
                }
                await _copyPostLink(post, isRepost: true);
              },
            ),
            ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              leading: const CircleAvatar(
                backgroundColor: AppColors.soft,
                child: Icon(Icons.format_quote_rounded, color: AppColors.deep2),
              ),
              title: Text(s.t('feed_quote'), style: const TextStyle(fontWeight: FontWeight.w700)),
              onTap: () {
                Navigator.pop(ctx);
                _openComposer(quotePost: post);
              },
            ),
            ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              leading: const CircleAvatar(
                backgroundColor: AppColors.soft,
                child: Icon(Icons.link_rounded, color: AppColors.mut),
              ),
              title: Text(s.t('feed_copy_link'), style: const TextStyle(fontWeight: FontWeight.w700)),
              onTap: () {
                Navigator.pop(ctx);
                _copyPostLink(post);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _onDoubleTapPost(Map<String, dynamic> post) {
    final id = (post['id'] ?? '').toString();
    if (id.isEmpty) return;
    if (post['likedByMe'] != true) {
      widget.state.toggleFeedLike(id);
    }
    setState(() => _heartBurst.add(id));
    Future.delayed(const Duration(milliseconds: 650), () {
      if (mounted) setState(() => _heartBurst.remove(id));
    });
  }

  Widget _buildPostImage(String url) {
    if (url.startsWith('data:image')) {
      final comma = url.indexOf(',');
      if (comma != -1) {
        try {
          final bytes = base64Decode(url.substring(comma + 1));
          return Image.memory(
            bytes,
            width: double.infinity,
            height: 240,
            fit: BoxFit.cover,
          );
        } catch (_) {}
      }
    }
    return Image.network(
      url,
      width: double.infinity,
      height: 240,
      fit: BoxFit.cover,
      loadingBuilder: (_, child, progress) {
        if (progress == null) return child;
        return Container(
          height: 240,
          color: AppColors.soft,
          alignment: Alignment.center,
          child: const CircularProgressIndicator(strokeWidth: 2.2, color: AppColors.leaf),
        );
      },
      errorBuilder: (_, _, _) => Container(
        height: 190,
        color: AppColors.soft,
        alignment: Alignment.center,
        child: const Text('🌳', style: TextStyle(fontSize: 42)),
      ),
    );
  }

  ({String body, String? quoteHeader, String? quoteBody}) _splitQuote(String raw) {
    final trimmed = raw.trim();
    if (trimmed.startsWith('❝ ')) {
      final sep = trimmed.indexOf('\n\n');
      final quoteLine = sep >= 0 ? trimmed.substring(2, sep) : trimmed.substring(2);
      final body = sep >= 0 ? trimmed.substring(sep + 2).trim() : '';
      final colonIdx = quoteLine.indexOf(':');
      if (colonIdx > 0) {
        return (
          body: body,
          quoteHeader: quoteLine.substring(0, colonIdx).trim(),
          quoteBody: quoteLine.substring(colonIdx + 1).trim(),
        );
      }
      return (body: body, quoteHeader: null, quoteBody: quoteLine);
    }
    return (body: trimmed, quoteHeader: null, quoteBody: null);
  }

  Widget _miniAvatar(String avatarId) {
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.soft,
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      alignment: Alignment.center,
      child: AvatarBadge(avatarId: avatarId, size: 18),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final posts = s.feedPosts;

    return RefreshIndicator(
      color: AppColors.leaf,
      onRefresh: s.loadFeedPosts,
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          // Threads-style quick composer strip
          Container(
            margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.line),
              boxShadow: const [BoxShadow(color: Color(0x0D0B3D2E), blurRadius: 14, offset: Offset(0, 3))],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    AvatarBadge(avatarId: s.userAvatar, size: 40),
                    const SizedBox(width: 11),
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => _openComposer(),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.userName ?? 'Guest',
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: AppColors.ink),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                s.t('feed_compose_hint'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13, color: AppColors.mut),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: s.t('feed_pick_photo'),
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.soft,
                        foregroundColor: AppColors.deep2,
                      ),
                      onPressed: () => _openComposer(autoPick: ImageSource.gallery),
                      icon: const Icon(Icons.photo_outlined, size: 20),
                    ),
                    const SizedBox(width: 6),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.deep,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                      ),
                      onPressed: () => _openComposer(),
                      child: Text(s.t('feed_share')),
                    ),
                  ],
                ),
              ],
            ),
          ),

          if (s.feedLoading && posts.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator(color: AppColors.leaf)),
            )
          else if (posts.isEmpty)
            Container(
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                children: [
                  const Text('🧵', style: TextStyle(fontSize: 36)),
                  const SizedBox(height: 8),
                  Text(s.t('feed_empty'), style: Theme.of(context).textTheme.bodyMedium),
                ],
              ),
            )
          else
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                children: List.generate(posts.length, (index) {
                  final post = posts[index];
                  final id = (post['id'] ?? '').toString();
                  final authorName = (post['authorName'] ?? 'Guest').toString();
                  final authorAvatar = (post['authorAvatar'] ?? 'sprout').toString();
                  final distIdx = ((post['district'] as num?)?.toInt() ?? 0).clamp(0, districts.length - 1);
                  final imageUrl = (post['imageUrl'] ?? '').toString().trim();
                  final caption = (post['caption'] ?? '').toString();
                  final parsed = _splitQuote(caption);
                  final likesCount = (post['likesCount'] as num?)?.toInt() ?? 0;
                  final repostsCount = (post['repostsCount'] as num?)?.toInt() ?? 0;
                  final liked = post['likedByMe'] == true;
                  final reposted = _repostedByMe.contains(id);
                  final comments = ((post['comments'] as List?) ?? [])
                      .map((e) => Map<String, dynamic>.from(e as Map))
                      .toList();
                  final commentsOpen = _openComments.contains(id);
                  final burst = _heartBurst.contains(id);
                  final hasLine = comments.isNotEmpty || commentsOpen;

                  return Column(
                    children: [
                      if (index > 0) const Divider(height: 1, thickness: 1, color: AppColors.line),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                        child: Column(
                          children: [
                            // Main thread item (avatar + line on left, content on right)
                            IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  SizedBox(
                                    width: 42,
                                    child: Column(
                                      children: [
                                        AvatarBadge(avatarId: authorAvatar, size: 40),
                                        if (hasLine) ...[
                                          const SizedBox(height: 6),
                                          Expanded(
                                            child: Container(
                                              width: 2,
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFD3E2D9),
                                                borderRadius: BorderRadius.circular(99),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 11),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        // Single-line header
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                authorName,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 14.5,
                                                  color: AppColors.ink,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            const Icon(Icons.verified_rounded, size: 15, color: AppColors.leaf),
                                            const SizedBox(width: 5),
                                            Flexible(
                                              child: Text(
                                                '• ${s.tTri(districts[distIdx])}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(fontSize: 12.5, color: AppColors.mut, fontWeight: FontWeight.w600),
                                              ),
                                            ),
                                            const SizedBox(width: 5),
                                            Text(
                                              _relTime(s, post['createdAt']),
                                              style: const TextStyle(fontSize: 12, color: AppColors.mut),
                                            ),
                                            const SizedBox(width: 2),
                                            SizedBox(
                                              width: 28,
                                              height: 28,
                                              child: IconButton(
                                                padding: EdgeInsets.zero,
                                                iconSize: 18,
                                                color: AppColors.mut,
                                                onPressed: () => _openRepostMenu(post),
                                                icon: const Icon(Icons.more_horiz_rounded),
                                              ),
                                            ),
                                          ],
                                        ),

                                        // Post body text
                                        if (parsed.body.isNotEmpty) ...[
                                          const SizedBox(height: 3),
                                          Text(
                                            parsed.body,
                                            style: const TextStyle(
                                              fontSize: 14.5,
                                              color: AppColors.ink,
                                              height: 1.42,
                                            ),
                                          ),
                                        ],

                                        // Optional quote block
                                        if (parsed.quoteBody != null) ...[
                                          const SizedBox(height: 8),
                                          Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.all(10),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF6FAF7),
                                              borderRadius: BorderRadius.circular(14),
                                              border: Border.all(color: AppColors.line),
                                            ),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                if (parsed.quoteHeader != null)
                                                  Text(
                                                    parsed.quoteHeader!,
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      fontWeight: FontWeight.w800,
                                                      color: AppColors.deep2,
                                                    ),
                                                  ),
                                                if (parsed.quoteHeader != null) const SizedBox(height: 3),
                                                Text(
                                                  parsed.quoteBody!,
                                                  maxLines: 3,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: const TextStyle(fontSize: 13, color: AppColors.ink, height: 1.35),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],

                                        // Optional photo with rounded border & double-tap heart
                                        if (imageUrl.isNotEmpty) ...[
                                          const SizedBox(height: 10),
                                          GestureDetector(
                                            onDoubleTap: () => _onDoubleTapPost(post),
                                            child: Stack(
                                              alignment: Alignment.center,
                                              children: [
                                                Container(
                                                  decoration: BoxDecoration(
                                                    borderRadius: BorderRadius.circular(16),
                                                    border: Border.all(color: AppColors.line, width: 1),
                                                  ),
                                                  child: ClipRRect(
                                                    borderRadius: BorderRadius.circular(15),
                                                    child: _buildPostImage(imageUrl),
                                                  ),
                                                ),
                                                AnimatedScale(
                                                  scale: burst ? 1.25 : 0.0,
                                                  duration: const Duration(milliseconds: 220),
                                                  curve: Curves.elasticOut,
                                                  child: AnimatedOpacity(
                                                    opacity: burst ? 0.95 : 0.0,
                                                    duration: const Duration(milliseconds: 180),
                                                    child: const Icon(Icons.favorite_rounded, color: Colors.white, size: 80),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],

                                        const SizedBox(height: 10),

                                        // Threads / X Action bar
                                        Row(
                                          children: [
                                            _ThreadActionBtn(
                                              icon: liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                              color: liked ? const Color(0xFFE53935) : AppColors.mut,
                                              count: likesCount,
                                              scale: liked ? 1.12 : 1.0,
                                              onTap: () => s.toggleFeedLike(id),
                                            ),
                                            const SizedBox(width: 18),
                                            _ThreadActionBtn(
                                              icon: commentsOpen ? Icons.chat_bubble_rounded : Icons.chat_bubble_outline_rounded,
                                              color: commentsOpen ? AppColors.leaf : AppColors.mut,
                                              count: comments.length,
                                              onTap: () {
                                                setState(() {
                                                  if (commentsOpen) {
                                                    _openComments.remove(id);
                                                  } else {
                                                    _openComments.add(id);
                                                  }
                                                });
                                              },
                                            ),
                                            const SizedBox(width: 18),
                                            _ThreadActionBtn(
                                              icon: Icons.repeat_rounded,
                                              color: reposted ? AppColors.leaf : AppColors.mut,
                                              count: repostsCount,
                                              onTap: () => _openRepostMenu(post),
                                            ),
                                            const Spacer(),
                                            InkWell(
                                              borderRadius: BorderRadius.circular(99),
                                              onTap: () => _copyPostLink(post),
                                              child: const Padding(
                                                padding: EdgeInsets.all(6),
                                                child: Icon(Icons.share_outlined, size: 19, color: AppColors.mut),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Collapsed replies preview connected to vertical thread line
                            if (!commentsOpen && comments.isNotEmpty)
                              InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () => setState(() => _openComments.add(id)),
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        width: 42,
                                        child: Center(
                                          child: SizedBox(
                                            width: comments.length > 1 ? 32 : 20,
                                            height: 20,
                                            child: Stack(
                                              children: [
                                                _miniAvatar((comments.first['authorAvatar'] ?? 'sprout').toString()),
                                                if (comments.length > 1)
                                                  Positioned(
                                                    left: 12,
                                                    child: _miniAvatar((comments.last['authorAvatar'] ?? 'leaf').toString()),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 11),
                                      Expanded(
                                        child: Text(
                                          '${s.t('feed_replies_count', [comments.length])} · ${comments.last['authorName'] ?? ''}: ${(comments.last['text'] ?? '').toString()}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 12.5, color: AppColors.mut, fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                            // Expanded inline thread branch
                            if (commentsOpen) ...[
                              ...comments.map((c) {
                                final cAv = (c['authorAvatar'] ?? 'sprout').toString();
                                return IntrinsicHeight(
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      SizedBox(
                                        width: 42,
                                        child: Column(
                                          children: [
                                            Container(width: 2, height: 8, color: const Color(0xFFD3E2D9)),
                                            AvatarBadge(avatarId: cAv, size: 26),
                                            Expanded(
                                              child: Container(width: 2, color: const Color(0xFFD3E2D9)),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 11),
                                      Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.only(top: 8, bottom: 6),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Flexible(
                                                    child: Text(
                                                      (c['authorName'] ?? 'User').toString(),
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        fontWeight: FontWeight.w800,
                                                        fontSize: 13,
                                                        color: AppColors.deep2,
                                                      ),
                                                    ),
                                                  ),
                                                  if (c['createdAt'] != null) ...[
                                                    const SizedBox(width: 6),
                                                    Text(
                                                      _relTime(s, c['createdAt']),
                                                      style: const TextStyle(fontSize: 11.5, color: AppColors.mut),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                (c['text'] ?? '').toString(),
                                                style: const TextStyle(fontSize: 13.5, color: AppColors.ink, height: 1.35),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                              // Inline reply input connected to thread branch
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 42,
                                      child: Column(
                                        children: [
                                          Container(width: 2, height: 6, color: const Color(0xFFD3E2D9)),
                                          AvatarBadge(avatarId: s.userAvatar, size: 28),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 11),
                                    Expanded(
                                      child: TextField(
                                        controller: _ctrlFor(id),
                                        textInputAction: TextInputAction.send,
                                        style: const TextStyle(fontSize: 13.5),
                                        decoration: InputDecoration(
                                          hintText: s.t('feed_comment_ph'),
                                          isDense: true,
                                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                                          filled: true,
                                          fillColor: AppColors.bg.withValues(alpha: 0.6),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(999),
                                            borderSide: const BorderSide(color: AppColors.line),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(999),
                                            borderSide: const BorderSide(color: AppColors.line),
                                          ),
                                        ),
                                        onSubmitted: (_) => _sendComment(id),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    SizedBox(
                                      width: 36,
                                      height: 36,
                                      child: IconButton(
                                        padding: EdgeInsets.zero,
                                        style: IconButton.styleFrom(
                                          backgroundColor: AppColors.leaf,
                                          foregroundColor: Colors.white,
                                        ),
                                        onPressed: _sendingComment[id] == true ? null : () => _sendComment(id),
                                        icon: _sendingComment[id] == true
                                            ? const SizedBox(
                                                width: 15,
                                                height: 15,
                                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                              )
                                            : const Icon(Icons.arrow_upward_rounded, size: 18),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _sendComment(String postId) async {
    final ctrl = _ctrlFor(postId);
    final text = ctrl.text.trim();
    if (text.isEmpty) return;
    setState(() => _sendingComment[postId] = true);
    final ok = await widget.state.addFeedComment(postId, text);
    if (!mounted) return;
    setState(() => _sendingComment[postId] = false);
    if (ok) ctrl.clear();
  }
}

class _ThreadActionBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final int count;
  final double scale;
  final VoidCallback onTap;

  const _ThreadActionBtn({
    required this.icon,
    required this.color,
    required this.count,
    required this.onTap,
    this.scale = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(99),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: scale,
              duration: const Duration(milliseconds: 220),
              curve: Curves.elasticOut,
              child: Icon(icon, color: color, size: 20),
            ),
            if (count > 0) ...[
              const SizedBox(width: 4),
              Text(
                '$count',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: color),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PostComposerSheet extends StatefulWidget {
  final AppState state;
  final Map<String, dynamic>? quotePost;
  final ImageSource? initialPick;
  const _PostComposerSheet({required this.state, this.quotePost, this.initialPick});

  @override
  State<_PostComposerSheet> createState() => _PostComposerSheetState();
}

class _PostComposerSheetState extends State<_PostComposerSheet> {
  final _captionCtrl = TextEditingController();
  final _picker = ImagePicker();
  late int _district;
  Uint8List? _photoBytes;
  bool _publishing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _district = widget.state.userDistrict;
    if (widget.initialPick != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _pick(widget.initialPick!));
    }
  }

  @override
  void dispose() {
    _captionCtrl.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    final f = await _picker.pickImage(source: source, maxWidth: 1200, imageQuality: 85);
    if (f == null) return;
    final bytes = await f.readAsBytes();
    if (mounted) {
      setState(() {
        _photoBytes = bytes;
        _error = null;
      });
    }
  }

  Future<void> _publish() async {
    final s = widget.state;
    var text = _captionCtrl.text.trim();
    if (text.isEmpty) {
      setState(() => _error = s.t('feed_err_caption'));
      return;
    }
    if (widget.quotePost != null) {
      final qAuthor = (widget.quotePost!['authorName'] ?? 'User').toString();
      var qCap = (widget.quotePost!['caption'] ?? '').toString().replaceAll('\n', ' ').trim();
      if (qCap.length > 110) qCap = '${qCap.substring(0, 107)}...';
      text = '❝ $qAuthor: «$qCap»\n\n$text';
    }

    setState(() {
      _publishing = true;
      _error = null;
    });
    final ok = await s.publishFeedPost(
      imageBytes: _photoBytes,
      caption: text,
      district: _district,
    );
    if (!mounted) return;
    setState(() => _publishing = false);
    if (ok) {
      Navigator.of(context).pop();
    } else {
      setState(() => _error = s.t('auth_err_net'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final q = widget.quotePost;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(18, 12, 18, 18 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4.5,
                decoration: BoxDecoration(color: AppColors.line, borderRadius: BorderRadius.circular(99)),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(s.t('feed_share'), style: Theme.of(context).textTheme.titleLarge),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, color: AppColors.mut),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AvatarBadge(avatarId: s.userAvatar, size: 38),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.userName ?? 'Guest', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _captionCtrl,
                        autofocus: widget.initialPick == null,
                        minLines: 3,
                        maxLines: 6,
                        maxLength: 450,
                        decoration: InputDecoration(
                          hintText: s.t('feed_caption_ph'),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (q != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.soft.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.t('feed_quoting', [(q['authorName'] ?? 'User').toString()]),
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.deep2),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      (q['caption'] ?? '').toString(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, color: AppColors.mut),
                    ),
                  ],
                ),
              ),
            ],
            if (_photoBytes != null) ...[
              const SizedBox(height: 10),
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.memory(_photoBytes!, height: 170, width: double.infinity, fit: BoxFit.cover),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: IconButton(
                      style: IconButton.styleFrom(backgroundColor: Colors.black54, foregroundColor: Colors.white),
                      onPressed: () => setState(() => _photoBytes = null),
                      icon: const Icon(Icons.close, size: 18),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                IconButton(
                  tooltip: s.t('cam_btn'),
                  style: IconButton.styleFrom(backgroundColor: AppColors.soft, foregroundColor: AppColors.deep2),
                  onPressed: () => _pick(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined, size: 20),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: s.t('gal_btn'),
                  style: IconButton.styleFrom(backgroundColor: AppColors.soft, foregroundColor: AppColors.deep2),
                  onPressed: () => _pick(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _district,
                    isDense: true,
                    decoration: InputDecoration(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: List.generate(
                      districts.length,
                      (i) => DropdownMenuItem(value: i, child: Text(s.tTri(districts[i]), style: const TextStyle(fontSize: 13))),
                    ),
                    onChanged: _publishing ? null : (v) => setState(() => _district = v ?? 0),
                  ),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: AppColors.dangerInk, fontWeight: FontWeight.w700, fontSize: 13)),
            ],
            const SizedBox(height: 12),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.deep,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                ),
                onPressed: _publishing ? null : _publish,
                child: _publishing
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                      )
                    : Text(s.t('feed_publish'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
