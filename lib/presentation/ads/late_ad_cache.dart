/// Holds one ad that loaded too late to be shown at the moment it was meant for.
///
/// Free of SDK types so its rules can be tested without an ad or a device.
class LateAdCache<T extends Object> {
  LateAdCache({required this.discard, DateTime Function()? now})
      : _now = now ?? DateTime.now;

  /// AdMob app-open ads expire four hours after loading.
  static const maxAge = Duration(hours: 4);

  final void Function(T ad) discard;
  final DateTime Function() _now;

  T? _ad;
  DateTime? _loadedAt;
  int _generation = 0;

  /// Taken before a load and passed back to [keep], so an ad requested before
  /// [clear] cannot slip in after it.
  int get generation => _generation;

  void keep(T ad, int generation) {
    if (generation != _generation) {
      discard(ad);
      return;
    }
    _drop();
    _ad = ad;
    _loadedAt = _now();
  }

  /// Hands over the kept ad, or null when there is none or it has expired.
  T? take() {
    final loadedAt = _loadedAt;
    if (loadedAt != null && _now().difference(loadedAt) >= maxAge) _drop();
    final ad = _ad;
    _ad = null;
    _loadedAt = null;
    return ad;
  }

  void clear() {
    _generation++;
    _drop();
  }

  void _drop() {
    final ad = _ad;
    _ad = null;
    _loadedAt = null;
    if (ad != null) discard(ad);
  }
}
