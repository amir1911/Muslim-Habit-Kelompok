/// Model untuk Hari Besar Islam & Nasional dari API Kalender
class HariBesarItem {
  final String date; // YYYY-MM-DD
  final String title;
  final bool isNationalHoliday;
  final String category; // 'islamic', 'nationalHoliday', 'memorial', etc.
  final String categoryLabel;

  const HariBesarItem({
    required this.date,
    required this.title,
    required this.isNationalHoliday,
    required this.category,
    required this.categoryLabel,
  });

  DateTime? get dateTime => DateTime.tryParse(date);

  bool get isIslamic =>
      category.toLowerCase() == 'islamic' ||
      categoryLabel.toLowerCase().contains('islam') ||
      title.toLowerCase().contains('islam') ||
      title.toLowerCase().contains('hijri') ||
      title.toLowerCase().contains('ramadhan') ||
      title.toLowerCase().contains('ramadan') ||
      title.toLowerCase().contains('idul') ||
      title.toLowerCase().contains('isra') ||
      title.toLowerCase().contains('maulid');

  factory HariBesarItem.fromJson(Map<String, dynamic> json) {
    return HariBesarItem(
      date: json['date']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      isNationalHoliday: json['is_national_holiday'] == true,
      category: json['category']?.toString() ?? '',
      categoryLabel: json['category_label']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'date': date,
        'title': title,
        'is_national_holiday': isNationalHoliday,
        'category': category,
        'category_label': categoryLabel,
      };
}
