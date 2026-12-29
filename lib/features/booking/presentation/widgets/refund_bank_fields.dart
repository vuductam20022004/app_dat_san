import 'package:flutter/material.dart';

class RefundBankFields extends StatelessWidget {
  const RefundBankFields({
    super.key,
    required this.bank,
    required this.account,
    required this.name,
  });
  final TextEditingController bank, account, name;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      TextFormField(
        controller: bank,
        maxLength: 30,
        decoration: const InputDecoration(
          labelText: 'Ngân hàng (mã hoặc tên viết tắt)',
          hintText: 'Ví dụ: MB, VCB, BIDV',
        ),
        validator:
            (v) =>
                v == null || v.trim().isEmpty
                    ? 'Nhập ngân hàng nhận tiền'
                    : null,
      ),
      TextFormField(
        controller: account,
        keyboardType: TextInputType.number,
        maxLength: 60,
        decoration: const InputDecoration(labelText: 'Số tài khoản'),
        validator:
            (v) =>
                v == null || !RegExp(r'^[0-9]{5,60}$').hasMatch(v.trim())
                    ? 'Nhập 5–60 chữ số, giữ số 0 ở đầu'
                    : null,
      ),
      TextFormField(
        controller: name,
        maxLength: 200,
        decoration: const InputDecoration(labelText: 'Tên chủ tài khoản'),
        validator:
            (v) =>
                v == null || v.trim().isEmpty ? 'Nhập tên chủ tài khoản' : null,
      ),
    ],
  );
}
