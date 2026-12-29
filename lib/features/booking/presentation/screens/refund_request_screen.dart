import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/errors/api_exception.dart';
import '../../data/refund_repository.dart';
import '../widgets/refund_bank_fields.dart';

class RefundRequestScreen extends StatefulWidget {
  const RefundRequestScreen({
    super.key,
    required this.bookingId,
    this.repository,
  });
  final int bookingId;
  final RefundRepository? repository;
  @override
  State<RefundRequestScreen> createState() => _RefundRequestScreenState();
}

class _RefundRequestScreenState extends State<RefundRequestScreen> {
  late final _repo = widget.repository ?? RefundRepository();
  late Future<Map<String, dynamic>> _data;
  final _bank = TextEditingController(),
      _account = TextEditingController(),
      _name = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _saving = false;
  @override
  void initState() {
    super.initState();
    _data = _repo.detail(widget.bookingId);
  }

  @override
  void dispose() {
    _bank.dispose();
    _account.dispose();
    _name.dispose();
    super.dispose();
  }

  void _refresh() {
    final request = _repo.detail(widget.bookingId);
    setState(() {
      _data = request;
    });
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate() || _saving) return;
    setState(() => _saving = true);
    try {
      await _repo.updateBank(widget.bookingId, {
        'bankCode': _bank.text.trim(),
        'accountNo': _account.text.trim(),
        'accountName': _name.text.trim(),
      });
      if (mounted) _refresh();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text('Phiếu hoàn tiền · Đơn #${widget.bookingId}'),
      actions: [
        IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh)),
      ],
    ),
    body: FutureBuilder<Map<String, dynamic>>(
      future: _data,
      builder: (context, state) {
        if (state.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Chưa tải được phiếu hoàn tiền.'),
                TextButton(onPressed: _refresh, child: const Text('Thử lại')),
              ],
            ),
          );
        }
        final data = state.data;
        if (data == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final status = data['status'];
        final label = switch (status) {
          'COMPLETED' => 'Đã hoàn tiền',
          'PROCESSING' => 'Admin đang xử lý',
          'NEEDS_INFO' => 'Cần bổ sung thông tin ngân hàng',
          _ => 'Đang chờ sàn hoàn tiền',
        };
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Phiếu #${data['id']} · $label',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(
                  'Số tiền hoàn: ${NumberFormat.decimalPattern('vi').format(data['amount'])} đ',
                ),
                const Text(
                  'Sàn dự kiến xử lý trong 2–3 giờ sau khi nhận đủ thông tin. Bạn không cần liên hệ chủ sân để nhận tiền.',
                ),
                Text(
                  'Tạo lúc: ${data['createdAt'] ?? '-'} · Dự kiến trước: ${data['dueAt'] ?? '-'}',
                ),
                if (data['note'] != null)
                  Text('Ghi chú từ sàn: ${data['note']}'),
                if (status == 'COMPLETED')
                  Text(
                    'Mã giao dịch: ${data['bankTransferRef'] ?? 'Đã đối soát theo dữ liệu cũ'}\nHoàn lúc: ${data['processedAt'] ?? '-'}',
                  ),
                if (data['bankCode'] != null)
                  Text(
                    'Nơi nhận: ${data['bankCode']} · ${data['accountNo']} · ${data['accountName']}',
                  ),
                if (status == 'NEEDS_INFO' || status == 'REQUESTED')
                  Form(
                    key: _form,
                    child: Column(
                      children: [
                        const SizedBox(height: 16),
                        const Text('Bổ sung hoặc sửa tài khoản nhận hoàn tiền'),
                        RefundBankFields(
                          bank: _bank,
                          account: _account,
                          name: _name,
                        ),
                        FilledButton(
                          onPressed: _saving ? null : _save,
                          child: const Text('Gửi thông tin nhận tiền'),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
