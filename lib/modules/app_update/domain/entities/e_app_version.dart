import 'package:equatable/equatable.dart';

/// A dotted numeric version ("1.0.2", "17.4.1"), compared part by part.
///
/// Missing parts count as zero, so "1.2" equals "1.2.0" and "1.10" is newer
/// than "1.9".
class EAppVersion extends Equatable implements Comparable<EAppVersion> {
  const EAppVersion(this.parts);

  final List<int> parts;

  static final RegExp _dotted = RegExp(r'\d+(\.\d+)*');

  /// The first dotted number in [raw], or null when it holds none.
  ///
  /// Lenient on purpose: whatever follows the numbers is dropped ("1.0.2+6",
  /// "2.0.0-beta"), and so is anything before them — iOS reports its own
  /// version as "Version 17.4.1 (Build 21E236)".
  static EAppVersion? tryParse(String? raw) {
    if (raw == null) return null;
    final text = _dotted.firstMatch(raw)?.group(0);
    if (text == null) return null;
    final parts = <int>[];
    for (final part in text.split('.')) {
      final value = int.tryParse(part);
      if (value == null) return null;
      parts.add(value);
    }
    return EAppVersion(parts);
  }

  bool isNewerThan(EAppVersion other) => compareTo(other) > 0;

  @override
  int compareTo(EAppVersion other) {
    final length = parts.length > other.parts.length ? parts.length : other.parts.length;
    for (var i = 0; i < length; i++) {
      final a = i < parts.length ? parts[i] : 0;
      final b = i < other.parts.length ? other.parts[i] : 0;
      if (a != b) return a.compareTo(b);
    }
    return 0;
  }

  /// [parts] without trailing zeros, so equality agrees with [compareTo].
  @override
  List<Object?> get props {
    var end = parts.length;
    while (end > 0 && parts[end - 1] == 0) {
      end--;
    }
    return [parts.sublist(0, end)];
  }

  @override
  String toString() => parts.join('.');
}
