import 'package:doctorfilter/presentation/ads/late_ad_cache.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late DateTime now;
  late List<String> discarded;
  late LateAdCache<String> cache;

  setUp(() {
    now = DateTime(2026, 12, 29, 22);
    discarded = [];
    cache = LateAdCache(discard: discarded.add, now: () => now);
  });

  test('a late ad is handed over once', () {
    cache.keep('ad', cache.generation);
    expect(cache.take(), 'ad');
    expect(cache.take(), isNull);
    expect(discarded, isEmpty);
  });

  test('an expired ad is discarded, not shown', () {
    cache.keep('ad', cache.generation);
    now = now.add(LateAdCache.maxAge);
    expect(cache.take(), isNull);
    expect(discarded, ['ad']);
  });

  test('clear discards kept ads and ads still loading', () {
    final beforePro = cache.generation;
    cache.keep('kept', beforePro);
    cache.clear();
    cache.keep('loading', beforePro);
    expect(cache.take(), isNull);
    expect(discarded, ['kept', 'loading']);
  });

  test('a newer ad replaces an older one', () {
    cache.keep('old', cache.generation);
    cache.keep('new', cache.generation);
    expect(discarded, ['old']);
    expect(cache.take(), 'new');
  });
}
