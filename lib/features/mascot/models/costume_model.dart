import 'dart:math' as math;
import 'package:flutter/material.dart';

// ============================================================================
// KONFIGURASI PATH GAMBAR AKSESORIS UNTA
// Ubah path di bawah ini jika file gambar diletakkan di lokasi berbeda.
// Pastikan gambar berformat PNG transparan.
// ============================================================================
class AccessoryPaths {
  /// Path gambar karakter dasar Nunu (PNG transparan 1219x1290)
  static const String nunuBase = 'assets/images/accessories/nunu.png';

  /// Path gambar Peci Islami Nunu (PNG transparan 1254x1254)
  static const String peciNunu = 'assets/images/accessories/pecinunu1.png';

  /// Path gambar Peci lama (untuk widget klasik)
  static const String peci = 'assets/images/accessories/peci.png';

  /// Path gambar Syal (PNG transparan melingkar di leher unta)
  static const String syal = 'assets/images/accessories/syal.png';

  /// Path gambar Lonceng (PNG transparan di leher unta)
  static const String lonceng = 'assets/images/accessories/lonceng.png';
}

/// Slot penempatan aksesoris pada karakter maskot Nunu.
/// Memisahkan layer agar beberapa aksesoris dapat dipasang bersamaan.
enum AccessorySlot {
  neck,
  body,
  head,
}

/// Konfigurasi posisi, skala, dan rotasi proporsional layer aksesoris
/// terhadap kanvas karakter dasar Nunu (`assets/images/accessories/nunu.png`).
class AccessoryLayerSpec {
  final String id;
  final AccessorySlot slot;
  final String assetPath;
  final double leftFactor;
  final double topFactor;
  final double widthFactor;
  final double heightFactor;
  final double rotationRad;
  final int zOrder;

  const AccessoryLayerSpec({
    required this.id,
    required this.slot,
    required this.assetPath,
    required this.leftFactor,
    required this.topFactor,
    required this.widthFactor,
    required this.heightFactor,
    this.rotationRad = 0.0,
    this.zOrder = 10,
  });

  /// Rasio aspek asli `nunu.png` (1219 / 1290)
  static const double baseAspectRatio = 1219.0 / 1290.0;

  /// Konfigurasi layer yang sudah terkalibrasi untuk `NunuPreview`.
  /// Tahap 1: Peci Islami (`pecinunu1.png`) pada kepala Nunu.
  /// Tahap selanjutnya: syal, lonceng, dan aksesoris tambahan lainnya.
  static const Map<String, AccessoryLayerSpec> registry = {
    'peci': AccessoryLayerSpec(
      id: 'peci',
      slot: AccessorySlot.head,
      assetPath: AccessoryPaths.peciNunu,
      leftFactor: 0.116,
      topFactor: -0.132,
      widthFactor: 0.50,
      heightFactor: 0.50,
      rotationRad: -8.0 * math.pi / 180.0,
      zOrder: 30,
    ),
  };

  static List<AccessoryLayerSpec> resolveEquipped(Iterable<String> equippedIds) {
    final layers = <AccessoryLayerSpec>[];
    for (final id in equippedIds) {
      final spec = registry[id];
      if (spec != null) layers.add(spec);
    }
    layers.sort((a, b) => a.zOrder.compareTo(b.zOrder));
    return layers;
  }
}

/// Tipe Aksesoris Maskot Unta
enum AccessoryType {
  peci,
  syal,
  lonceng,
}

/// Model Aksesoris Mandiri untuk Maskot Unta
class AccessoryModel {
  final String id;
  final String name;
  final String description;
  final AccessoryType type;
  final String imagePath;
  final IconData icon;
  final Color themeColor;
  final String? soundEffect;

  const AccessoryModel({
    required this.id,
    required this.name,
    required this.description,
    required this.type,
    required this.imagePath,
    required this.icon,
    this.themeColor = const Color(0xFF518427),
    this.soundEffect,
  });

  static const List<AccessoryModel> predefinedAccessories = [
    AccessoryModel(
      id: 'peci',
      name: 'Peci Islami',
      description: 'Peci putih dengan hiasan hijau dan ornamen emas di atas kepala.',
      type: AccessoryType.peci,
      imagePath: AccessoryPaths.peci,
      icon: Icons.brightness_auto_rounded,
      themeColor: Color(0xFF518427),
    ),
    AccessoryModel(
      id: 'syal',
      name: 'Syal Hijau',
      description: 'Syal hijau tua dengan ornamen emas melingkar di leher.',
      type: AccessoryType.syal,
      imagePath: AccessoryPaths.syal,
      icon: Icons.dry_cleaning_rounded,
      themeColor: Color(0xFF2E5714),
    ),
    AccessoryModel(
      id: 'lonceng',
      name: 'Lonceng Emas',
      description: 'Lonceng emas dengan tali cokelat terpasang di leher.',
      type: AccessoryType.lonceng,
      imagePath: AccessoryPaths.lonceng,
      icon: Icons.notifications_active_rounded,
      themeColor: Color(0xFFD4AF37),
      soundEffect: 'assets/audio/bel_tradisional.wav',
    ),
  ];

  static AccessoryModel? getById(String id) {
    try {
      return predefinedAccessories.firstWhere((a) => a.id == id);
    } catch (_) {
      return null;
    }
  }
}

/// Model Kostum Maskot Nunu
class CostumeModel {
  final String id;
  final String name;
  final String description;
  final int price;
  final String imagePath;
  final IconData? icon;
  final Color themeColor;

  const CostumeModel({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.imagePath,
    this.icon,
    this.themeColor = const Color(0xFF55822B),
  });

  static const List<CostumeModel> predefinedCostumes = [
    CostumeModel(
      id: 'normal',
      name: 'Normal',
      description: 'Kostum Defaul Unta',
      price: 0,
      imagePath: 'assets/images/mascot_standing.png',
      icon: Icons.pets_rounded,
      themeColor: Color(0xFF55822B),
    ),
    CostumeModel(
      id: 'sorban_emas',
      name: 'Sorban Emas',
      description: 'Tampil mewah dengan aksesoris spesial',
      price: 10,
      imagePath: 'assets/images/mascot_standing.png',
      icon: Icons.star_rounded,
      themeColor: Color(0xFFD4AF37),
    ),
    CostumeModel(
      id: 'jubah_zamrud',
      name: 'Jubah Zamrud',
      description: 'Kostum eksklusif untuk temanmu 🐪',
      price: 15,
      imagePath: 'assets/images/mascot_standing.png',
      icon: Icons.diamond_rounded,
      themeColor: Color(0xFF00A86B),
    ),
  ];

  static CostumeModel getById(String id) {
    return predefinedCostumes.firstWhere(
      (c) => c.id == id,
      orElse: () => predefinedCostumes.first,
    );
  }
}
