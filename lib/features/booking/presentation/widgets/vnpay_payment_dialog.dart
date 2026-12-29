import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/errors/api_exception.dart';
import '../../data/payment_repository.dart';

class VnpayPaymentDialog extends StatefulWidget {
  const VnpayPaymentDialog({
    super.key,
    required this.bookingId,
    this.repository,
  });

  final int bookingId;
  final PaymentRepository? repository;

  @override
  State<VnpayPaymentDialog> createState() => _VnpayPaymentDialogState();
}

class _VnpayPaymentDialogState extends State<VnpayPaymentDialog> {
  static const Color _vnpayBlue = Color(0xFF005BAA);
  final _money = NumberFormat.decimalPattern('vi_VN');
  late final PaymentRepository _repository =
      widget.repository ?? PaymentRepository();

  Timer? _timer;
  bool _loading = true;
  bool _checking = false;
  String? _error;
  String? _notice;
  String? _orderId;
  int? _amount;
  Uri? _payUrl;

  @override
  void initState() {
    super.initState();
    unawaited(_create());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _create() async {
    try {
      final data = await _repository.createVnpayPayment(
        bookingId: widget.bookingId,
      );
      if (!mounted) return;
      if (data['status'] == 'PAID') {
        _closePaid();
        return;
      }
      final orderId = data['orderId']?.toString();
      final amount = (data['amount'] as num?)?.toInt();
      final payUrl = Uri.tryParse(data['payUrl']?.toString() ?? '');
      if (orderId == null ||
          orderId.isEmpty ||
          amount == null ||
          amount <= 0 ||
          payUrl == null ||
          !(payUrl.scheme == 'https' || payUrl.scheme == 'http')) {
        _showError('Không đọc được liên kết thanh toán VNPay từ máy chủ.');
        return;
      }
      setState(() {
        _orderId = orderId;
        _amount = amount;
        _payUrl = payUrl;
        _loading = false;
      });
      _timer = Timer.periodic(
        const Duration(seconds: 3),
        (_) => unawaited(_checkStatus(orderId)),
      );
      unawaited(_checkStatus(orderId));
    } on ApiException catch (error) {
      _showError(error.message);
    } catch (_) {
      _showError('Không tạo được giao dịch VNPay Sandbox.');
    }
  }

  Future<void> _checkStatus(String orderId) async {
    if (_checking) return;
    _checking = true;
    try {
      final data = await _repository.checkPaymentStatus(orderId);
      if (!mounted) return;
      if (data['isPaid'] == true && data['status'] == 'PAID') {
        _closePaid();
      } else if (data['status'] == 'FAILED') {
        _timer?.cancel();
        _showError(
          data['message']?.toString() ??
              'Giao dịch VNPay chưa thành công hoặc đã hủy.',
        );
      }
    } on ApiException {
      // Giữ nguyên vòng poll cho lần tiếp theo.
    } finally {
      _checking = false;
    }
  }

  Future<void> _openVnpay() async {
    final url = _payUrl;
    if (url == null) return;
    try {
      final opened = await launchUrl(url, mode: LaunchMode.externalApplication);
      if (!mounted) return;
      if (!opened) {
        setState(
          () => _notice =
              'Trình duyệt chặn mở tab mới. Hãy bấm "Sao chép link" và dán vào tab mới.',
        );
      } else {
        setState(
          () => _notice =
              'Đã mở cổng VNPay Sandbox. Sau khi hoàn tất, màn hình này sẽ tự động xác nhận.',
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _notice =
            'Không mở được tự động. Hãy sao chép link thanh toán bên dưới.',
      );
    }
  }

  Future<void> _copyLink() async {
    final url = _payUrl?.toString();
    if (url == null) return;
    await Clipboard.setData(ClipboardData(text: url));
    if (!mounted) return;
    setState(() => _notice = 'Đã sao chép liên kết thanh toán VNPay Sandbox.');
  }

  void _closePaid() {
    _timer?.cancel();
    if (ModalRoute.of(context)?.isCurrent == true) {
      Navigator.of(context).pop(true);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = message;
    });
  }

  void _retry() {
    setState(() {
      _error = null;
      _notice = null;
      _loading = true;
    });
    unawaited(_create());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: _vnpayBlue.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              'VNPAY',
              style: TextStyle(
                color: _vnpayBlue,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Thanh toán VNPay Sandbox',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: _loading
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 12),
                    Text('Đang khởi tạo giao dịch VNPay Sandbox…'),
                  ],
                ),
              )
            : _error != null
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(_error!, style: const TextStyle(color: Color(0xFFB91C1C))),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: _retry, child: const Text('Thử lại')),
                ],
              )
            : SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0F6FC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _vnpayBlue.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            '${_money.format(_amount ?? 0)} đ',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: _vnpayBlue,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Mã giao dịch: ${_orderId ?? ''}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: _vnpayBlue,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: _openVnpay,
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                      label: const Text('Mở cổng VNPay Sandbox'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _copyLink,
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const Text('Sao chép link thanh toán'),
                    ),
                    if (_notice != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _notice!,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Thẻ test VNPay Sandbox (Ngân hàng NCB)',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            '• Số thẻ: 9704198526191432198\n'
                            '• Chủ thẻ: NGUYEN VAN A\n'
                            '• Ngày phát hành: 07/15\n'
                            '• Mật khẩu OTP: 123456',
                            style: TextStyle(fontSize: 12, height: 1.45),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Row(
                      children: [
                        SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Đang tự động kiểm tra trạng thái thanh toán…',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
      ),
      actions: [
        if (_orderId != null && !_loading && _error == null)
          TextButton(
            onPressed: () => unawaited(_checkStatus(_orderId!)),
            child: const Text('Kiểm tra ngay'),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Để sau'),
        ),
      ],
    );
  }
}
