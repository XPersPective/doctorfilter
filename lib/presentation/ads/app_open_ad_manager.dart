import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:doctorfilter/core/config/env_config.dart';
import 'package:doctorfilter/presentation/ads/late_ad_cache.dart';

/// The ad shown while the app opens.
///
/// Knows nothing about *whether* one is allowed — [AdPolicy.mayShowAppOpen]
/// decides that before this is called.
abstract final class AppOpenAdManager {
  static final _late = LateAdCache<AppOpenAd>(discard: (ad) => ad.dispose());

  /// Loads an ad and shows it only if it arrives within [timeout].
  ///
  /// An app-open ad belongs to the moment of opening. One that turns up
  /// seconds later lands on a user who has already reached for a slider, so a
  /// slow load is not shown late; it is kept for the next time the user comes
  /// back ([showPending]). Returns whether it appeared.
  static Future<bool> loadAndShow({
    required bool Function() isEligible,
    Duration timeout = const Duration(seconds: 4),
  }) async {
    if (!Platform.isAndroid && !Platform.isIOS) return false;

    final generation = _late.generation;
    final loaded = Completer<AppOpenAd?>();
    await AppOpenAd.load(
      adUnitId: EnvConfig.adMobAppOpenUnitId,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          if (loaded.isCompleted) {
            _late.keep(ad, generation);
          } else {
            loaded.complete(ad);
          }
        },
        onAdFailedToLoad: (error) {
          if (kDebugMode) {
            debugPrint('[Ads] App-open failed to load: ${error.message}');
          }
          if (!loaded.isCompleted) loaded.complete(null);
        },
      ),
    );

    final ad = await loaded.future.timeout(timeout, onTimeout: () => null);
    if (!loaded.isCompleted) loaded.complete(null);
    if (ad == null) return false;
    if (!isEligible()) {
      _late.keep(ad, generation);
      return false;
    }
    return _show(ad);
  }

  /// Shows an ad kept from an earlier slow load. Never requests a new one.
  static Future<bool> showPending() async {
    final ad = _late.take();
    return ad != null && await _show(ad);
  }

  /// Discards kept and in-flight ads, for when the user becomes Pro.
  static void clearPending() => _late.clear();

  static Future<bool> _show(AppOpenAd ad) async {
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) => ad.dispose(),
      onAdFailedToShowFullScreenContent: (ad, _) => ad.dispose(),
    );
    await ad.show();
    return true;
  }
}
