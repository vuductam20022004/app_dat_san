class WeeklyBookingRequest {
  const WeeklyBookingRequest({
    required this.clubId,
    required this.fieldName,
    required this.firstDate,
    required this.untilDate,
    required this.timeStart,
    required this.durationMinutes,
    this.conflictStrategy = 'STRICT',
    this.fieldAssignments = const {},
  });

  final int clubId, durationMinutes;
  final String fieldName, firstDate, untilDate, timeStart;
  final String conflictStrategy;
  final Map<String, String> fieldAssignments;

  WeeklyBookingRequest withEndDate(String endDate) => WeeklyBookingRequest(
    clubId: clubId,
    fieldName: fieldName,
    firstDate: firstDate,
    untilDate: endDate,
    timeStart: timeStart,
    durationMinutes: durationMinutes,
  );

  WeeklyBookingRequest resolve(
    String strategy, {
    Map<String, String> assignments = const {},
  }) => WeeklyBookingRequest(
    clubId: clubId,
    fieldName: fieldName,
    firstDate: firstDate,
    untilDate: untilDate,
    timeStart: timeStart,
    durationMinutes: durationMinutes,
    conflictStrategy: strategy,
    fieldAssignments: assignments,
  );

  Map<String, dynamic> toJson({String? quoteCode}) => {
    'clubId': clubId,
    'fieldName': fieldName,
    'firstDate': firstDate,
    'untilDate': untilDate,
    'timeStart': timeStart,
    'durationMinutes': durationMinutes,
    'conflictStrategy': conflictStrategy,
    if (fieldAssignments.isNotEmpty) 'fieldAssignments': fieldAssignments,
    if (quoteCode != null) 'expectedQuote': quoteCode,
  };
}

class RecurringBookingPreview {
  const RecurringBookingPreview({
    required this.request,
    required this.timeEnd,
    required this.totalPrice,
    required this.quoteCode,
    required this.occurrences,
    required this.conflicts,
    this.subtotal,
    this.discountAmount = 0,
    this.discountPercent = 0,
    this.serverCanConfirm,
  });

  final WeeklyBookingRequest request;
  final String timeEnd, quoteCode;
  final int totalPrice;
  final int? subtotal;
  final int discountAmount, discountPercent;
  final bool? serverCanConfirm;
  final List<PricedBookingDay> occurrences;
  final Set<String> conflicts;

  int get includedCount =>
      occurrences
          .where(
            (day) =>
                day.included &&
                (serverCanConfirm != null || !conflicts.contains(day.date)),
          )
          .length;
  bool get canBook =>
      serverCanConfirm ?? (conflicts.isEmpty && occurrences.length >= 2);

  factory RecurringBookingPreview.fromJson(Map<String, dynamic> json) {
    return RecurringBookingPreview(
      request: WeeklyBookingRequest(
        clubId: json['clubId'] as int,
        fieldName: json['fieldName'] as String,
        firstDate: json['firstDate'] as String,
        untilDate: json['untilDate'] as String,
        timeStart: json['timeStart'] as String,
        durationMinutes: json['durationMinutes'] as int,
        conflictStrategy: json['conflictStrategy'] as String? ?? 'STRICT',
        fieldAssignments: {
          for (final raw in (json['occurrences'] as List).whereType<Map>())
            if (raw['status'] == 'SWITCHED' &&
                raw['assignedFieldName'] is String)
              raw['date'] as String: raw['assignedFieldName'] as String,
        },
      ),
      timeEnd: json['timeEnd'] as String,
      totalPrice: json['totalPrice'] as int,
      subtotal: (json['subtotal'] as num?)?.toInt(),
      discountAmount: (json['discountAmount'] as num?)?.toInt() ?? 0,
      discountPercent: (json['discountPercent'] as num?)?.toInt() ?? 0,
      serverCanConfirm: json['canConfirm'] as bool?,
      quoteCode: json['quoteCode'] as String,
      occurrences:
          (json['occurrences'] as List)
              .cast<Map<String, dynamic>>()
              .map(
                (day) => PricedBookingDay(
                  day['date'] as String,
                  day['totalPrice'] as int,
                  fieldName: day['assignedFieldName'] as String?,
                  timeStart: day['timeStart'] as String?,
                  timeEnd: day['timeEnd'] as String?,
                  status: day['status'] as String?,
                  included: day['included'] as bool? ?? true,
                  baseAmount: (day['baseAmount'] as num?)?.toInt(),
                  discountAmount: (day['discountAmount'] as num?)?.toInt() ?? 0,
                  alternatives:
                      (day['alternatives'] as List?)?.cast<String>() ??
                      const [],
                  conflictingIntervals:
                      (day['conflictingIntervals'] as List?)
                          ?.map((v) => '${v['timeStart']}–${v['timeEnd']}')
                          .toList() ??
                      const [],
                ),
              )
              .toList(),
      conflicts: (json['conflicts'] as List).cast<String>().toSet(),
    );
  }
}

class PricedBookingDay {
  const PricedBookingDay(
    this.date,
    this.totalPrice, {
    this.fieldName,
    this.timeStart,
    this.timeEnd,
    this.status,
    this.included = true,
    this.baseAmount,
    this.discountAmount = 0,
    this.alternatives = const [],
    this.conflictingIntervals = const [],
  });

  final String date;
  final int totalPrice;
  final String? fieldName, timeStart, timeEnd, status;
  final bool included;
  final int? baseAmount;
  final int discountAmount;
  final List<String> alternatives, conflictingIntervals;
}

class RecurringBookingReceipt {
  const RecurringBookingReceipt(this.id, this.bookingIds);

  final String id;
  final List<int> bookingIds;

  factory RecurringBookingReceipt.fromJson(Map<String, dynamic> json) {
    final ids =
        (json['bookings'] as List)
            .cast<Map<String, dynamic>>()
            .map((booking) => booking['bookingId'] as int)
            .toList();
    if (ids.length < 2 || ids.any((id) => id <= 0)) {
      throw const FormatException('Chuỗi đặt sân thiếu mã đơn');
    }
    return RecurringBookingReceipt(json['id'] as String, ids);
  }
}
