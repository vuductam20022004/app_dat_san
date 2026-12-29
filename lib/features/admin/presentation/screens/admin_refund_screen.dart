import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/errors/api_exception.dart';
import '../../data/admin_finance_repository.dart';

class AdminRefundScreen extends StatefulWidget {
  const AdminRefundScreen({
    super.key,
    required this.bookingId,
    required this.adminId,
    required this.repository,
  });
  final int bookingId, adminId;
  final AdminFinanceRepository repository;
  @override
  State<AdminRefundScreen> createState() => _AdminRefundScreenState();
}

class _AdminRefundScreenState extends State<AdminRefundScreen> {
  late Future<Map<String, dynamic>> _data;
  final _reference = TextEditingController(), _note = TextEditingController();
  bool _busy = false, _transferred = false;
  @override
  void initState() {
    super.initState();
    _data = widget.repository.refundDetail(widget.bookingId);
  }

  @override
  void dispose() {
    _reference.dispose();
    _note.dispose();
    super.dispose();
  }

  void _refresh() {
    final request = widget.repository.refundDetail(widget.bookingId);
    setState(() {
      _data = request;
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) _refresh();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text('Hoàn tiền đơn #${widget.bookingId}'),
      actions: [
        IconButton(
          onPressed: _busy ? null : _refresh,
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: FutureBuilder<Map<String, dynamic>>(
      future: _data,
      builder: (context, state) {
        if (state.hasError) {
          return Center(
            child: TextButton(
              onPressed: _refresh,
              child: const Text('Không tải được phiếu. Thử lại'),
            ),
          );
        }
        final data = state.data;
        if (data == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final status = data['status'];
        final mine =
            status == 'PROCESSING' && data['claimedBy'] == widget.adminId;
        final deadline = DateTime.tryParse('${data['dueAt']}');
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Phiếu #${data['id']} · $status',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(
                  'Hoàn đủ: ${NumberFormat.decimalPattern('vi').format(data['amount'])} đ',
                ),
                Text(
                  'Tạo lúc: ${data['createdAt']} · Dự kiến trước ${data['dueAt']} (giờ Việt Nam)',
                ),
                if (deadline != null &&
                    DateTime.now()
                        .toUtc()
                        .add(const Duration(hours: 7))
                        .isAfter(
                          DateTime.utc(
                            deadline.year,
                            deadline.month,
                            deadline.day,
                            deadline.hour,
                            deadline.minute,
                            deadline.second,
                          ),
                        ) &&
                    status != 'COMPLETED')
                  const Text(
                    'Phiếu quá thời gian dự kiến, cần ưu tiên xử lý.',
                    style: TextStyle(color: Colors.red),
                  ),
                Text('Lý do hủy: ${data['cancelReason'] ?? '-'}'),
                const Divider(),
                SelectableText(
                  'Ngân hàng: ${data['bankCode'] ?? 'Chưa bổ sung'}\nSố tài khoản: ${data['accountNo'] ?? '-'}\nChủ tài khoản: ${data['accountName'] ?? '-'}',
                ),
                if (data['note'] != null) Text('Ghi chú: ${data['note']}'),
                if ((data['recovery'] as List?)?.isNotEmpty == true)
                  const Text(
                    'Đơn có khoản đã chi cho chủ sân. Công nợ thu hồi được theo dõi riêng; không chuyển lặp cho khách.',
                  ),
                const SizedBox(height: 16),
                if (status == 'REQUESTED')
                  FilledButton(
                    onPressed:
                        _busy
                            ? null
                            : () => _run(
                              () => widget.repository.claimRefund(
                                widget.bookingId,
                              ),
                            ),
                    child: const Text('Nhận xử lý phiếu'),
                  ),
                if (status == 'NEEDS_INFO')
                  const Text(
                    'Đang chờ khách bổ sung thông tin. Chưa được ghi nhận đã hoàn.',
                  ),
                if (status == 'PROCESSING' && !mine)
                  const Text('Phiếu đang do admin khác xử lý.'),
                if (mine) ...[
                  const Text(
                    'Kiểm tra người nhận, thực hiện chuyển tiền ngoài ứng dụng rồi nhập mã giao dịch thực tế.',
                  ),
                  TextField(
                    controller: _reference,
                    maxLength: 120,
                    decoration: const InputDecoration(
                      labelText: 'Mã giao dịch ngân hàng thực tế',
                    ),
                  ),
                  TextField(
                    controller: _note,
                    maxLength: 600,
                    decoration: const InputDecoration(
                      labelText: 'Ghi chú / thông tin yêu cầu bổ sung',
                    ),
                  ),
                  CheckboxListTile(
                    value: _transferred,
                    onChanged:
                        _busy
                            ? null
                            : (value) =>
                                setState(() => _transferred = value ?? false),
                    title: const Text(
                      'Tôi đã chuyển đủ tiền tới tài khoản trên',
                    ),
                  ),
                  FilledButton(
                    onPressed:
                        _busy || !_transferred
                            ? null
                            : () {
                              if (_reference.text.trim().isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Nhập mã giao dịch ngân hàng thực tế.',
                                    ),
                                  ),
                                );
                                return;
                              }
                              _run(() async {
                                await widget.repository.completeRefund(
                                  widget.bookingId,
                                  bankTransferRef: _reference.text.trim(),
                                  note: _note.text.trim(),
                                );
                              });
                            },
                    child: const Text('Ghi nhận đã hoàn tiền'),
                  ),
                  TextButton(
                    onPressed:
                        _busy
                            ? null
                            : () => _run(
                              () => widget.repository.requestRefundInfo(
                                widget.bookingId,
                                _note.text.trim(),
                              ),
                            ),
                    child: const Text('Yêu cầu khách bổ sung thông tin'),
                  ),
                ],
                if (status == 'COMPLETED')
                  Text(
                    'Đã hoàn lúc ${data['processedAt']} · Admin ${data['processedBy']}\nMã giao dịch: ${data['bankTransferRef'] ?? 'Dữ liệu lịch sử'}',
                  ),
                const Divider(),
                const Text(
                  'Lịch sử xử lý',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                for (final entry in (data['audit'] as List? ?? const []))
                  Text(
                    '${entry['created_at']} · ${entry['actor_type']} ${entry['actor_id'] ?? ''} · ${entry['action']} · ${entry['note'] ?? ''}',
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
