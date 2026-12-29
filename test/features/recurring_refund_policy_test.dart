import 'package:app_dat_san_master/features/booking/data/models/recurring_booking.dart';
import 'package:app_dat_san_master/features/booking/presentation/widgets/recurring_booking_details.dart';
import 'package:app_dat_san_master/features/booking/data/refund_repository.dart';
import 'package:app_dat_san_master/features/booking/presentation/screens/refund_request_screen.dart';
import 'package:app_dat_san_master/features/admin/data/admin_finance_repository.dart';
import 'package:app_dat_san_master/features/admin/presentation/screens/admin_recurring_discounts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Refund extends RefundRepository {
  Map<String, String>? bank;
  @override
  Future<Map<String, dynamic>> detail(int id) async => {
    'id': 8,
    'amount': 95000,
    'status': bank == null ? 'NEEDS_INFO' : 'REQUESTED',
  };
  @override
  Future<void> updateBank(int id, Map<String, String> value) async {
    bank = value;
  }
}

class _Admin extends AdminFinanceRepository {
  int? changedClub, changedPercent;
  @override
  Future<List<Map<String, dynamic>>> recurringDiscounts() async => [
    {
      'clubId': 11,
      'clubName': 'CLB Một',
      'discountPercent': changedClub == 11 ? changedPercent : 5,
    },
    {'clubId': 22, 'clubName': 'CLB Hai', 'discountPercent': 5},
  ];
  @override
  Future<void> updateRecurringDiscount(int clubId, int percent) async {
    changedClub = clubId;
    changedPercent = percent;
  }
}

void main() {
  test('resolved quote preserves selected field, strategy and net price', () {
    final preview = RecurringBookingPreview.fromJson({
      'clubId': 1,
      'fieldName': 'A1',
      'firstDate': '2027-01-06',
      'untilDate': '2027-01-20',
      'timeStart': '19:00',
      'timeEnd': '20:00',
      'durationMinutes': 60,
      'totalPrice': 285000,
      'subtotal': 300000,
      'discountAmount': 15000,
      'discountPercent': 5,
      'quoteCode': 'resolved',
      'conflictStrategy': 'SWITCH_FIELD',
      'canConfirm': true,
      'conflicts': ['2027-01-13'],
      'occurrences': [
        {
          'date': '2027-01-06',
          'totalPrice': 95000,
          'included': true,
          'status': 'AVAILABLE',
          'assignedFieldName': 'A1',
        },
        {
          'date': '2027-01-13',
          'totalPrice': 95000,
          'included': true,
          'status': 'SWITCHED',
          'assignedFieldName': 'A2',
          'alternatives': ['A2'],
        },
        {
          'date': '2027-01-20',
          'totalPrice': 95000,
          'included': true,
          'status': 'AVAILABLE',
          'assignedFieldName': 'A1',
        },
      ],
    });
    expect(preview.canBook, isTrue);
    expect(
      preview.request.toJson(quoteCode: preview.quoteCode)['fieldAssignments'],
      {'2027-01-13': 'A2'},
    );
    expect(preview.discountAmount, 15000);
    expect(preview.includedCount, 3);
  });
  testWidgets(
    'conflict card shows three choices and busy date without hiding valid days',
    (tester) async {
      String? strategy;
      final preview = RecurringBookingPreview(
        request: const WeeklyBookingRequest(
          clubId: 1,
          fieldName: 'A1',
          firstDate: '2027-01-06',
          untilDate: '2027-01-13',
          timeStart: '19:00',
          durationMinutes: 60,
        ),
        timeEnd: '20:00',
        totalPrice: 95000,
        quoteCode: 'test',
        conflicts: {'2027-01-13'},
        occurrences: const [
          PricedBookingDay('2027-01-06', 95000),
          PricedBookingDay('2027-01-13', 0),
        ],
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: RecurringBookingDetails(
                preview: preview,
                expanded: true,
                onCancel: () {},
                onStrategyChanged: (v) => strategy = v,
              ),
            ),
          ),
        ),
      );
      expect(find.text('Không đặt lặp nữa'), findsOneWidget);
      expect(find.text('Đổi sân các buổi trùng'), findsOneWidget);
      expect(find.text('Bỏ các buổi trùng'), findsOneWidget);
      expect(find.text('Đã bận'), findsOneWidget);
      await tester.tap(find.text('Bỏ các buổi trùng'));
      expect(strategy, 'SKIP_CONFLICTS');
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'customer supplies recipient with leading zero before submitting refund bank info',
    (tester) async {
      final repo = _Refund();
      await tester.pumpWidget(
        MaterialApp(home: RefundRequestScreen(bookingId: 1, repository: repo)),
      );
      await tester.pumpAndSettle();
      final button = find.text('Gửi thông tin nhận tiền');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(repo.bank, isNull);
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'MB');
      await tester.enterText(fields.at(1), '00123456');
      await tester.enterText(fields.at(2), 'NGUYEN VAN A');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(repo.bank?['accountNo'], '00123456');
      expect(find.textContaining('Đang chờ sàn hoàn tiền'), findsOneWidget);
    },
  );
  testWidgets('admin changes percentage for the selected physical club only', (
    tester,
  ) async {
    final repo = _Admin();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: AdminRecurringDiscounts(repository: repo)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chỉnh ưu đãi').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '8');
    await tester.tap(find.text('Lưu mức giảm'));
    await tester.pumpAndSettle();
    expect(repo.changedClub, 11);
    expect(repo.changedPercent, 8);
    expect(find.text('CLB #22 · Giảm 5%'), findsOneWidget);
  });
}
