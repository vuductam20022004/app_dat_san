import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/errors/api_exception.dart';
import '../../data/payment_repository.dart';

/// Hộp thoại hiển thị mã chuyển khoản VietQR và tự động kiểm tra trạng thái PAID.
class VietQrPaymentDialog extends StatefulWidget {
  const VietQrPaymentDialog({
    super.key,
    required this.bookingId,
    this.repository,
  });

  final int bookingId;
  final PaymentRepository? repository;

  @override
  State<VietQrPaymentDialog> createState() => _VietQrPaymentDialogState();
}

class _VietQrPaymentDialogState extends State<VietQrPaymentDialog> {
  late final PaymentRepository _repo = widget.repository ?? PaymentRepository();
  final _money = NumberFormat.decimalPattern('vi_VN');

  Map<String, dynamic>? _qrData;
  String? _error;
  bool _loading = true;
  bool _simulating = false;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _initVietQr();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _initVietQr() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _repo.createVietQrPayment(bookingId: widget.bookingId);
      if (!mounted) return;
      if (data['status']?.toString() == 'PAID') {
        Navigator.of(context).pop(true);
        return;
      }
      setState(() {
        _qrData = data;
        _loading = false;
      });
      final orderId = data['orderId']?.toString();
      if (orderId != null && orderId.isNotEmpty) {
        _pollTimer?.cancel();
        _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
          _checkStatus(orderId);
        });
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Không tạo được mã VietQR. Vui lòng thử lại.';
        _loading = false;
      });
    }
  }

  Future<void> _checkStatus(String orderId) async {
    try {
      final res = await _repo.checkPaymentStatus(orderId);
      if (!mounted) return;
      if (res['paid'] == true || res['isPaid'] == true || res['status'] == 'PAID') {
        _pollTimer?.cancel();
        Navigator.of(context).pop(true);
      }
    } catch (_) {
      // Bỏ qua lỗi mạng thoáng qua khi poll.
    }
  }

  Future<void> _simulatePaid() async {
    setState(() => _simulating = true);
    try {
      final res = await _repo.simulateVietQrPaid(bookingId: widget.bookingId);
      if (!mounted) return;
      if (res['paid'] == true || res['isPaid'] == true || res['status'] == 'PAID') {
        _pollTimer?.cancel();
        Navigator.of(context).pop(true);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.error),
      );
    } finally {
      if (mounted) setState(() => _simulating = false);
    }
  }

  void _copy(String label, String value) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Đã sao chép $label: $value'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = _qrData;
    final amount = (data?['amount'] as num?)?.toInt() ?? 0;
    final bankCode = data?['bankCode']?.toString() ?? 'MB';
    final accountNo = data?['accountNo']?.toString() ?? '';
    final accountName = data?['accountName']?.toString() ?? '';
    final transferContent = data?['transferContent']?.toString() ?? '';
    final qrUrl = data?['qrImageUrl']?.toString() ?? '';

    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.qr_code_2_rounded, color: AppColors.primary),
          SizedBox(width: 8),
          Expanded(child: Text('Chuyển khoản VietQR')),
        ],
      ),
      content: SizedBox(
        width: 360,
        child: _loading
            ? const SizedBox(
                height: 180,
                child: Center(child: CircularProgressIndicator()),
              )
            : _error != null
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, style: const TextStyle(color: AppColors.error)),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _initVietQr,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Thử lại'),
                      ),
                    ],
                  )
                : SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (qrUrl.isNotEmpty)
                          Center(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                qrUrl,
                                width: 210,
                                height: 210,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => const SizedBox(
                                  height: 120,
                                  child: Center(
                                    child: Text('Không tải được ảnh QR, vui lòng chuyển khoản theo thông tin bên dưới.'),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(height: 12),
                        _copyRow('Ngân hàng', bankCode, null),
                        _copyRow('Số tài khoản', accountNo, () => _copy('số tài khoản', accountNo)),
                        _copyRow('Chủ tài khoản', accountName, null),
                        _copyRow('Số tiền', '${_money.format(amount)} đ', () => _copy('số tiền', '$amount')),
                        _copyRow('Nội dung CK', transferContent, () => _copy('nội dung CK', transferContent)),
                        const SizedBox(height: 8),
                        const Text(
                          'Hệ thống tự động xác nhận trong vài giây sau khi nhận tiền.',
                          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Đóng'),
        ),
        if (!_loading && _error == null)
          FilledButton.icon(
            onPressed: _simulating ? null : _simulatePaid,
            icon: const Icon(Icons.verified_outlined, size: 17),
            label: Text(_simulating ? 'Đang xác nhận...' : 'Xác nhận đã CK (Demo)'),
          ),
      ],
    );
  }

  Widget _copyRow(String label, String value, VoidCallback? onCopy) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(label, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
          if (onCopy != null)
            IconButton(
              icon: const Icon(Icons.copy_rounded, size: 16),
              onPressed: onCopy,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            ),
        ],
      ),
    );
  }
}
