import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/errors/api_exception.dart';
import '../../../shared/widgets/conversation_view.dart';
import '../data/social_api.dart';

class PlayerConnectionSheet extends StatefulWidget {
  const PlayerConnectionSheet({
    super.key,
    required this.peerId,
    required this.api,
  });
  final int peerId;
  final SocialApi api;
  @override
  State<PlayerConnectionSheet> createState() => _PlayerConnectionSheetState();
}

class _PlayerConnectionSheetState extends State<PlayerConnectionSheet> {
  SocialContact? _person;
  bool _loading = true, _busy = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final person = await widget.api.person(widget.peerId);
      if (mounted) setState(() => _person = person);
    } on Exception catch (e) {
      if (mounted) setState(() => _error = _label(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _label(Exception e) =>
      e is ApiException ? e.message : 'Chưa kết nối được. Bạn thử lại nhé.';
  Future<void> _act({bool dismiss = false}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (dismiss) {
        await widget.api.dismiss(widget.peerId);
      } else if (_person!.state == ContactState.incoming) {
        await widget.api.accept(widget.peerId);
      } else {
        await widget.api.request(widget.peerId);
      }
      if (mounted) await _load();
    } on Exception catch (e) {
      if (mounted) setState(() => _error = _label(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final person = _person;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          12,
          24,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: AppColors.borderStrong,
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              if (person != null) ...[
                ConversationAvatar(
                  name: person.name,
                  foreground: AppColors.primaryDark,
                  background: AppColors.primarySoft,
                  radius: 34,
                ),
                const SizedBox(height: 12),
                Text(
                  person.name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  switch (person.state) {
                    ContactState.none =>
                      'Kết bạn để hẹn lịch và nhắn tin riêng.',
                    ContactState.outgoing =>
                      'Đã gửi lời mời. Chờ người chơi chấp nhận nhé.',
                    ContactState.incoming =>
                      'Người chơi này đã gửi lời mời kết bạn cho bạn.',
                    ContactState.friend =>
                      'Hai bạn đã kết nối. Bắt đầu trò chuyện nhé!',
                  },
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 18),
                if (!_loading)
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      if (person.state == ContactState.friend)
                        FilledButton.icon(
                          onPressed:
                              _busy
                                  ? null
                                  : () => Navigator.pop(context, person),
                          icon: const Icon(Icons.chat_bubble_outline_rounded),
                          label: const Text('Nhắn tin'),
                        )
                      else if (person.state == ContactState.outgoing)
                        OutlinedButton(
                          onPressed: _busy ? null : () => _act(dismiss: true),
                          child: const Text('Hủy lời mời'),
                        )
                      else
                        FilledButton.icon(
                          onPressed: _busy ? null : _act,
                          icon: Icon(
                            person.state == ContactState.incoming
                                ? Icons.check_rounded
                                : Icons.person_add_alt_outlined,
                          ),
                          label: Text(
                            person.state == ContactState.incoming
                                ? 'Chấp nhận kết bạn'
                                : 'Gửi lời mời kết bạn',
                          ),
                        ),
                      if (person.state == ContactState.incoming)
                        TextButton(
                          onPressed: _busy ? null : () => _act(dismiss: true),
                          child: const Text('Từ chối'),
                        ),
                    ],
                  ),
              ],
              if (_loading || _busy)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: LinearProgressIndicator(),
                ),
              if (_error != null) ...[
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.error),
                ),
                TextButton(
                  onPressed: _busy ? null : _load,
                  child: const Text('Thử lại'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
