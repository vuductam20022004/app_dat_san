import 'package:flutter/material.dart';

import '../../../../core/errors/api_exception.dart';
import '../../data/admin_finance_repository.dart';
import '../../data/admin_token_storage.dart';
import 'admin_auth_screen.dart';
import 'admin_refund_screen.dart';
import 'admin_recurring_discounts.dart';

/// Màn hình Kế toán / Admin Sàn SportGo:
/// - Tab 1: Tổng quan dòng tiền Sàn & Nút chạy tiến trình đối soát 2 ngày
/// - Tab 2: Danh sách lệnh Back tiền Chủ sân (kèm mã VietQR chuyển ngược & duyệt)
/// - Tab 3: Hoàn tiền cho Khách hủy đơn (REFUND_PENDING -> REFUNDED)
class AdminFinanceScreen extends StatefulWidget {
  const AdminFinanceScreen({super.key, required this.session, this.repository});

  final AdminSession session;
  final AdminFinanceRepository? repository;

  @override
  State<AdminFinanceScreen> createState() => _AdminFinanceScreenState();
}

class _AdminFinanceScreenState extends State<AdminFinanceScreen>
    with SingleTickerProviderStateMixin {
  late final AdminFinanceRepository _repo =
      widget.repository ?? AdminFinanceRepository();
  late final TabController _tabs = TabController(length: 4, vsync: this);

  bool _loading = true;
  bool _runningBatch = false;
  bool _forceReleaseAll = true;
  bool _autoDisburse = false;
  Map<String, dynamic> _summary = const {};
  List<Map<String, dynamic>> _batches = const [];
  List<Map<String, dynamic>> _payouts = const [];
  List<Map<String, dynamic>> _refunds = const [];
  int _refundPage = 0;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    try {
      final res = await Future.wait([
        _repo.fetchSummary(),
        _repo.fetchBatches(),
        _repo.fetchPayouts(),
        _repo.fetchRefunds(page: _refundPage),
      ]);
      if (!mounted) return;
      setState(() {
        _summary = res[0] as Map<String, dynamic>;
        _batches = res[1] as List<Map<String, dynamic>>;
        _payouts = res[2] as List<Map<String, dynamic>>;
        _refunds = res[3] as List<Map<String, dynamic>>;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  String _vnd(dynamic raw) {
    final v = (raw as num?)?.toInt() ?? 0;
    final digits = v.abs().toString();
    final buf = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buf.write('.');
      buf.write(digits[i]);
    }
    return '${v < 0 ? "-" : ""}$buf\u0111';
  }

  Future<void> _runSettlementNow() async {
    if (_runningBatch) return;
    setState(() => _runningBatch = true);
    try {
      final res = await _repo.runSettlementNow(
        forceReleaseAll: _forceReleaseAll,
        autoDisburse: _autoDisburse,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Đã chốt kỳ ${res['batchCode']}: giải phóng ${res['escrowsReleased']} đơn, '
            'tạo ${res['payoutsCreated']} lệnh back (${_vnd(res['totalNetPayout'])})',
          ),
        ),
      );
      await _loadAll();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _runningBatch = false);
    }
  }

  Future<void> _openCompletePayoutDialog(Map<String, dynamic> payout) async {
    final refCtrl = TextEditingController(
      text:
          'FT${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}',
    );
    final noteCtrl = TextEditingController(
      text: 'Đã chuyển khoản đối soát kỳ 2 ngày',
    );
    final qrUrl = (payout['vietQrUrl'] ?? '').toString();

    final ok = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text('Back tiền ${payout['payoutCode']}'),
            content: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Chủ sân: ${payout['ownerName']} · ${_vnd(payout['amount'])}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      '${payout['bankCode']} — ${payout['accountNo']} (${payout['accountName']})',
                    ),
                    const SizedBox(height: 12),
                    if (qrUrl.isNotEmpty)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          qrUrl,
                          height: 220,
                          fit: BoxFit.contain,
                          errorBuilder:
                              (_, __, ___) =>
                                  const Text('Không tải được ảnh VietQR'),
                        ),
                      ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: refCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Mã giao dịch ngân hàng (bankTransferRef)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: noteCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Ghi chú kế toán',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Đóng'),
              ),
              FilledButton(
                onPressed: () async {
                  try {
                    await _repo.completePayout(
                      (payout['id'] as num).toInt(),
                      bankTransferRef: refCtrl.text,
                      adminNote: noteCtrl.text,
                    );
                    if (ctx.mounted) Navigator.pop(ctx, true);
                  } on ApiException catch (e) {
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(
                        ctx,
                      ).showSnackBar(SnackBar(content: Text(e.message)));
                    }
                  }
                },
                child: const Text('Xác nhận đã chuyển khoản'),
              ),
            ],
          ),
    );
    refCtrl.dispose();
    noteCtrl.dispose();
    if (ok == true) await _loadAll();
  }

  Future<void> _rejectPayout(int payoutId) async {
    try {
      await _repo.rejectPayout(
        payoutId,
        reason: 'Thông tin TK cần đối soát lại',
      );
      await _loadAll();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  Future<void> _completeRefund(int bookingId) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder:
            (_) => AdminRefundScreen(
              bookingId: bookingId,
              adminId: widget.session.id,
              repository: _repo,
            ),
      ),
    );
    if (mounted) await _loadAll();
  }

  Future<void> _logout() async {
    await _repo.logout();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => AdminAuthScreen(repository: _repo)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F2C59),
        foregroundColor: Colors.white,
        title: Text('Kế toán Sàn · ${widget.session.fullName}'),
        actions: [
          IconButton(
            onPressed: _loadAll,
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
        bottom: TabBar(
          isScrollable: true,
          controller: _tabs,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: const Color(0xFF14B8A6),
          tabs: [
            const Tab(text: 'Tổng quan & Đối soát 2 ngày'),
            Tab(text: 'Back tiền Chủ sân (${_payouts.length})'),
            Tab(text: 'Hoàn tiền Khách (${_refunds.length})'),
            const Tab(text: 'Ưu đãi đặt lặp'),
          ],
        ),
      ),
      body:
          _loading
              ? const Center(child: CircularProgressIndicator())
              : TabBarView(
                controller: _tabs,
                children: [
                  _buildOverviewTab(),
                  _buildPayoutsTab(),
                  _buildRefundsTab(),
                  AdminRecurringDiscounts(repository: _repo),
                ],
              ),
    );
  }

  Widget _buildOverviewTab() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _kpi(
              'Sàn đang giữ hộ (Escrow)',
              _vnd(_summary['totalEscrowHeldGross']),
              const Color(0xFFD97706),
            ),
            _kpi(
              'Chờ back Chủ sân',
              _vnd(_summary['totalLockedPayout']),
              const Color(0xFF1D4ED8),
            ),
            _kpi(
              'Doanh thu hoa hồng Sàn',
              _vnd(_summary['totalPlatformRevenue']),
              const Color(0xFF059669),
            ),
            _kpi(
              'Chờ hoàn tiền Khách',
              _vnd(_summary['pendingRefundAmount']),
              const Color(0xFFDC2626),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Kích hoạt tiến trình Đối soát & Back tiền (Chu kỳ 2 ngày)',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _forceReleaseAll,
                  onChanged:
                      (v) => setState(() => _forceReleaseAll = v ?? false),
                  title: const Text(
                    'Giải phóng ngay toàn bộ Escrow đang HELD (chế độ test/demo)',
                  ),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _autoDisburse,
                  onChanged: (v) => setState(() => _autoDisburse = v ?? false),
                  title: const Text(
                    'Tự động hoàn tất back tiền (Auto-Disburse Sandbox; tắt = sinh VietQR duyệt tay)',
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: _runningBatch ? null : _runSettlementNow,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(
                    _runningBatch
                        ? 'Đang chạy đối soát...'
                        : 'Chạy kỳ đối soát 2 ngày ngay',
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Lịch sử các kỳ đối soát (settlement_batch)',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        ..._batches.map(
          (b) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text(
                '${b['batchCode']} (${b['triggerMode']})',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                'Giải phóng ${b['escrowsReleased']} đơn · Tạo ${b['payoutsCreated']} lệnh back · '
                'Phí sàn: ${_vnd(b['totalPlatformFee'])} · Back Chủ sân: ${_vnd(b['totalNetPayout'])}',
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPayoutsTab() {
    if (_payouts.isEmpty) {
      return const Center(child: Text('Chưa có lệnh back tiền nào.'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _payouts.length,
      itemBuilder: (_, idx) {
        final p = _payouts[idx];
        final st = (p['status'] ?? '').toString();
        final ready = st == 'READY_FOR_TRANSFER' || st == 'PROCESSING';
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${p['payoutCode']} · ${p['ownerName']} · ${_vnd(p['amount'])}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                    Chip(label: Text(st)),
                  ],
                ),
                Text(
                  'TK: ${p['bankCode'] ?? '-'} ${p['accountNo'] ?? ''} (${p['accountName'] ?? ''})',
                ),
                if (p['bankTransferRef'] != null)
                  Text('Mã GD: ${p['bankTransferRef']}'),
                if (ready) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      FilledButton.icon(
                        onPressed: () => _openCompletePayoutDialog(p),
                        icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                        label: const Text('Quét VietQR & Xác nhận chuyển'),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed:
                            () => _rejectPayout((p['id'] as num).toInt()),
                        child: const Text('Từ chối'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildRefundsTab() => Column(
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          TextButton(
            onPressed:
                _refundPage == 0
                    ? null
                    : () {
                      _refundPage--;
                      _loadAll();
                    },
            child: const Text('Trang trước'),
          ),
          Text('Trang ${_refundPage + 1}'),
          TextButton(
            onPressed:
                _refunds.length < 50
                    ? null
                    : () {
                      _refundPage++;
                      _loadAll();
                    },
            child: const Text('Trang sau'),
          ),
        ],
      ),
      Expanded(
        child:
            _refunds.isEmpty
                ? const Center(
                  child: Text('Không có phiếu hoàn tiền ở trang này.'),
                )
                : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _refunds.length,
                  itemBuilder: (_, index) {
                    final r = _refunds[index];
                    return Card(
                      child: ListTile(
                        title: Text(
                          'Đơn #${r['bookingId']} · ${r['userName']} · ${_vnd(r['amount'])}',
                        ),
                        subtitle: Text(
                          '${r['clubName']} (${r['bookingDate']})\n${r['status']} · Tạo lúc ${r['createdAt']}\nDự kiến ${r['dueAt']} · ${r['bankCode'] ?? ''} ${r['accountNo'] ?? ''}',
                        ),
                        onTap:
                            () => _completeRefund(
                              (r['bookingId'] as num).toInt(),
                            ),
                        trailing: const Icon(Icons.chevron_right),
                      ),
                    );
                  },
                ),
      ),
    ],
  );

  Widget _kpi(String label, String val, Color color) {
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
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 6),
          Text(
            val,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
