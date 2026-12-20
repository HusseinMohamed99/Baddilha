import 'dart:convert';

/// A real, portable backup of Baddilha's on-device data.
///
/// Only local preferences/history/draft are included — never the
/// account id, tokens, or anything from Firestore (ads, chats and
/// requests live on the server and come back with sign-in). The file
/// is plain JSON so the user can inspect it; importing validates
/// every field and shows a preview before anything is written.
class BaddilhaBackup {
  const BaddilhaBackup({
    required this.exportedAt,
    required this.appVersion,
    this.languageCode,
    this.themeMode,
    this.searchHistory = const [],
    this.recentlyViewed = const [],
    this.adDraft,
    this.onboardingDone = false,
  });

  static const String formatId = 'baddilha-backup';
  static const int formatVersion = 1;
  static const int maxBytes = 2 * 1024 * 1024;

  final DateTime exportedAt;
  final String appVersion;
  final String? languageCode;
  final String? themeMode;
  final List<String> searchHistory;
  final List<String> recentlyViewed;
  final String? adDraft;
  final bool onboardingDone;

  int get itemCount =>
      searchHistory.length +
      recentlyViewed.length +
      (adDraft == null || adDraft!.isEmpty ? 0 : 1);

  Map<String, dynamic> toJson() => {
        'format': formatId,
        'version': formatVersion,
        'exportedAt': exportedAt.toUtc().toIso8601String(),
        'appVersion': appVersion,
        if (languageCode != null) 'languageCode': languageCode,
        if (themeMode != null) 'themeMode': themeMode,
        'searchHistory': searchHistory,
        'recentlyViewed': recentlyViewed,
        if (adDraft != null && adDraft!.isNotEmpty) 'adDraft': adDraft,
        'onboardingDone': onboardingDone,
      };

  List<int> encode() => utf8.encode(
        const JsonEncoder.withIndent('  ').convert(toJson()),
      );

  String get fileName {
    final d = exportedAt.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return 'baddilha-backup-${d.year}${two(d.month)}${two(d.day)}'
        '-${two(d.hour)}${two(d.minute)}.json';
  }

  /// Parses and validates [bytes]; throws [FormatException] with a
  /// plain reason on anything that is not a Baddilha backup.
  static BaddilhaBackup decode(List<int> bytes) {
    if (bytes.isEmpty) throw const FormatException('empty file');
    if (bytes.length > maxBytes) {
      throw const FormatException('backup file is too large');
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(bytes));
    } catch (_) {
      throw const FormatException('not a JSON backup file');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('not a Baddilha backup');
    }
    if (decoded['format'] != formatId) {
      throw const FormatException('not a Baddilha backup');
    }
    final version = decoded['version'];
    if (version is! int || version < 1 || version > formatVersion) {
      throw const FormatException('unsupported backup version');
    }
    final map = decoded;
    List<String> strings(String key, int cap) {
      final raw = map[key];
      if (raw == null) return const [];
      if (raw is! List) throw FormatException('$key is not a list');
      return raw
          .map((e) => e.toString())
          .where((e) => e.isNotEmpty && e.length <= 500)
          .take(cap)
          .toList();
    }

    final language = decoded['languageCode']?.toString();
    final theme = decoded['themeMode']?.toString();
    final draft = decoded['adDraft']?.toString();
    return BaddilhaBackup(
      exportedAt: DateTime.tryParse(decoded['exportedAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      appVersion: decoded['appVersion']?.toString() ?? '',
      languageCode: (language == 'ar' || language == 'en') ? language : null,
      themeMode:
          const {'light', 'dark', 'system'}.contains(theme) ? theme : null,
      searchHistory: strings('searchHistory', 10),
      recentlyViewed: strings('recentlyViewed', 20),
      adDraft: (draft == null || draft.isEmpty || draft.length > 200000)
          ? null
          : draft,
      onboardingDone: decoded['onboardingDone'] == true,
    );
  }
}
