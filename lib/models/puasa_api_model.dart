import 'dart:convert';

/// Model untuk detail informasi tanggal Hijriah dari API
class HijriDateInfo {
  final int year;
  final int month;
  final int day;
  final String monthName;
  final String formatted;

  const HijriDateInfo({
    required this.year,
    required this.month,
    required this.day,
    required this.monthName,
    required this.formatted,
  });

  factory HijriDateInfo.fromJson(Map<String, dynamic> json) {
    return HijriDateInfo(
      year: json['year'] is int ? json['year'] : int.tryParse(json['year']?.toString() ?? '1448') ?? 1448,
      month: json['month'] is int ? json['month'] : int.tryParse(json['month']?.toString() ?? '1') ?? 1,
      day: json['day'] is int ? json['day'] : int.tryParse(json['day']?.toString() ?? '1') ?? 1,
      monthName: json['month_name']?.toString() ?? '',
      formatted: json['formatted']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'year': year,
        'month': month,
        'day': day,
        'month_name': monthName,
        'formatted': formatted,
      };
}

/// Model untuk informasi spesifik puasa (nama, keutamaan, kategori)
class PuasaItemDetail {
  final String slug;
  final String nama;
  final String kategori;
  final String keutamaan;

  const PuasaItemDetail({
    required this.slug,
    required this.nama,
    required this.kategori,
    required this.keutamaan,
  });

  factory PuasaItemDetail.fromJson(Map<String, dynamic> json) {
    return PuasaItemDetail(
      slug: json['slug']?.toString() ?? '',
      nama: json['nama']?.toString() ?? '',
      kategori: json['kategori']?.toString() ?? 'sunnah',
      keutamaan: json['keutamaan']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'slug': slug,
        'nama': nama,
        'kategori': kategori,
        'keutamaan': keutamaan,
      };
}

/// Model untuk informasi puasa terdekat
class PuasaTerdekatInfo {
  final String tanggalMasehi;
  final String hari;
  final String hijri;
  final int selisihHari;
  final List<PuasaItemDetail> puasa;

  const PuasaTerdekatInfo({
    required this.tanggalMasehi,
    required this.hari,
    required this.hijri,
    required this.selisihHari,
    required this.puasa,
  });

  factory PuasaTerdekatInfo.fromJson(Map<String, dynamic> json) {
    final list = json['puasa'] as List? ?? [];
    return PuasaTerdekatInfo(
      tanggalMasehi: json['tanggal_masehi']?.toString() ?? '',
      hari: json['hari']?.toString() ?? '',
      hijri: json['hijri']?.toString() ?? '',
      selisihHari: json['selisih_hari'] is int
          ? json['selisih_hari']
          : int.tryParse(json['selisih_hari']?.toString() ?? '0') ?? 0,
      puasa: list.map((e) => PuasaItemDetail.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'tanggal_masehi': tanggalMasehi,
        'hari': hari,
        'hijri': hijri,
        'selisih_hari': selisihHari,
        'puasa': puasa.map((e) => e.toJson()).toList(),
      };
}

/// Model Kalender Hari Ini dari https://api.ahmadsanusi.com/v1/kalender/hari-ini
class KalenderHariIniData {
  final String tanggalMasehi;
  final String hari;
  final HijriDateInfo hijri;
  final bool bolehPuasa;
  final List<PuasaItemDetail> puasa;
  final PuasaTerdekatInfo? puasaTerdekat;

  const KalenderHariIniData({
    required this.tanggalMasehi,
    required this.hari,
    required this.hijri,
    required this.bolehPuasa,
    required this.puasa,
    this.puasaTerdekat,
  });

  factory KalenderHariIniData.fromJson(Map<String, dynamic> json) {
    final hariIni = json['hari_ini'] as Map<String, dynamic>? ?? json;
    final puasaList = (hariIni['puasa'] as List? ?? []);
    final terdekatJson = json['puasa_terdekat'] as Map<String, dynamic>?;

    return KalenderHariIniData(
      tanggalMasehi: hariIni['tanggal_masehi']?.toString() ?? '',
      hari: hariIni['hari']?.toString() ?? '',
      hijri: HijriDateInfo.fromJson(hariIni['hijri'] as Map<String, dynamic>? ?? {}),
      bolehPuasa: hariIni['boleh_puasa'] != false,
      puasa: puasaList.map((e) => PuasaItemDetail.fromJson(e as Map<String, dynamic>)).toList(),
      puasaTerdekat: terdekatJson != null ? PuasaTerdekatInfo.fromJson(terdekatJson) : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'hari_ini': {
          'tanggal_masehi': tanggalMasehi,
          'hari': hari,
          'hijri': hijri.toJson(),
          'boleh_puasa': bolehPuasa,
          'puasa': puasa.map((e) => e.toJson()).toList(),
        },
        if (puasaTerdekat != null) 'puasa_terdekat': puasaTerdekat!.toJson(),
      };
}

/// Model Item Jadwal Puasa Bulan Berjalan dari https://api.ahmadsanusi.com/v1/kalender/puasa
class JadwalPuasaDayItem {
  final String tanggalMasehi;
  final String hari;
  final HijriDateInfo? hijri;
  final bool bolehPuasa;
  final List<PuasaItemDetail> puasa;

  const JadwalPuasaDayItem({
    required this.tanggalMasehi,
    required this.hari,
    this.hijri,
    required this.bolehPuasa,
    required this.puasa,
  });

  DateTime? get date => DateTime.tryParse(tanggalMasehi);

  factory JadwalPuasaDayItem.fromJson(Map<String, dynamic> json) {
    final pList = (json['puasa'] as List? ?? []);
    return JadwalPuasaDayItem(
      tanggalMasehi: json['tanggal_masehi']?.toString() ?? '',
      hari: json['hari']?.toString() ?? '',
      hijri: json['hijri'] is Map<String, dynamic>
          ? HijriDateInfo.fromJson(json['hijri'] as Map<String, dynamic>)
          : null,
      bolehPuasa: json['boleh_puasa'] != false,
      puasa: pList.map((e) => PuasaItemDetail.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'tanggal_masehi': tanggalMasehi,
        'hari': hari,
        if (hijri != null) 'hijri': hijri!.toJson(),
        'boleh_puasa': bolehPuasa,
        'puasa': puasa.map((e) => e.toJson()).toList(),
      };
}
