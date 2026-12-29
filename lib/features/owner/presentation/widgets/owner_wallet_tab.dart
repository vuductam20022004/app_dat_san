import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/errors/api_exception.dart';
import '../../data/owner_repository.dart';

/// Tab Ví & Đối soát 2 ngày dành cho Chủ sân:
/// - 3 thẻ KPI: Sàn đang tạm giữ (Escrow), Chờ kỳ back 2 ngày, Đã nhận về TK
/// - Khai báo / cập nhật Tài khoản ngân hàng nhận tiền (VietQR)
/// - Lịch sử các đợt back tiền định kỳ 2 ngày & Sao kê từng đơn (Gross - 5% Phí sàn = Thực nhận)
class OwnerWalletTab extends StatefulWidget {
  const OwnerWalletTab({super.key, required this.repository});

  final OwnerRepository repository;

  @override
  State<OwnerWalletTab> createState() => _OwnerWalletTabState();
}

class _OwnerWalletTabState extends State<OwnerWalletTab> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _wallet = const {};
  List<Map<String, dynamic>> _escrows = const [];
  List<Map<String, dynamic>> _payouts = const [];
  List<Map<String, dynamic>> _ledger = const [];
  int _subTab = 0; // 0: Đợt back tiền, 1: Chi tiết Escrow từng đơn, 2: Sổ cái Ledger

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
      final results = await Future.wait([
        widget.repository.fetchWallet(),
        widget.repository.fetchPayouts(),
        widget.repository.fetchEscrows(),
        widget.repository.fetchLedger(),
      ]);
      if (!mounted) return;
      setState(() {
        _wallet = results[0] as Map<String, dynamic>;
        _payouts = results[1] as List<Map<String, dynamic>>;
        _escrows = results[2] as List<Map<String, dynamic>>;
        _ledger = results[3] as List<Map<String, dynamic>>;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Không tải được dữ liệu Ví & Đối soát.';
          _loading = false;
        });
      }
    }
  }

  String _vnd(dynamic raw) {
    final v = (raw as num?)?.toInt() ?? 0;
    final neg = v < 0;
    final digits = v.abs().toString();
    final buf = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buf.write('.');
      buf.write(digits[i]);
    }
    return '${neg ? "-" : ""}$buf\u0111';
  }

  Future<void> _openBankDialog() async {
    final existing = _wallet['bankAccount'] is Map
        ? Map<String, dynamic>.from(_wallet['bankAccount'] as Map)
        : <String, dynamic>{};
    final bankCtrl = TextEditingController(text: (existing['bankCode'] ?? 'MB').toString());
    final accCtrl = TextEditingController(text: (existing['accountNo'] ?? '').toString());
    final nameCtrl = TextEditingController(text: (existing['accountName'] ?? '').toString());
    final branchCtrl = TextEditingController(text: (existing['branch'] ?? '').toString());

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tài khoản ngân hàng nhận tiền'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: bankCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Mã ngân hàng (VD: MB, VCB, TCB, ACB, BIDV)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: accCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Số tài khoản',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tên chủ tài khoản (không dấu)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: branchCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Chi nhánh (tùy chọn)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
          FilledButton(
            onPressed: () async {
              try {
                await widget.repository.saveBankAccount(
                  bankCode: bankCtrl.text,
                  accountNo: accCtrl.text,
                  accountName: nameCtrl.text,
                  branch: branchCtrl.text,
                );
                if (ctx.mounted) Navigator.pop(ctx, true);
              } on ApiException catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.message)));
                }
              }
            },
            child: const Text('Lưu tài khoản'),
          ),
        ],
      ),
    );
    bankCtrl.dispose();
    accCtrl.dispose();
    nameCtrl.dispose();
    branchCtrl.dispose();
    if (saved == true) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 12),
            FilledButton(onPressed: _load, child: const Text('Thử lại')),
          ],
        ),
      );
    }

    final bank = _wallet['bankAccount'] is Map
        ? Map<String, dynamic>.from(_wallet['bankAccount'] as Map)
        : null;
    final cycleDays = (_wallet['settlementCycleDays'] as num?)?.toInt() ?? 2;
    final commPct = (((_wallet['commissionRate'] as num?)?.toDouble() ?? 0.05) * 100).toStringAsFixed(0);
    final pendingEscrow = _wallet['pendingEscrowBalance'];
    final waitingBack = ((_wallet['availableBalance'] as num?)?.toInt() ?? 0) +
        ((_wallet['lockedPayoutBalance'] as num?)?.toInt() ?? 0);
    final totalWithdrawn = _wallet['totalWithdrawn'];
    final totalCommission = _wallet['totalCommissionPaid'];

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF10B981)),
            ),
            child: Row(
              children: [
                const Icon(Icons.schedule_send_rounded, color: Color(0xFF047857), size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Chu kỳ đối soát & Back tiền tự động mỗi $cycleDays ngày (Phí sàn $commPct%)',
                        style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF065F46)),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Tiền đơn thanh toán MoMo/VietQR được Sàn SportGo tạm giữ an toàn và tự động chốt back về tài khoản ngân hàng của bạn định kỳ 2 ngày/lần.',
                        style: TextStyle(fontSize: 12.5, color: Color(0xFF064E3B)),
                      ),
                    ],
                  ),
                ),
                IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _kpiCard('Sàn đang tạm giữ (Escrow)', _vnd(pendingEscrow), const Color(0xFFD97706)),
              _kpiCard('Chờ back kỳ $cycleDays ngày tới', _vnd(waitingBack), const Color(0xFF1D4ED8)),
              _kpiCard('Tổng đã nhận về TK', _vnd(totalWithdrawn), const Color(0xFF059669)),
              _kpiCard('Tổng phí sàn ($commPct%)', _vnd(totalCommission), const Color(0xFF475569)),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: bank == null ? Colors.orange : const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.account_balance_rounded,
                  color: bank == null ? Colors.orange : AppColors.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: bank == null
                      ? const Text(
                          'Chưa liên kết tài khoản ngân hàng! Vui lòng cập nhật để Sàn tự động back tiền vào kỳ đối soát 2 ngày.',
                          style: TextStyle(color: Color(0xFFB45309), fontWeight: FontWeight.w600),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'TK nhận tiền: ${bank['bankCode']} — ${bank['accountNo']}',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                            ),
                            Text(
                              'Chủ TK: ${bank['accountName']}${(bank['branch'] ?? '').toString().isNotEmpty ? " · ${bank['branch']}" : ""}',
                              style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
                            ),
                          ],
                        ),
                ),
                FilledButton.tonal(
                  onPressed: _openBankDialog,
                  child: Text(bank == null ? 'Thêm TK ngân hàng' : 'Cập nhật TK'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SegmentedButton<int>(
            segments: [
              ButtonSegment(value: 0, label: Text('Đợt back tiền (${_payouts.length})')),
              ButtonSegment(value: 1, label: Text('Escrow từng đơn (${_escrows.length})')),
              ButtonSegment(value: 2, label: Text('Sổ cái Ledger (${_ledger.length})')),
            ],
            selected: {_subTab},
            onSelectionChanged: (s) => setState(() => _subTab = s.first),
          ),
          const SizedBox(height: 14),
          if (_subTab == 0) _buildPayoutList(),
          if (_subTab == 1) _buildEscrowList(),
          if (_subTab == 2) _buildLedgerList(),
        ],
      ),
    );
  }

  Widget _kpiCard(String label, String value, Color accent) {
    return Container(
      width: 240,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: accent)),
        ],
      ),
    );
  }

  Widget _buildPayoutList() {
    if (_payouts.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Text('Chưa có đợt back tiền nào. Hệ thống sẽ tự động chốt mỗi 2 ngày.'),
        ),
      );
    }
    return Column(
      children: _payouts.map((p) {
        final st = (p['status'] ?? '').toString();
        final color = st == 'COMPLETED'
            ? const Color(0xFF059669)
            : (st == 'READY_FOR_TRANSFER' ? const Color(0xFF1D4ED8) : const Color(0xFFD97706));
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            title: Text(
              '${p['payoutCode']} · ${_vnd(p['amount'])}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              'Kỳ: ${p['batchCode'] ?? '-'} · ${p['bankCode'] ?? 'Chưa có TK'} ${p['accountNo'] ?? ''}'
              '${p['bankTransferRef'] != null ? "\nMã GD: ${p['bankTransferRef']}" : ""}',
            ),
            trailing: Chip(
              label: Text(st, style: const TextStyle(color: Colors.white, fontSize: 11)),
              backgroundColor: color,
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildEscrowList() {
    if (_escrows.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Text('Chưa có khoản tạm giữ online nào.'),
        ),
      );
    }
    return Column(
      children: _escrows.map((e) {
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            title: Text(
              'Đơn #${e['bookingId']} · ${e['clubName'] ?? ''} (${e['bookingDate'] ?? ''})',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              'Thu khách: ${_vnd(e['grossAmount'])} − Phí sàn: ${_vnd(e['platformFee'])} = Thực nhận: ${_vnd(e['netOwnerAmount'])}',
            ),
            trailing: Chip(label: Text((e['status'] ?? '').toString())),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildLedgerList() {
    if (_ledger.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Text('Chưa có bút toán sổ cái nào.'),
        ),
      );
    }
    return Column(
      children: _ledger.map((l) {
        final amt = (l['amount'] as num?)?.toInt() ?? 0;
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            dense: true,
            title: Text('${l['entryType']} · ${l['note'] ?? ''}'),
            subtitle: Text('Ngăn: ${l['balanceBucket']} · Sau GD: ${_vnd(l['balanceAfter'])}'),
            trailing: Text(
              '${amt >= 0 ? "+" : ""}${_vnd(amt)}',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: amt >= 0 ? const Color(0xFF059669) : const Color(0xFFDC2626),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
