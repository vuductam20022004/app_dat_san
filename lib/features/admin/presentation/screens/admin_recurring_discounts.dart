import 'package:flutter/material.dart';
import '../../../../core/errors/api_exception.dart';
import '../../data/admin_finance_repository.dart';

class AdminRecurringDiscounts extends StatefulWidget {
  const AdminRecurringDiscounts({super.key, required this.repository});
  final AdminFinanceRepository repository;
  @override
  State<AdminRecurringDiscounts> createState() =>
      _AdminRecurringDiscountsState();
}

class _AdminRecurringDiscountsState extends State<AdminRecurringDiscounts> {
  late Future<List<Map<String, dynamic>>> _data;
  bool _busy = false;
  final _percentController = TextEditingController();
  @override
  void dispose() {
    _percentController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _data = widget.repository.recurringDiscounts();
  }

  void _refresh() {
    final request = widget.repository.recurringDiscounts();
    setState(() {
      _data = request;
    });
  }

  Future<void> _edit(Map<String, dynamic> club) async {
    final controller = _percentController;
    controller.text = '${club['discountPercent']}';
    final key = GlobalKey<FormState>();
    final percent = await showDialog<int>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text('Ưu đãi · ${club['clubName']}'),
            content: Form(
              key: key,
              child: TextFormField(
                controller: controller,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Giảm giá đặt lặp (%)',
                  helperText: 'Từ 0 đến 100. Nhập 0 để tắt ưu đãi.',
                ),
                validator: (v) {
                  final n = int.tryParse(v?.trim() ?? '');
                  return n == null || n < 0 || n > 100
                      ? 'Nhập số nguyên từ 0 đến 100'
                      : null;
                },
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Quay lại'),
              ),
              FilledButton(
                onPressed: () {
                  if (key.currentState!.validate()) {
                    Navigator.pop(ctx, int.parse(controller.text.trim()));
                  }
                },
                child: const Text('Lưu mức giảm'),
              ),
            ],
          ),
    );
    if (percent == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.repository.updateRecurringDiscount(
        (club['clubId'] as num).toInt(),
        percent,
      );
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
  Widget build(
    BuildContext context,
  ) => FutureBuilder<List<Map<String, dynamic>>>(
    future: _data,
    builder: (context, state) {
      if (state.hasError) {
        return Center(
          child: TextButton(
            onPressed: _refresh,
            child: const Text('Không tải được cấu hình. Thử lại'),
          ),
        );
      }
      final clubs = state.data;
      if (clubs == null) {
        return const Center(child: CircularProgressIndicator());
      }
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Ưu đãi đặt lặp theo từng câu lạc bộ',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          const Text(
            'Mặc định 5%. Mức mới áp dụng cho báo giá mới; đơn đã xác nhận giữ nguyên giá.',
          ),
          for (final club in clubs)
            Card(
              child: ListTile(
                title: Text('${club['clubName']}'),
                subtitle: Text(
                  'CLB #${club['clubId']} · Giảm ${club['discountPercent']}%',
                ),
                trailing: TextButton(
                  onPressed: _busy ? null : () => _edit(club),
                  child: const Text('Chỉnh ưu đãi'),
                ),
              ),
            ),
        ],
      );
    },
  );
}
