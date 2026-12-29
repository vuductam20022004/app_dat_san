import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/errors/api_exception.dart';
import '../data/community_api.dart';
import 'community_screen.dart';

class BookingGamePanel extends StatefulWidget {
  const BookingGamePanel({super.key, required this.slotId, this.api});

  final int slotId;
  final CommunityApi? api;

  static bool isUpcoming(String date, String start, {DateTime? now}) {
    final event = DateTime.tryParse('${date}T${start}Z');
    final courtTime = (now ?? DateTime.now()).toUtc().add(
      const Duration(hours: 7),
    );
    return event?.isAfter(courtTime) ?? false;
  }

  @override
  State<BookingGamePanel> createState() => _BookingGamePanelState();
}

class _BookingGamePanelState extends State<BookingGamePanel> {
  late final _api = widget.api ?? CommunityApi();
  late Future<CommunityGame?> _game;

  @override
  void initState() {
    super.initState();
    _game = _api.forSlot(widget.slotId);
  }

  Future<void> _create() async {
    final result = await showDialog<CommunityGame>(
      context: context,
      builder: (_) => _CreateGameDialog(api: _api, slotId: widget.slotId),
    );
    if (mounted && result != null) {
      setState(() {
        _game = Future.value(result);
      });
    }
  }

  Future<void> _close(int id) async {
    if (!await confirmCloseGame(context) || !mounted) return;
    setState(() {
      _game = _api.close(id);
    });
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<CommunityGame?>(
    future: _game,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: LinearProgressIndicator(),
        );
      }
      if (snapshot.hasError) {
        return Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() {
              _game = _api.forSlot(widget.slotId);
            }),
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Tải lại thông tin xé vé'),
          ),
        );
      }
      final game = snapshot.data;
      if (game != null) {
        return GameCard(
          game: game,
          busy: false,
          onAction: () => _close(game.id),
        );
      }
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            backgroundColor: AppColors.primarySoft.withValues(alpha: 0.5),
            side: const BorderSide(color: AppColors.primaryLight),
          ),
          onPressed: _create,
          icon: const Icon(Icons.groups_outlined),
          label: const Text('Xé vé · Mở kèo khung giờ này'),
        ),
      );
    },
  );
}

class _CreateGameDialog extends StatefulWidget {
  const _CreateGameDialog({required this.api, required this.slotId});
  final CommunityApi api;
  final int slotId;

  @override
  State<_CreateGameDialog> createState() => _CreateGameDialogState();
}

class _CreateGameDialogState extends State<_CreateGameDialog> {
  final _capacity = TextEditingController(text: '2');
  final _note = TextEditingController();
  final _costPerPlayer = TextEditingController();
  double _minLevel = 2.0;
  double _maxLevel = 5.0;
  bool _splitBill = false;
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _capacity.dispose();
    _note.dispose();
    _costPerPlayer.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final capacity = int.tryParse(_capacity.text.trim());
    if (capacity == null || capacity < 1 || capacity > 20) {
      setState(() => _error = 'Nhập số chỗ từ 1 đến 20');
      return;
    }
    final customCost = int.tryParse(_costPerPlayer.text.trim());
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final hasCustomOptions = _splitBill || _minLevel > 2.0 || _maxLevel < 5.0;
      final game = hasCustomOptions
          ? await widget.api.createWithOptions(
              widget.slotId,
              capacity,
              _note.text.trim(),
              minLevel: double.parse(_minLevel.toStringAsFixed(1)),
              maxLevel: double.parse(_maxLevel.toStringAsFixed(1)),
              splitBillEnabled: _splitBill,
              costPerPlayer: _splitBill && customCost != null && customCost > 0
                  ? customCost
                  : null,
            )
          : await widget.api.create(
              widget.slotId,
              capacity,
              _note.text.trim(),
            );
      if (mounted) Navigator.pop(context, game);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = error is ApiException ? error.message : 'Không mở được kèo';
      });
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Mở kèo Xé vé'),
    content: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 380),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // QUAN TRỌNG: giữ thứ tự 2 TextField (`_capacity` trước, `_note` sau).
            TextField(
              controller: _capacity,
              enabled: !_sending,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Số chỗ dành cho khách',
                prefixIcon: Icon(Icons.people_outline_rounded, size: 20),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _note,
              enabled: !_sending,
              maxLines: 2,
              maxLength: 240,
              decoration: const InputDecoration(
                labelText: 'Ghi chú (tùy chọn)',
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Trình độ DUPR: ${_minLevel.toStringAsFixed(1)} – ${_maxLevel.toStringAsFixed(1)}',
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
            RangeSlider(
              values: RangeValues(_minLevel, _maxLevel),
              min: 2.0,
              max: 5.0,
              divisions: 30,
              onChanged: _sending
                  ? null
                  : (v) => setState(() {
                        _minLevel = v.start;
                        _maxLevel = v.end;
                      }),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Chia đều tiền sân (Split Bill)',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
              ),
              value: _splitBill,
              onChanged: _sending ? null : (v) => setState(() => _splitBill = v),
            ),
            if (_splitBill)
              TextField(
                controller: _costPerPlayer,
                enabled: !_sending,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Tiền mỗi suất (để trống để tự chia đều)',
                  hintText: 'VD: 60000',
                ),
              ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _sending ? null : () => Navigator.pop(context),
        child: const Text('Hủy'),
      ),
      FilledButton(
        onPressed: _sending ? null : _submit,
        child: const Text('Đăng kèo'),
      ),
    ],
  );
}
