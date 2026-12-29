import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/errors/api_exception.dart';
import '../data/group_api.dart';

class GroupTournamentSheet extends StatefulWidget {
  const GroupTournamentSheet({
    super.key,
    required this.groupId,
    required this.api,
  });

  final int groupId;
  final GroupApi api;

  @override
  State<GroupTournamentSheet> createState() => _GroupTournamentSheetState();
}

class _GroupTournamentSheetState extends State<GroupTournamentSheet> {
  List<GroupTournament> _tournaments = const [];
  bool _loading = true;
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
      final list = await widget.api.listTournaments(widget.groupId);
      if (!mounted) return;
      setState(() {
        _tournaments = list;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _createTournament() async {
    List<GroupMember> members;
    try {
      members = await widget.api.members(widget.groupId, page: 0);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
      return;
    }
    if (!mounted) return;

    final activeMembers = members.where((m) => !m.invited).toList();
    if (activeMembers.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cần ít nhất 4 thành viên trong nhóm để tạo giải đấu.'),
        ),
      );
      return;
    }

    final titleCtrl = TextEditingController(text: 'Giao lưu cuối tuần');
    final selected = activeMembers.take(8).map((m) => m.id).toSet();
    int rounds = 4;

    final created = await showDialog<bool>(
      context: context,
      builder: (dlgCtx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Text('Tạo giải đấu mini (Round Robin)'),
          content: SizedBox(
            width: 380,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Tên giải đấu',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Text('Số vòng: '),
                      DropdownButton<int>(
                        value: rounds,
                        items: [
                          for (final r in [2, 3, 4, 5, 6])
                            DropdownMenuItem(value: r, child: Text('$r vòng')),
                        ],
                        onChanged: (v) {
                          if (v != null) setDlgState(() => rounds = v);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Chọn thành viên (${selected.length}/16, tối thiểu 4):',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  for (final m in activeMembers)
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(m.name),
                      value: selected.contains(m.id),
                      onChanged: (checked) {
                        setDlgState(() {
                          if (checked == true && selected.length < 16) {
                            selected.add(m.id);
                          } else if (checked == false) {
                            selected.remove(m.id);
                          }
                        });
                      },
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dlgCtx, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: selected.length >= 4
                  ? () => Navigator.pop(dlgCtx, true)
                  : null,
              child: const Text('Chia cặp'),
            ),
          ],
        ),
      ),
    );
    if (created != true || !mounted) return;
    try {
      await widget.api.createTournament(
        widget.groupId,
        title: titleCtrl.text.trim(),
        playerIds: selected.toList(),
        rounds: rounds,
      );
      if (mounted) await _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  Future<void> _enterScore(TournamentMatch match) async {
    final aCtrl = TextEditingController(text: '${match.scoreA ?? 11}');
    final bCtrl = TextEditingController(text: '${match.scoreB ?? 7}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        title: Text('Nhập tỷ số Vòng ${match.roundNo} · Sân ${match.courtNo}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${match.teamAP1Name} + ${match.teamAP2Name}'),
            const SizedBox(height: 6),
            TextField(
              controller: aCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Điểm Đội A'),
            ),
            const SizedBox(height: 10),
            Text('${match.teamBP1Name} + ${match.teamBP2Name}'),
            const SizedBox(height: 6),
            TextField(
              controller: bCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Điểm Đội B'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dlgCtx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dlgCtx, true),
            child: const Text('Lưu tỷ số'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final sa = int.tryParse(aCtrl.text.trim());
    final sb = int.tryParse(bCtrl.text.trim());
    if (sa == null || sb == null) return;
    try {
      await widget.api.recordMatchScore(match.id, scoreA: sa, scoreB: sb);
      if (mounted) await _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      maxChildSize: 0.94,
      builder: (context, scrollCtrl) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                const Icon(Icons.emoji_events_outlined, color: AppColors.primary),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Giải đấu mini trong nhóm',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
                FilledButton.icon(
                  onPressed: _createTournament,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Tạo giải'),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text(_error!))
                    : _tournaments.isEmpty
                        ? const Center(
                            child: Text(
                              'Chưa có giải đấu nào.\nBấm "Tạo giải" để chia cặp đánh đôi Round Robin!',
                              textAlign: TextAlign.center,
                            ),
                          )
                        : ListView.builder(
                            controller: scrollCtrl,
                            padding: const EdgeInsets.all(16),
                            itemCount: _tournaments.length,
                            itemBuilder: (_, idx) => _buildTournament(_tournaments[idx]),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildTournament(GroupTournament t) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              t.title,
              style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            const Text(
              'Bảng xếp hạng',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            for (var i = 0; i < t.standings.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    SizedBox(
                      width: 24,
                      child: Text(
                        '#${i + 1}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Expanded(child: Text(t.standings[i].name)),
                    Text(
                      '${t.standings[i].wins}T-${t.standings[i].losses}B (HS ${t.standings[i].diff >= 0 ? '+${t.standings[i].diff}' : t.standings[i].diff})',
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            const Divider(height: 18),
            const Text(
              'Lịch thi đấu (chạm để nhập tỷ số)',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            for (final m in t.matches)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                onTap: () => _enterScore(m),
                title: Text(
                  'V${m.roundNo} · S${m.courtNo}: ${m.teamAP1Name} & ${m.teamAP2Name} vs ${m.teamBP1Name} & ${m.teamBP2Name}',
                  style: const TextStyle(fontSize: 13),
                ),
                trailing: Text(
                  m.scoreA != null && m.scoreB != null
                      ? '${m.scoreA} - ${m.scoreB}'
                      : 'Nhập điểm',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: m.scoreA != null ? AppColors.primaryDark : AppColors.textSecondary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
