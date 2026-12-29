import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:app_dat_san_master/app/theme/app_colors.dart';
import 'package:app_dat_san_master/core/errors/api_exception.dart';
import 'package:app_dat_san_master/features/booking/data/booking_repository.dart';
import 'package:app_dat_san_master/features/booking/presentation/screens/slot_picker_screen.dart';
import 'package:app_dat_san_master/features/booking/presentation/widgets/booked_addons_panel.dart';
import 'package:app_dat_san_master/features/booking/presentation/widgets/refund_bank_fields.dart';
import 'package:app_dat_san_master/features/booking/presentation/screens/refund_request_screen.dart';
import 'package:app_dat_san_master/features/community/presentation/booking_game_panel.dart';
import 'package:app_dat_san_master/features/review/presentation/widgets/rating_dialog.dart';
import 'package:app_dat_san_master/shared/widgets/responsive_layout.dart';

class VoteQualityScreen extends StatefulWidget {
  final Map<String, dynamic> bookingData;
  const VoteQualityScreen({super.key, required this.bookingData});

  @override
  State<VoteQualityScreen> createState() => _VoteQualityScreenState();
}

class _VoteQualityScreenState extends State<VoteQualityScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _cancelling = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  static String _shortTime(String value) =>
      value.length >= 5 ? value.substring(0, 5) : value;

  static String _formatDate(String value) {
    final parsed = DateTime.tryParse(value);
    return parsed == null ? value : DateFormat('dd/MM/yyyy').format(parsed);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chi tiết đơn đặt sân'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          tabs: const [
            Tab(text: 'Thông tin đặt sân'),
            Tab(text: 'QR Check-in'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_buildBookingInfoTab(context), _buildQrTab(context)],
      ),
    );
  }

  Widget _buildQrTab(BuildContext context) {
    final booking = widget.bookingData;
    final detailId = (booking['bookingDetailId'] as num?)?.toInt() ?? 0;
    final bookingId = (booking['bookingId'] as num?)?.toInt() ?? detailId;
    final tenSan = booking['tenSan']?.toString() ?? 'Sân Pickleball';
    final date = _formatDate(booking['bookingDate']?.toString() ?? '');
    final field = booking['fieldId']?.toString() ?? '';
    final start = _shortTime(booking['timeStart']?.toString() ?? '');
    final end = _shortTime(booking['timeEnd']?.toString() ?? '');

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: SurfaceCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const StatusPill(
                  label: 'VÉ CHECK-IN ĐIỆN TỬ',
                  tone: StatusTone.brand,
                  icon: Icons.verified_outlined,
                ),
                const SizedBox(height: 14),
                Text(
                  tenSan,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  '$date · Sân $field · $start–$end',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: SizedBox.square(
                    dimension: 200,
                    child: QrImageView(
                      data: 'DATSAN:$bookingId:$detailId:$field:$date',
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Mã lịch #$detailId',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Đưa mã QR này tại quầy lễ tân khi đến nhận sân.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBookingInfoTab(BuildContext context) {
    final booking = widget.bookingData;

    final String tenNguoiDat =
        booking['tenNguoiDat']?.toString() ?? 'Khách đặt sân';
    final String phoneNguoiDat =
        booking['phoneNguoiDat']?.toString() ?? 'Đang cập nhật';
    final String tenSan = booking['tenSan']?.toString() ?? 'Không rõ tên sân';
    final String diaChiSan =
        booking['diaChiSan']?.toString() ?? 'Không có địa chỉ';
    final String bookingDate = booking['bookingDate']?.toString() ?? '';
    final String timeStart = booking['timeStart']?.toString() ?? '';
    final String timeEnd = booking['timeEnd']?.toString() ?? '';
    final int bookingDetailId =
        (booking['bookingDetailId'] as num?)?.toInt() ?? 0;
    final String phoneChuSan = booking['phoneChuSan']?.toString() ?? '';
    final String fieldId = booking['fieldId']?.toString() ?? '';

    final int? trangThai = (booking['trangThaiCheckIn'] as num?)?.toInt();
    final bookingId = (booking['bookingId'] as num?)?.toInt();
    final bool canReview = booking['canReview'] == true;
    final String bookingStatus =
        (booking['bookingStatus']?.toString() ?? 'CONFIRMED').toUpperCase();
    final String? refundStatus =
        booking['refundStatus']?.toString().toUpperCase();
    final bool isInactive =
        bookingStatus == 'CANCELLED' ||
        bookingStatus == 'EXPIRED' ||
        trangThai == -1;

    final (String textTrangThai, StatusTone statusTone) = switch (trangThai) {
      0 => ('Chờ chủ sân xác nhận', StatusTone.warning),
      1 => ('Chủ sân đã xác nhận', StatusTone.success),
      3 => ('Đã thanh toán online MoMo', StatusTone.momo),
      -1 => ('Từ chối', StatusTone.danger),
      _ =>
        canReview
            ? ('Đã thanh toán', StatusTone.success)
            : ('Đã ghi nhận lịch', StatusTone.brand),
    };

    final int sanId = (booking['sanId'] as num?)?.toInt() ?? 0;
    final int userId = (booking['userId'] as num?)?.toInt() ?? 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
      child: ResponsiveCenter(
        maxWidth: 740,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SurfaceCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tenSan,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              diaChiSan,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      StatusPill(label: textTrangThai, tone: statusTone),
                    ],
                  ),
                  if (refundStatus == 'REFUND_PENDING') ...[
                    const SizedBox(height: 10),
                    const StatusPill(
                      label: 'Đang chờ sàn hoàn tiền',
                      tone: StatusTone.warning,
                      icon: Icons.currency_exchange_rounded,
                    ),
                  ],
                  if (bookingId != null &&
                      (refundStatus == 'REFUND_PENDING' ||
                          refundStatus == 'REFUNDED'))
                    TextButton.icon(
                      onPressed:
                          () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder:
                                  (_) =>
                                      RefundRequestScreen(bookingId: bookingId),
                            ),
                          ),
                      icon: const Icon(Icons.receipt_long),
                      label: const Text('Theo dõi phiếu hoàn tiền'),
                    ),
                  const Divider(height: 24),
                  _InfoRow(
                    icon: Icons.calendar_today_outlined,
                    label: 'Ngày chơi',
                    value: _formatDate(bookingDate),
                  ),
                  const SizedBox(height: 10),
                  _InfoRow(
                    icon: Icons.sports_tennis_outlined,
                    label: 'Sân & Khung giờ',
                    value:
                        '${fieldId.isEmpty ? 'Sân tiêu chuẩn' : 'Sân $fieldId'} · ${_shortTime(timeStart)} – ${_shortTime(timeEnd)}',
                  ),
                  if (bookingDetailId > 0) ...[
                    const SizedBox(height: 10),
                    _InfoRow(
                      icon: Icons.confirmation_number_outlined,
                      label: 'Mã đặt lịch',
                      value: '#$bookingDetailId',
                    ),
                  ],
                  const Divider(height: 24),
                  _InfoRow(
                    icon: Icons.person_outline_rounded,
                    label: 'Người đặt',
                    value: '$tenNguoiDat · $phoneNguoiDat',
                  ),
                  if (phoneChuSan.trim().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _InfoRow(
                      icon: Icons.support_agent_rounded,
                      label: 'Liên hệ sân',
                      value: phoneChuSan,
                    ),
                  ],
                ],
              ),
            ),
            if (bookingId != null)
              BookedAddonsPanel(key: ValueKey(bookingId), bookingId: bookingId),
            if (bookingDetailId > 0 &&
                trangThai != -1 &&
                BookingGamePanel.isUpcoming(bookingDate, timeStart))
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: BookingGamePanel(
                  key: ValueKey('game-$bookingDetailId'),
                  slotId: bookingDetailId,
                ),
              ),
            const SizedBox(height: 16),
            SurfaceCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (sanId > 0)
                    FilledButton.icon(
                      icon: const Icon(Icons.replay_rounded, size: 19),
                      label: const Text('Đặt lại sân'),
                      onPressed:
                          () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder:
                                  (_) => SlotPickerScreen(
                                    id: sanId,
                                    nameSan: tenSan,
                                    diaChi: diaChiSan,
                                    preferredField: fieldId,
                                  ),
                            ),
                          ),
                    ),
                  if (sanId > 0) const SizedBox(height: 10),
                  if (bookingId != null &&
                      !isInactive &&
                      BookingGamePanel.isUpcoming(bookingDate, timeStart)) ...[
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed:
                                () => _openRescheduleDialog(
                                  context,
                                  bookingId: bookingId,
                                  fieldId: fieldId,
                                  currentDate: bookingDate,
                                  timeStart: _shortTime(timeStart),
                                  timeEnd: _shortTime(timeEnd),
                                ),
                            icon: const Icon(
                              Icons.edit_calendar_outlined,
                              size: 18,
                            ),
                            label: const Text('Đổi giờ'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.error,
                              side: const BorderSide(color: Color(0xFFFCA5A5)),
                            ),
                            onPressed:
                                () => _confirmCancelBooking(context, bookingId),
                            icon: const Icon(Icons.cancel_outlined, size: 18),
                            label: const Text('Hủy lịch'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (!canReview)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Hoàn tất thanh toán để mở đánh giá',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed:
                        canReview
                            ? () {
                              showRatingDialog(
                                context,
                                sanId: sanId,
                                userId: userId,
                              );
                            }
                            : null,
                    icon: const Icon(Icons.star_outline_rounded, size: 19),
                    label: const Text('Đánh giá sân'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmCancelBooking(
    BuildContext context,
    int bookingId,
  ) async {
    if (_cancelling) return;
    _cancelling = true;
    final reason = TextEditingController(),
        bank = TextEditingController(),
        account = TextEditingController(),
        name = TextEditingController();
    final form = GlobalKey<FormState>();
    try {
      final repo = BookingRepository();
      final preview = await repo.cancellationPreview(bookingId);
      if (!context.mounted) return;
      if (preview['canCancel'] != true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Không thể hủy. Hạn hủy của đơn: ${preview['cancelDeadline']} (giờ Việt Nam).',
            ),
          ),
        );
        return;
      }
      final paid = preview['paid'] == true;
      final refundDialog = DialogRoute<bool>(
        context: context,
        builder:
            (dialog) => AlertDialog(
              title: const Text('Hủy lịch đặt sân'),
              content: SizedBox(
                width: 400,
                child: SingleChildScrollView(
                  child: Form(
                    key: form,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Chỉ được hủy trước giờ chơi ít nhất 2 tiếng. Hạn hủy: ${preview['cancelDeadline']} (giờ Việt Nam).',
                        ),
                        if (paid)
                          Text(
                            'Sàn sẽ nhận phiếu hoàn đủ ${NumberFormat.decimalPattern('vi').format(preview['refundAmount'])} đ. Dự kiến xử lý trong 2–3 giờ sau khi nhận đủ thông tin.',
                          ),
                        TextFormField(
                          controller: reason,
                          maxLength: 300,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Lý do hủy (tuỳ chọn)',
                          ),
                        ),
                        if (paid)
                          RefundBankFields(
                            bank: bank,
                            account: account,
                            name: name,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialog, false),
                  child: const Text('Quay lại'),
                ),
                FilledButton(
                  onPressed: () {
                    if (form.currentState!.validate()) {
                      Navigator.pop(dialog, true);
                    }
                  },
                  child: Text(
                    paid ? 'Hủy và gửi phiếu hoàn tiền' : 'Xác nhận hủy',
                  ),
                ),
              ],
            ),
      );
      final confirm = await Navigator.of(
        context,
        rootNavigator: true,
      ).push(refundDialog);
      await refundDialog.completed;
      if (confirm != true || !context.mounted) return;
      await repo.cancelBooking(
        bookingId,
        reason: reason.text,
        refundBank:
            paid
                ? {
                  'bankCode': bank.text.trim(),
                  'accountNo': account.text.trim(),
                  'accountName': name.text.trim(),
                }
                : null,
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã hủy lịch và nhả khung giờ.')),
      );
      if (paid) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => RefundRequestScreen(bookingId: bookingId),
          ),
        );
      } else {
        Navigator.of(context).pop();
      }
    } on ApiException catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      _cancelling = false;
      reason.dispose();
      bank.dispose();
      account.dispose();
      name.dispose();
    }
  }

  Future<void> _openRescheduleDialog(
    BuildContext context, {
    required int bookingId,
    required String fieldId,
    required String currentDate,
    required String timeStart,
    required String timeEnd,
  }) async {
    DateTime selectedDate =
        DateTime.tryParse(currentDate) ??
        DateTime.now().add(const Duration(days: 1));
    final startCtrl = TextEditingController(
      text: timeStart.isEmpty ? '18:00' : timeStart,
    );
    final endCtrl = TextEditingController(
      text: timeEnd.isEmpty ? '19:00' : timeEnd,
    );
    final fieldCtrl = TextEditingController(
      text: fieldId.isEmpty ? 'San 1' : fieldId,
    );

    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (dialogCtx) => StatefulBuilder(
            builder:
                (ctx, setDlgState) => AlertDialog(
                  title: const Text('Đổi lịch đặt sân'),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.calendar_today_outlined),
                        title: Text(
                          'Ngày mới: ${DateFormat('dd/MM/yyyy').format(selectedDate)}',
                        ),
                        trailing: TextButton(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: selectedDate,
                              firstDate: DateTime.now(),
                              lastDate: DateTime.now().add(
                                const Duration(days: 60),
                              ),
                            );
                            if (picked != null) {
                              setDlgState(() => selectedDate = picked);
                            }
                          },
                          child: const Text('Chọn ngày'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: fieldCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Tên sân con (VD: San 1)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: startCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Bắt đầu (HH:mm)',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: endCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Kết thúc (HH:mm)',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogCtx, false),
                      child: const Text('Hủy'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(dialogCtx, true),
                      child: const Text('Lưu lịch mới'),
                    ),
                  ],
                ),
          ),
    );
    if (confirm != true || !context.mounted) return;
    try {
      await BookingRepository().rescheduleBooking(
        bookingId,
        bookingDate: DateFormat('yyyy-MM-dd').format(selectedDate),
        details: [
          {
            'fieldId': fieldCtrl.text.trim(),
            'timeStart': startCtrl.text.trim(),
            'timeEnd': endCtrl.text.trim(),
          },
        ],
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đổi lịch đặt sân thành công!'),
          backgroundColor: AppColors.primaryDark,
        ),
      );
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.error),
      );
    }
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: AppColors.primary),
        const SizedBox(width: 8),
        SizedBox(
          width: 118,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
