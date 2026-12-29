import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/errors/api_exception.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/sse_client.dart';
import '../../../shared/widgets/app_state_view.dart';
import '../../../shared/widgets/conversation_view.dart';
import '../../../shared/widgets/responsive_layout.dart';
import '../data/social_api.dart';
import 'direct_chat_screen.dart';

enum SocialSection { messages, friends, incoming, outgoing, search }

class SocialScreen extends StatefulWidget {
  const SocialScreen({
    super.key,
    this.api,
    this.initialSection = SocialSection.messages,
  });
  final SocialApi? api;
  final SocialSection initialSection;
  @override
  State<SocialScreen> createState() => _SocialScreenState();
}

class _SocialScreenState extends State<SocialScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final _api = widget.api ?? SocialApi();
  late SocialSection _section = widget.initialSection;
  late final _tabs = TabController(
    length: SocialSection.values.length,
    vsync: this,
    initialIndex: _section.index,
  );
  final _search = TextEditingController();
  final _people = <SocialContact>[];
  final _conversations = <int, SocialConversation>{};
  final _busy = <int>{};
  Timer? _debounce, _timer;
  SseSubscription? _realtime;
  String _query = '';
  bool _loading = false, _more = false;
  int _page = 0, _revision = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load(reset: true);
    _connect();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _debounce?.cancel();
    _timer?.cancel();
    _realtime?.cancel();
    _search.dispose();
    _tabs.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _connect();
      _sync();
    } else {
      _timer?.cancel();
      _realtime?.cancel();
      _realtime = null;
    }
  }

  void _connect() {
    _timer?.cancel();
    _realtime?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _sync());
    _realtime = SseClient.connect(
      path: ApiEndpoints.realtimeDirectChat,
      requireAuth: true,
      onEvent: (event) {
        if (event.event == 'direct_message' ||
            event.event == 'friendship_updated') {
          _sync();
        }
      },
    );
  }

  void _sync() {
    if (!mounted ||
        _section == SocialSection.search ||
        !(ModalRoute.of(context)?.isCurrent ?? false)) {
      return;
    }
    unawaited(_load(reset: true, silent: true));
  }

  ContactState get _state => switch (_section) {
    SocialSection.incoming => ContactState.incoming,
    SocialSection.outgoing => ContactState.outgoing,
    SocialSection.search => ContactState.none,
    _ => ContactState.friend,
  };
  Future<void> _load({bool reset = false, bool silent = false}) async {
    if (_loading && (!reset || silent)) return;
    final revision = ++_revision;
    final section = _section;
    final page = reset ? 0 : _page;
    final searching = section == SocialSection.search;
    setState(() {
      if (reset && !silent) {
        _people.clear();
        _conversations.clear();
        _more = false;
      }
      _error = null;
      _loading = !searching || _query.length >= 2;
    });
    if (!_loading) return;
    try {
      final inbox =
          section == SocialSection.messages
              ? await _api.conversations(page: page)
              : null;
      final batch =
          inbox?.map((item) => item.contact).toList() ??
          (searching
              ? await _api.search(_query, page)
              : await _api.contacts(_state, page));
      if (!mounted || revision != _revision) return;
      setState(() {
        if (reset) {
          _people.clear();
          _conversations.clear();
        }
        final ids = _people.map((p) => p.id).toSet();
        _people.addAll(batch.where((person) => ids.add(person.id)));
        if (inbox != null) {
          for (final item in inbox) {
            _conversations[item.contact.id] = item;
          }
        }
        _page = page + 1;
        _more = batch.length == SocialApi.contactPageSize;
        _loading = false;
      });
    } on Exception catch (error) {
      if (!mounted || revision != _revision) return;
      setState(() {
        _loading = false;
        _error = _label(error, 'Không tải được danh sách.');
      });
    }
  }

  void _select(SocialSection section) {
    if (_section == section) return;
    _debounce?.cancel();
    setState(() => _section = section);
    _tabs.animateTo(section.index);
    _load(reset: true);
  }

  void _searchChanged(String value) {
    _debounce?.cancel();
    ++_revision;
    setState(() {
      _query = value.trim();
      _people.clear();
      _loading = false;
      _error = null;
      _more = false;
    });
    if (_query.length >= 2) {
      _debounce = Timer(
        const Duration(milliseconds: 350),
        () => _load(reset: true),
      );
    }
  }

  void _submitSearch() {
    _debounce?.cancel();
    FocusScope.of(context).unfocus();
    _query = _search.text.trim();
    _load(reset: true);
  }

  Future<void> _update(SocialContact contact, {bool dismiss = false}) async {
    if (_busy.contains(contact.id)) return;
    setState(() => _busy.add(contact.id));
    try {
      if (dismiss) {
        await _api.dismiss(contact.id);
      } else if (contact.state == ContactState.incoming) {
        await _api.accept(contact.id);
      } else {
        await _api.request(contact.id);
      }
      if (mounted) await _load(reset: true);
    } on Exception catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_label(error, 'Không cập nhật được lời mời.')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy.remove(contact.id));
    }
  }

  Future<void> _openChat(SocialContact person) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => DirectChatScreen(contact: person, api: _api),
      ),
    );
    if (mounted) await _load(reset: true);
  }

  String _label(Exception error, String fallback) =>
      error is ApiException ? error.message : fallback;
  String _preview(SocialContact person) {
    final thread = _conversations[person.id];
    if (thread != null) {
      return '${thread.lastMine ? 'Bạn: ' : ''}${thread.lastMessage}';
    }
    return switch (person.state) {
      ContactState.friend => 'Nhắn tin riêng',
      ContactState.incoming => 'Lời mời kết bạn',
      ContactState.outgoing => 'Đã gửi lời mời',
      ContactState.none => 'Người chơi trong cộng đồng',
    };
  }

  String _time(DateTime sent) {
    final local = sent.toLocal();
    return DateUtils.isSameDay(local, DateTime.now())
        ? DateFormat('HH:mm').format(local)
        : DateFormat('dd/MM').format(local);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Bạn bè và tin nhắn'),
      actions: [
        IconButton(
          tooltip: 'Tìm người chơi',
          onPressed: () => _select(SocialSection.search),
          icon: const Icon(Icons.person_add_alt_outlined),
        ),
      ],
      bottom: TabBar(
        controller: _tabs,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white70,
        indicatorColor: AppColors.pickleLime,
        tabs: const [
          Tab(text: 'Tin nhắn'),
          Tab(text: 'Bạn bè'),
          Tab(text: 'Lời mời'),
          Tab(text: 'Đã gửi'),
          Tab(text: 'Tìm bạn'),
        ],
        onTap: (index) => _select(SocialSection.values[index]),
      ),
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: RefreshIndicator(
          onRefresh: () => _load(reset: true),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      switch (_section) {
                        SocialSection.messages =>
                          'Một lời chào, thêm một bạn chơi',
                        SocialSection.friends => 'Bạn chơi của bạn',
                        SocialSection.incoming => 'Lời mời đang chờ bạn',
                        SocialSection.outgoing => 'Những kết nối đang chờ',
                        SocialSection.search => 'Tìm người chơi cùng sở thích',
                      },
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 19,
                        color: AppColors.primaryDeep,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Kết bạn trước khi trò chuyện riêng. Cùng hẹn lịch và giữ liên lạc sau mỗi buổi chơi.',
                      style: TextStyle(
                        color: AppColors.primaryDark,
                        height: 1.45,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (_section == SocialSection.search) ...[
                TextField(
                  controller: _search,
                  maxLength: 100,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    labelText: 'Tên người chơi',
                    hintText: 'Tên có hoặc không dấu, ít nhất 2 ký tự',
                    counterText: '',
                    prefixIcon: const Icon(Icons.person_search_outlined),
                    suffixIcon: IconButton(
                      tooltip: 'Tìm kiếm',
                      onPressed: _submitSearch,
                      icon: const Icon(Icons.search_rounded),
                    ),
                  ),
                  onChanged: _searchChanged,
                  onSubmitted: (_) => _submitSearch(),
                ),
                const SizedBox(height: 14),
                if (_query.length < 2)
                  const Text(
                    'Nhập tên để tìm bạn mới trong cộng đồng.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
              ],
              for (final person in _people)
                Padding(
                  key: ValueKey(person.id),
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SurfaceCard(
                    padding: const EdgeInsets.all(14),
                    onTap:
                        person.state == ContactState.friend
                            ? () => _openChat(person)
                            : null,
                    child: Row(
                      children: [
                        ConversationAvatar(
                          name: person.name,
                          radius: 24,
                          foreground: AppColors.primaryDark,
                          background: AppColors.primarySoft,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                person.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _preview(person),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        if (_conversations[person.id] case final thread?)
                          Column(
                            children: [
                              Text(
                                _time(thread.lastSentAt),
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              _actions(person),
                            ],
                          )
                        else
                          _actions(person),
                      ],
                    ),
                  ),
                ),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null)
                AppErrorView(
                  compact: true,
                  message: _error!,
                  onRetry: () => _load(reset: true),
                )
              else if (_people.isEmpty &&
                  (_section != SocialSection.search || _query.length >= 2)) ...[
                AppEmptyView(
                  compact: true,
                  icon:
                      _section == SocialSection.messages
                          ? Icons.forum_outlined
                          : Icons.people_outline_rounded,
                  message: switch (_section) {
                    SocialSection.messages =>
                      'Chưa có cuộc trò chuyện. Mở Bạn bè để bắt đầu.',
                    SocialSection.friends =>
                      'Chưa có bạn bè. Mở Tìm bạn để gửi lời mời.',
                    SocialSection.incoming => 'Chưa có lời mời kết bạn.',
                    SocialSection.outgoing => 'Chưa có lời mời đang chờ.',
                    SocialSection.search =>
                      'Không tìm thấy người chơi phù hợp.',
                  },
                ),
                if (_section == SocialSection.messages ||
                    _section == SocialSection.friends)
                  Center(
                    child: TextButton.icon(
                      onPressed: () => _select(SocialSection.search),
                      icon: const Icon(Icons.person_add_alt_outlined),
                      label: const Text('Tìm bạn mới'),
                    ),
                  ),
              ] else if (_more)
                Center(
                  child: TextButton(
                    onPressed: _load,
                    child: const Text('Xem thêm'),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
  Widget _actions(SocialContact person) {
    final busy = _busy.contains(person.id);
    return switch (person.state) {
      ContactState.none => IconButton.filledTonal(
        tooltip: 'Gửi lời mời',
        onPressed: busy ? null : () => _update(person),
        icon: const Icon(Icons.person_add_alt_1_outlined),
      ),
      ContactState.friend => IconButton.filledTonal(
        tooltip: 'Nhắn tin',
        onPressed: () => _openChat(person),
        icon: const Icon(Icons.chat_bubble_outline_rounded),
      ),
      ContactState.incoming => Wrap(
        spacing: 2,
        children: [
          IconButton.filledTonal(
            tooltip: 'Chấp nhận',
            onPressed: busy ? null : () => _update(person),
            icon: const Icon(Icons.check_rounded),
          ),
          IconButton(
            tooltip: 'Từ chối',
            onPressed: busy ? null : () => _update(person, dismiss: true),
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
      ContactState.outgoing => IconButton(
        tooltip: 'Hủy lời mời',
        onPressed: busy ? null : () => _update(person, dismiss: true),
        icon: const Icon(Icons.close_rounded),
      ),
    };
  }
}
