/// A preset tasbih phrase.
///
/// [arabic] is the phrase's identity — it keys the persisted daily counts and
/// the history — so it stays Arabic whatever the UI language. What the UI
/// shows comes from [labelKey] (the Arabic itself in Arabic, a transliteration
/// in English) and [meaningKey] (an English gloss; empty in Arabic).
class ETasbihPhrase {
  const ETasbihPhrase({required this.arabic, required this.labelKey, required this.meaningKey});

  final String arabic;
  final String labelKey;
  final String meaningKey;

  static const all = [
    ETasbihPhrase(
      arabic: 'سُبْحَانَ اللَّهِ',
      labelKey: 'tasbih_phrase_subhanallah',
      meaningKey: 'tasbih_phrase_subhanallah_meaning',
    ),
    ETasbihPhrase(
      arabic: 'الْحَمْدُ لِلَّهِ',
      labelKey: 'tasbih_phrase_alhamdulillah',
      meaningKey: 'tasbih_phrase_alhamdulillah_meaning',
    ),
    ETasbihPhrase(
      arabic: 'لَا إِلَهَ إِلَّا اللَّهُ',
      labelKey: 'tasbih_phrase_tahlil',
      meaningKey: 'tasbih_phrase_tahlil_meaning',
    ),
    ETasbihPhrase(
      arabic: 'اللَّهُ أَكْبَرُ',
      labelKey: 'tasbih_phrase_takbir',
      meaningKey: 'tasbih_phrase_takbir_meaning',
    ),
    ETasbihPhrase(
      arabic: 'أَسْتَغْفِرُ اللَّهَ',
      labelKey: 'tasbih_phrase_istighfar',
      meaningKey: 'tasbih_phrase_istighfar_meaning',
    ),
    ETasbihPhrase(
      arabic: 'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
      labelKey: 'tasbih_phrase_hawqala',
      meaningKey: 'tasbih_phrase_hawqala_meaning',
    ),
    ETasbihPhrase(
      arabic: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
      labelKey: 'tasbih_phrase_subhanallah_wabihamdihi',
      meaningKey: 'tasbih_phrase_subhanallah_wabihamdihi_meaning',
    ),
  ];

  /// The preset whose identity is [arabic]; null for anything else (the
  /// salawat phrase, or a phrase no longer offered).
  static ETasbihPhrase? of(String arabic) {
    for (final phrase in all) {
      if (phrase.arabic == arabic) return phrase;
    }
    return null;
  }
}
