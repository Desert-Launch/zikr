import 'package:equatable/equatable.dart';

/// One bundled adhan entry, loaded from `assets/data/adhans.json`. Pure
/// metadata — the actual audio lives at [asset], a bundled MP3.
class MAdhan extends Equatable {
  const MAdhan({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.muezzinAr,
    required this.muezzinEn,
    required this.style,
    required this.asset,
    required this.isFajrDefault,
    required this.durationSeconds,
    this.fajrAsset = '',
    this.fajrDurationSeconds = 0,
    this.defaultForLocales = const [],
    this.noteAr,
    this.noteEn,
    this.fullUrl,
    this.sizeBytes = 0,
    this.checksumSha256,
    this.bundled = true,
    this.isDefault = false,
    this.license,
    this.author,
    this.sourceUrl,
  });

  factory MAdhan.fromJson(Map<String, dynamic> json) => MAdhan(
        id: json['id'] as String,
        nameAr: json['name_ar'] as String? ?? '',
        nameEn: json['name_en'] as String? ?? '',
        muezzinAr: json['muezzin_ar'] as String? ?? '',
        muezzinEn: json['muezzin_en'] as String? ?? '',
        style: json['style'] as String? ?? 'modern',
        asset: json['asset'] as String? ?? '',
        isFajrDefault: json['is_fajr_default'] as bool? ?? false,
        durationSeconds: json['duration_seconds'] as int? ?? 0,
        fajrAsset: json['fajr_asset'] as String? ?? '',
        fajrDurationSeconds: json['fajr_duration_seconds'] as int? ?? 0,
        defaultForLocales:
            (json['default_for_locales'] as List<dynamic>?)?.cast<String>() ?? const [],
        noteAr: json['note_ar'] as String?,
        noteEn: json['note_en'] as String?,
        fullUrl: json['full_url'] as String?,
        sizeBytes: json['size_bytes'] as int? ?? 0,
        checksumSha256: json['checksum_sha256'] as String?,
        bundled: json['bundled'] as bool? ?? (json['asset'] != null),
        isDefault: json['is_default'] as bool? ?? false,
        license: json['license'] as String?,
        author: json['author'] as String?,
        sourceUrl: json['source_url'] as String?,
      );

  final String id;
  final String nameAr;
  final String nameEn;
  final String muezzinAr;
  final String muezzinEn;

  /// The voice's name in [languageCode] — Arabic for `ar`, English otherwise,
  /// falling back to Arabic when the catalog has no English name.
  String nameFor(String languageCode) => languageCode == 'ar' || nameEn.isEmpty ? nameAr : nameEn;

  /// [muezzinAr] / [muezzinEn], chosen like [nameFor].
  String muezzinFor(String languageCode) => languageCode == 'ar' || muezzinEn.isEmpty ? muezzinAr : muezzinEn;
  final String style;
  final String asset;
  final bool isFajrDefault;
  final int durationSeconds;

  /// The Fajr recording of this same voice — the one that carries
  /// «الصلاة خير من النوم», which the daytime adhan omits. Empty when the voice
  /// ships no Fajr take, in which case Fajr falls back to [asset].
  ///
  /// Sound-file names on both platforms are derived from the id, not from this
  /// path: Android wants `res/raw/<id>_fajr[_full]`, iOS `<id>_fajr.caf`. This
  /// only feeds in-app playback — but its presence is what tells the scheduler
  /// those native files exist, so keep it in step with them.
  final String fajrAsset;

  /// Length of [fajrAsset] in seconds (0 when unknown).
  final int fajrDurationSeconds;

  /// Whether this voice has a distinct Fajr recording.
  bool get hasFajrVariant => fajrAsset.isNotEmpty;

  /// The recording to use for [prayerKey] — the Fajr take at Fajr, the regular
  /// one otherwise.
  String assetForPrayer(String prayerKey) =>
      (prayerKey == 'fajr' && hasFajrVariant) ? fajrAsset : asset;
  final List<String> defaultForLocales;
  final String? noteAr;
  final String? noteEn;

  /// Remote full-adhan URL (catalog-only voices). Null for purely bundled ones.
  final String? fullUrl;

  /// Download size in bytes (0 when unknown / bundled).
  final int sizeBytes;

  /// Lowercase hex SHA-256 of the full-adhan file, when the catalog provides
  /// it. Used to reject corrupt/partial downloads. Null → skip verification.
  final String? checksumSha256;

  /// True when a bundled `asset` ships with the app.
  final bool bundled;

  /// True for the product default voice.
  final bool isDefault;

  /// Licensing provenance (required for CC-licensed audio). Surface
  /// [license] + [author] in the UI to satisfy attribution.
  final String? license;
  final String? author;
  final String? sourceUrl;

  /// Whether this voice can be fetched from the network — i.e. it isn't
  /// already bundled and has a remote URL. Bundled voices never show a
  /// download affordance.
  bool get isDownloadable => !bundled && (fullUrl?.isNotEmpty ?? false);

  @override
  List<Object?> get props => [id];
}
