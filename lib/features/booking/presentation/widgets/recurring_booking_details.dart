import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../app/theme/app_colors.dart';
import '../../data/models/recurring_booking.dart';

class RecurringBookingDetails extends StatelessWidget {
  const RecurringBookingDetails({
    super.key,
    required this.preview,
    this.expanded = false,
    this.onStrategyChanged,
    this.onFieldChanged,
    this.onCancel,
    this.busy = false,
  });
  final RecurringBookingPreview preview;
  final bool expanded, busy;
  final ValueChanged<String>? onStrategyChanged;
  final void Function(String date, String field)? onFieldChanged;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat.decimalPattern('vi');
    final hasConflicts = preview.conflicts.isNotEmpty;
    String hhmm(String value) =>
        value.length >= 5 ? value.substring(0, 5) : value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (preview.subtotal != null) ...[
          Text('Giá gốc: ${money.format(preview.subtotal)} đ'),
          Text(
            'Ưu đãi đặt lặp ${preview.discountPercent}%: −${money.format(preview.discountAmount)} đ',
            style: const TextStyle(
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            'Giữ ${preview.includedCount}/${preview.occurrences.length} buổi · Tổng ${money.format(preview.totalPrice)} đ',
          ),
        ],
        if (hasConflicts && onStrategyChanged != null) ...[
          const SizedBox(height: 10),
          const Text('Có buổi trùng lịch. Chọn cách xử lý và xem lại báo giá:'),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              TextButton(
                onPressed: busy ? null : onCancel,
                child: const Text('Không đặt lặp nữa'),
              ),
              OutlinedButton(
                onPressed:
                    busy ? null : () => onStrategyChanged!('SWITCH_FIELD'),
                child: const Text('Đổi sân các buổi trùng'),
              ),
              OutlinedButton(
                onPressed:
                    busy ? null : () => onStrategyChanged!('SKIP_CONFLICTS'),
                child: const Text('Bỏ các buổi trùng'),
              ),
            ],
          ),
        ],
        Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            initiallyExpanded: expanded || hasConflicts,
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: 6),
            title: Text(
              '${preview.occurrences.length} buổi hằng tuần',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle:
                hasConflicts
                    ? Text(
                      '${preview.conflicts.length} buổi có lịch trùng · ${preview.request.conflictStrategy == 'STRICT' ? 'chưa xử lý' : 'đã chọn phương án'}',
                    )
                    : null,
            children: [
              for (final day in preview.occurrences)
                Builder(
                  builder: (context) {
                    final conflict =
                        day.status == 'CONFLICT' ||
                        (day.status == null &&
                            preview.conflicts.contains(day.date));
                    final skipped = day.status == 'SKIPPED';
                    final changed = day.status == 'SWITCHED';
                    final field = day.fieldName ?? preview.request.fieldName;
                    return Container(
                      margin: const EdgeInsets.only(top: 6),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color:
                            conflict
                                ? AppColors.errorSoft
                                : AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                conflict || skipped
                                    ? Icons.event_busy_rounded
                                    : Icons.event_available_rounded,
                                color:
                                    conflict
                                        ? AppColors.error
                                        : AppColors.primary,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${DateFormat('dd/MM/yyyy').format(DateTime.parse(day.date))}\n${hhmm(preview.request.timeStart)}–${hhmm(preview.timeEnd)} · ${changed ? '${preview.request.fieldName} → $field' : field}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              Text(
                                conflict
                                    ? 'Đã bận'
                                    : skipped
                                    ? 'Đã bỏ buổi'
                                    : '${money.format(day.totalPrice)} đ',
                                style: TextStyle(
                                  color:
                                      conflict
                                          ? AppColors.error
                                          : AppColors.primaryDark,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          if (day.discountAmount > 0)
                            Text(
                              'Giá gốc ${money.format(day.baseAmount)} đ · giảm ${money.format(day.discountAmount)} đ',
                              style: const TextStyle(fontSize: 12),
                            ),
                          if (day.conflictingIntervals.isNotEmpty)
                            Text(
                              'Sân yêu cầu đã có người đặt/giữ: ${day.conflictingIntervals.join(', ')}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          if (changed &&
                              day.alternatives.isNotEmpty &&
                              onFieldChanged != null)
                            DropdownButton<String>(
                              value: day.fieldName,
                              isExpanded: true,
                              items: [
                                for (final name in day.alternatives)
                                  DropdownMenuItem(
                                    value: name,
                                    child: Text('Sân thay thế: $name'),
                                  ),
                              ],
                              onChanged:
                                  busy
                                      ? null
                                      : (value) {
                                        if (value != null) {
                                          onFieldChanged!(day.date, value);
                                        }
                                      },
                            ),
                          if (conflict &&
                              preview.request.conflictStrategy ==
                                  'SWITCH_FIELD')
                            const Text(
                              'Không còn sân khác trống toàn buổi. Hãy chọn bỏ ngày trùng hoặc dừng đặt lặp.',
                            ),
                        ],
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
        if (!preview.canBook && preview.request.conflictStrategy != 'STRICT')
          const Text(
            'Chỉ xác nhận khi còn ít nhất 2 buổi và đã giải quyết hết xung đột.',
            style: TextStyle(color: AppColors.error),
          ),
      ],
    );
  }
}
