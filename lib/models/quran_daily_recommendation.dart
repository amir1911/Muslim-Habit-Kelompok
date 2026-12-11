/// Model Rekomendasi Bacaan Surah Berdasarkan Hari
class QuranDailyRecommendation {
  final int dayOfWeek; // 1 = Monday, 7 = Sunday
  final String dayName;
  final int surahNumber;
  final String surahName;
  final String surahTranslation;
  final int totalVerses;
  final String keutamaan;
  final String hadithReference;

  const QuranDailyRecommendation({
    required this.dayOfWeek,
    required this.dayName,
    required this.surahNumber,
    required this.surahName,
    required this.surahTranslation,
    required this.totalVerses,
    required this.keutamaan,
    required this.hadithReference,
  });

  /// Mengambil rekomendasi surah berdasarkan tanggal kalender perangkat
  static QuranDailyRecommendation getForDate(DateTime date) {
    switch (date.weekday) {
      case DateTime.friday: // 5 - Khusus Hari Jumat selalu Surah Al-Kahf
        return const QuranDailyRecommendation(
          dayOfWeek: DateTime.friday,
          dayName: 'Jumat',
          surahNumber: 18,
          surahName: 'Al-Kahf',
          surahTranslation: 'Penghuni Gua',
          totalVerses: 110,
          keutamaan:
              'Barangsiapa membaca Surah Al-Kahf pada hari Jumat, niscaya akan dipancarkan cahaya baginya antara dua Jumat.',
          hadithReference: 'HR. An-Nasa\'i, Al-Baihaqi & Al-Hakim',
        );
      case DateTime.monday: // 1
        return const QuranDailyRecommendation(
          dayOfWeek: DateTime.monday,
          dayName: 'Senin',
          surahNumber: 55,
          surahName: 'Ar-Rahman',
          surahTranslation: 'Yang Maha Pengasih',
          totalVerses: 78,
          keutamaan:
              'Dikenal sebagai Arus Al-Qur\'an (Pengantin Al-Qur\'an), mengingatkan limpahan nikmat dan karunia Allah bagi hamba-Nya.',
          hadithReference: 'HR. Al-Baihaqi',
        );
      case DateTime.tuesday: // 2
        return const QuranDailyRecommendation(
          dayOfWeek: DateTime.tuesday,
          dayName: 'Selasa',
          surahNumber: 56,
          surahName: 'Al-Waqi\'ah',
          surahTranslation: 'Hari Kiamat',
          totalVerses: 96,
          keutamaan:
              'Dianjurkan dibaca untuk melapangkan pintu rezeki, meneguhkan tawakal, dan mengingat kebesaran hari pembalasan.',
          hadithReference: 'HR. Ibnu Asakir',
        );
      case DateTime.wednesday: // 3
        return const QuranDailyRecommendation(
          dayOfWeek: DateTime.wednesday,
          dayName: 'Rabu',
          surahNumber: 36,
          surahName: 'Yasin',
          surahTranslation: 'Yasin',
          totalVerses: 83,
          keutamaan:
              'Jantungnya Al-Qur\'an, membacanya mendatangkan ketenangan hati, pahala berlipat, dan kebaikan hidup.',
          hadithReference: 'HR. At-Tirmidzi & Ad-Darimi',
        );
      case DateTime.thursday: // 4
        return const QuranDailyRecommendation(
          dayOfWeek: DateTime.thursday,
          dayName: 'Kamis',
          surahNumber: 67,
          surahName: 'Al-Mulk',
          surahTranslation: 'Kerajaan',
          totalVerses: 30,
          keutamaan:
              'Surah pembela dan penyelamat dari siksa kubur, yang terus memohonkan ampunan hingga pembacanya diampuni Allah.',
          hadithReference: 'HR. Abu Dawud, At-Tirmidzi & An-Nasa\'i',
        );
      case DateTime.saturday: // 6
        return const QuranDailyRecommendation(
          dayOfWeek: DateTime.saturday,
          dayName: 'Sabtu',
          surahNumber: 32,
          surahName: 'As-Sajdah',
          surahTranslation: 'Sujud',
          totalVerses: 30,
          keutamaan:
              'Membimbing manusia merenungi penciptaan, keagungan wahyu Ilahi, dan kebahagiaan hakiki penghuni surga.',
          hadithReference: 'HR. Ahmad & At-Tirmidzi',
        );
      case DateTime.sunday: // 7
      default:
        return const QuranDailyRecommendation(
          dayOfWeek: DateTime.sunday,
          dayName: 'Minggu',
          surahNumber: 112,
          surahName: 'Al-Ikhlas',
          surahTranslation: 'Keesaan Allah',
          totalVerses: 4,
          keutamaan:
              'Surah yang sebanding dengan sepertiga Al-Qur\'an dalam memurnikan tauhid dan mengagungkan nama Allah.',
          hadithReference: 'HR. Bukhari & Muslim',
        );
    }
  }
}
