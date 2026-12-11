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

  /// Mengambil rekomendasi surah berdasarkan tanggal kalender perangkat lokal
  static QuranDailyRecommendation getForDate(DateTime date) {
    switch (date.weekday) {
      case DateTime.monday: // 1 - Senin: Surah Ar-Rahman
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
      case DateTime.tuesday: // 2 - Selasa: Surah Ad-Dukhan
        return const QuranDailyRecommendation(
          dayOfWeek: DateTime.tuesday,
          dayName: 'Selasa',
          surahNumber: 44,
          surahName: 'Ad-Dukhan',
          surahTranslation: 'Kabut',
          totalVerses: 59,
          keutamaan:
              'Mengingatkan kebesaran wahyu Allah di malam penuh berkah serta janji ampunan dan rahmat bagi orang-orang beriman.',
          hadithReference: 'HR. At-Tirmidzi',
        );
      case DateTime.wednesday: // 3 - Rabu: Surah Al-Waqiah
        return const QuranDailyRecommendation(
          dayOfWeek: DateTime.wednesday,
          dayName: 'Rabu',
          surahNumber: 56,
          surahName: 'Al-Waqiah',
          surahTranslation: 'Hari Kiamat',
          totalVerses: 96,
          keutamaan:
              'Dianjurkan dibaca untuk melapangkan pintu rezeki, meneguhkan tawakal, dan mengingat kebesaran hari pembalasan.',
          hadithReference: 'HR. Ibnu Asakir',
        );
      case DateTime.thursday: // 4 - Kamis: Surah Yasin
        return const QuranDailyRecommendation(
          dayOfWeek: DateTime.thursday,
          dayName: 'Kamis',
          surahNumber: 36,
          surahName: 'Yasin',
          surahTranslation: 'Yasin',
          totalVerses: 83,
          keutamaan:
              'Jantungnya Al-Qur\'an, membacanya mendatangkan ketenangan hati, pahala berlipat, dan kebaikan hidup.',
          hadithReference: 'HR. At-Tirmidzi & Ad-Darimi',
        );
      case DateTime.friday: // 5 - Jumat: Surah Al-Kahfi
        return const QuranDailyRecommendation(
          dayOfWeek: DateTime.friday,
          dayName: 'Jumat',
          surahNumber: 18,
          surahName: 'Al-Kahfi',
          surahTranslation: 'Penghuni Gua',
          totalVerses: 110,
          keutamaan:
              'Barangsiapa membaca Surah Al-Kahfi pada hari Jumat, niscaya akan dipancarkan cahaya baginya antara dua Jumat.',
          hadithReference: 'HR. An-Nasa\'i, Al-Baihaqi & Al-Hakim',
        );
      case DateTime.saturday: // 6 - Sabtu: Surah Al-Hasyr
        return const QuranDailyRecommendation(
          dayOfWeek: DateTime.saturday,
          dayName: 'Sabtu',
          surahNumber: 59,
          surahName: 'Al-Hasyr',
          surahTranslation: 'Pengusiran',
          totalVerses: 24,
          keutamaan:
              'Memuat ayat-ayat agung Asmaul Husna di akhir surah yang menumbuhkan ketakwaan, dzikir, dan pengharapan rahmat Allah.',
          hadithReference: 'HR. At-Tirmidzi & Ahmad',
        );
      case DateTime.sunday: // 7 - Minggu: Surah Al-Mulk
      default:
        return const QuranDailyRecommendation(
          dayOfWeek: DateTime.sunday,
          dayName: 'Minggu',
          surahNumber: 67,
          surahName: 'Al-Mulk',
          surahTranslation: 'Kerajaan',
          totalVerses: 30,
          keutamaan:
              'Surah pembela dan penyelamat dari siksa kubur, yang terus memohonkan ampunan hingga pembacanya diampuni Allah.',
          hadithReference: 'HR. Abu Dawud, At-Tirmidzi & An-Nasa\'i',
        );
    }
  }
}
