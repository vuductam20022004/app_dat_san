class PriceRange {
  final String nameField;
  final String timeRange;
  final int price;

  PriceRange({required this.nameField, required this.timeRange, required this.price});

  factory PriceRange.fromJson(Map<String, dynamic> json) {
    return PriceRange(
      nameField: json['nameField'],
      timeRange: json['timeRange'],
      price: json['price'],
    );
  }
}
