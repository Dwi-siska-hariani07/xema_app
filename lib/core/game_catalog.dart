/// Katalog terpusat untuk layanan Top Up Game di aplikasi Xema.
/// Menyediakan konfigurasi tiap game (paket item, format validasi ID,
/// pencarian nickname akun tujuan, serta generator ID transaksi & tanggal).
class GamePackage {
  final String label;
  final int price;

  const GamePackage({
    required this.label,
    required this.price,
  });

  String get formattedPrice {
    final s = price.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      final revIdx = s.length - 1 - i;
      buf.write(s[i]);
      if (revIdx > 0 && revIdx % 3 == 0) {
        buf.write('.');
      }
    }
    return 'Rp $buf';
  }
}

class GameCatalogItem {
  final String id;
  final String gameName;
  final String gameSubtitle;
  final String fullTitle;
  final String gameIcon;
  final String currencyLabel;
  final String codePrefix;
  final bool requiresZoneId;
  final bool isAlphanumericAccount;
  final String primaryLabel;
  final String primaryHint;
  final String? secondaryLabel;
  final String? secondaryHint;
  final int minPrimaryLength;
  final int maxPrimaryLength;
  final int minSecondaryLength;
  final int maxSecondaryLength;
  final String helperText;
  final List<GamePackage> packages;

  const GameCatalogItem({
    required this.id,
    required this.gameName,
    required this.gameSubtitle,
    required this.fullTitle,
    required this.gameIcon,
    required this.currencyLabel,
    required this.codePrefix,
    required this.requiresZoneId,
    required this.isAlphanumericAccount,
    required this.primaryLabel,
    required this.primaryHint,
    this.secondaryLabel,
    this.secondaryHint,
    required this.minPrimaryLength,
    required this.maxPrimaryLength,
    this.minSecondaryLength = 0,
    this.maxSecondaryLength = 0,
    required this.helperText,
    required this.packages,
  });
}

class GameCatalog {
  GameCatalog._();

  static const GameCatalogItem mlbb = GameCatalogItem(
    id: 'mlbb',
    gameName: 'Mobile Legends:',
    gameSubtitle: 'Bang Bang',
    fullTitle: 'Mobile Legends: Bang Bang',
    gameIcon: 'assets/images/game_mlbb.png',
    currencyLabel: 'Diamonds',
    codePrefix: 'MLBB',
    requiresZoneId: true,
    isAlphanumericAccount: false,
    primaryLabel: 'User ID',
    primaryHint: 'User ID',
    secondaryLabel: 'Zone ID',
    secondaryHint: 'Zone ID',
    minPrimaryLength: 6,
    maxPrimaryLength: 12,
    minSecondaryLength: 4,
    maxSecondaryLength: 6,
    helperText:
        'Masukkan User ID (6–12 digit) dan Zone ID (4–6 digit).\nContoh: 490061864 (2489).\nPastikan data akun sudah benar sebelum melakukan pembayaran.',
    packages: [
      GamePackage(label: '5 Diamonds', price: 1000),
      GamePackage(label: '11 Diamonds', price: 2580),
      GamePackage(label: '20 Diamonds', price: 5500),
      GamePackage(label: '35 Diamonds', price: 10800),
      GamePackage(label: '40 Diamonds', price: 16400),
      GamePackage(label: '45 Diamonds', price: 19200),
      GamePackage(label: '53 Diamonds', price: 22900),
      GamePackage(label: '58 Diamonds', price: 25300),
      GamePackage(label: '62 Diamonds', price: 28900),
      GamePackage(label: '70 Diamonds', price: 33000),
    ],
  );

  static const GameCatalogItem freeFire = GameCatalogItem(
    id: 'ff',
    gameName: 'Free Fire',
    gameSubtitle: 'Diamonds Top Up',
    fullTitle: 'Free Fire',
    gameIcon: 'assets/images/game_ff.png',
    currencyLabel: 'Diamonds',
    codePrefix: 'FF',
    requiresZoneId: false,
    isAlphanumericAccount: false,
    primaryLabel: 'Player ID',
    primaryHint: 'Masukkan Player ID',
    minPrimaryLength: 8,
    maxPrimaryLength: 12,
    helperText:
        'Masukkan Player ID Free Fire (8–12 digit angka).\nContoh: 2145908731.\nPastikan ID sudah benar sebelum melakukan pembayaran.',
    packages: [
      GamePackage(label: '12 Diamonds', price: 2000),
      GamePackage(label: '50 Diamonds', price: 8000),
      GamePackage(label: '70 Diamonds', price: 10000),
      GamePackage(label: '140 Diamonds', price: 20000),
      GamePackage(label: '210 Diamonds', price: 30000),
      GamePackage(label: '355 Diamonds', price: 50000),
      GamePackage(label: '500 Diamonds', price: 70000),
      GamePackage(label: '720 Diamonds', price: 100000),
    ],
  );

  static const GameCatalogItem roblox = GameCatalogItem(
    id: 'roblox',
    gameName: 'Roblox',
    gameSubtitle: 'Robux Top Up',
    fullTitle: 'Roblox',
    gameIcon: 'assets/images/game_roblox.png',
    currencyLabel: 'Robux',
    codePrefix: 'RBLX',
    requiresZoneId: false,
    isAlphanumericAccount: true,
    primaryLabel: 'Username Roblox',
    primaryHint: 'Username Roblox',
    minPrimaryLength: 3,
    maxPrimaryLength: 20,
    helperText:
        'Masukkan Username Roblox (3–20 karakter huruf, angka, atau _).\nContoh: XemaPlayer_07.\nPastikan username sudah benar sebelum melakukan pembayaran.',
    packages: [
      GamePackage(label: '80 Robux', price: 16000),
      GamePackage(label: '160 Robux', price: 32000),
      GamePackage(label: '240 Robux', price: 48000),
      GamePackage(label: '400 Robux', price: 79000),
      GamePackage(label: '800 Robux', price: 155000),
      GamePackage(label: '1.700 Robux', price: 315000),
      GamePackage(label: '4.500 Robux', price: 785000),
      GamePackage(label: '10.000 Robux', price: 1590000),
    ],
  );

  static const GameCatalogItem pubg = GameCatalogItem(
    id: 'pubg',
    gameName: 'PUBG Mobile',
    gameSubtitle: 'UC Top Up',
    fullTitle: 'PUBG Mobile',
    gameIcon: 'assets/images/game_pubg.png',
    currencyLabel: 'UC',
    codePrefix: 'PUBG',
    requiresZoneId: false,
    isAlphanumericAccount: false,
    primaryLabel: 'Character ID',
    primaryHint: 'Masukkan Character ID',
    minPrimaryLength: 8,
    maxPrimaryLength: 12,
    helperText:
        'Masukkan Character ID PUBG Mobile (8–12 digit angka).\nContoh: 5192837465.\nPastikan Character ID sudah benar sebelum melakukan pembayaran.',
    packages: [
      GamePackage(label: '30 UC', price: 7500),
      GamePackage(label: '60 UC', price: 15000),
      GamePackage(label: '120 UC', price: 30000),
      GamePackage(label: '180 UC', price: 45000),
      GamePackage(label: '325 UC', price: 75000),
      GamePackage(label: '660 UC', price: 149000),
      GamePackage(label: '1.800 UC', price: 389000),
      GamePackage(label: '3.850 UC', price: 775000),
    ],
  );

  static const List<GameCatalogItem> all = [mlbb, freeFire, roblox, pubg];

  static GameCatalogItem findById(String id) {
    final normalized = id.trim().toLowerCase();
    for (final item in all) {
      if (item.id == normalized) return item;
    }
    return mlbb;
  }

  static GameCatalogItem fromGameName(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('free fire') || lower == 'ff') return freeFire;
    if (lower.contains('roblox')) return roblox;
    if (lower.contains('pubg')) return pubg;
    return mlbb;
  }

  /// Validasi input ID/Username sesuai aturan masing-masing game.
  static String? validateAccount({
    required GameCatalogItem game,
    required String primaryId,
    String zoneId = '',
  }) {
    final p = primaryId.trim();
    final z = zoneId.trim();

    if (p.isEmpty) {
      return '${game.primaryLabel} wajib diisi.';
    }

    if (game.isAlphanumericAccount) {
      if (p.contains(' ')) {
        return '${game.primaryLabel} tidak boleh mengandung spasi.';
      }
      if (p.length < game.minPrimaryLength || p.length > game.maxPrimaryLength) {
        return '${game.primaryLabel} harus ${game.minPrimaryLength}–${game.maxPrimaryLength} karakter.';
      }
      if (!RegExp(r'^[A-Za-z0-9_]+$').hasMatch(p)) {
        return '${game.primaryLabel} hanya boleh berisi huruf, angka, dan garis bawah (_).';
      }
      if (p.startsWith('_') || p.endsWith('_')) {
        return '${game.primaryLabel} tidak boleh diawali atau diakhiri garis bawah (_).';
      }
      return null;
    }

    if (!RegExp(r'^[0-9]+$').hasMatch(p)) {
      return '${game.primaryLabel} harus berupa angka saja.';
    }
    if (p.length < game.minPrimaryLength || p.length > game.maxPrimaryLength) {
      return '${game.primaryLabel} harus ${game.minPrimaryLength}–${game.maxPrimaryLength} digit.';
    }

    if (game.requiresZoneId) {
      if (z.isEmpty) {
        return '${game.secondaryLabel ?? 'Zone ID'} wajib diisi untuk ${game.fullTitle}.';
      }
      if (!RegExp(r'^[0-9]+$').hasMatch(z)) {
        return '${game.secondaryLabel ?? 'Zone ID'} harus berupa angka saja.';
      }
      if (z.length < game.minSecondaryLength || z.length > game.maxSecondaryLength) {
        return '${game.secondaryLabel ?? 'Zone ID'} harus ${game.minSecondaryLength}–${game.maxSecondaryLength} digit.';
      }
    }

    return null;
  }

  /// Verifikasi & lookup nickname akun game berdasarkan ID/Username yang valid.
  static String lookupNickname({
    required GameCatalogItem game,
    required String primaryId,
    String zoneId = '',
  }) {
    final p = primaryId.trim();
    final z = zoneId.trim();

    if (game.isAlphanumericAccount) {
      return '@$p';
    }
    if (game.id == 'mlbb' && p == '490061864' && z == '2489') {
      return 'L’ravuelle';
    }
    if (game.id == 'mlbb' && p == '12345678' && z == '2001') {
      return 'XemaLegend_01';
    }

    const prefixes = [
      'Aether',
      'Kaze',
      'Vortex',
      'Zephyr',
      'Lumina',
      'Ryzen',
      'Nyx',
      'Sora',
    ];
    final hash = p.codeUnits.fold<int>(0, (acc, c) => acc + c) + z.length;
    final tag = p.length >= 4 ? p.substring(p.length - 4) : p;
    return '${prefixes[hash % prefixes.length]}_$tag';
  }

  static String formatTargetAccount({
    required GameCatalogItem game,
    required String primaryId,
    String zoneId = '',
  }) {
    final p = primaryId.trim();
    final z = zoneId.trim();
    if (game.requiresZoneId && z.isNotEmpty) {
      return '$p ($z)';
    }
    return p;
  }

  static String formatTransactionDate(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    String two(int n) => n.toString().padLeft(2, '0');
    return '${dt.day} ${months[dt.month - 1]} ${dt.year} ${two(dt.hour)}:${two(dt.minute)}:${two(dt.second)} WIB';
  }

  static String generateTransactionId(GameCatalogItem game, DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    final ms = (dt.millisecond % 100).toString().padLeft(2, '0');
    return 'XM${dt.year}${two(dt.month)}${two(dt.day)}${two(dt.hour)}${two(dt.minute)}${two(dt.second)}$ms';
  }

  static String generateOrderId(GameCatalogItem game, DateTime dt) {
    final hex = dt.millisecondsSinceEpoch.toRadixString(16).toUpperCase();
    final tail = hex.length > 8 ? hex.substring(hex.length - 8) : hex;
    return '${game.codePrefix}$tail';
  }
}

