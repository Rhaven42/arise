import 'dart:async';
import 'dart:io';

import 'package:arise/features/ad_rewards/domain/ad_rewards.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Vidéos récompensées Google AdMob.
///
/// Identifiants de test de Google tant que le compte AdMob n'est pas créé :
/// les vidéos affichées sont des démonstrations, sans revenu. Le
/// consentement (RGPD) est demandé avant la première vidéo ; tant qu'il
/// n'est pas obtenu, ou sans connexion, aucune vidéo n'est prête.
class GoogleRewardedAdGateway implements RewardedAdGateway {
  GoogleRewardedAdGateway();

  /// Blocs d'annonces de test de Google (vidéo avec récompense).
  static String get adUnitId => Platform.isIOS
      ? 'ca-app-pub-3940256099942544/1712485313'
      : 'ca-app-pub-3940256099942544/5224354917';

  final _readiness = StreamController<bool>.broadcast();
  RewardedAd? _ad;
  bool _loading = false;
  Future<bool>? _setup;

  @override
  bool get isReady => _ad != null;

  @override
  Stream<bool> get readiness => _readiness.stream;

  /// Consentement puis initialisation du SDK, une seule fois.
  Future<bool> _ready() => _setup ??= () async {
    final updated = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      updated.complete,
      (_) => updated.complete(),
    );
    await updated.future;
    await ConsentForm.loadAndShowConsentFormIfRequired((_) {});
    if (!await ConsentInformation.instance.canRequestAds()) {
      _setup = null;
      return false;
    }
    await MobileAds.instance.initialize();
    return true;
  }();

  @override
  Future<void> preload() async {
    if (_ad != null || _loading) return;
    _loading = true;
    try {
      if (!await _ready()) return;
      final loaded = Completer<RewardedAd?>();
      await RewardedAd.load(
        adUnitId: adUnitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: loaded.complete,
          onAdFailedToLoad: (_) => loaded.complete(null),
        ),
      );
      _ad = await loaded.future;
      _readiness.add(_ad != null);
    } finally {
      _loading = false;
    }
  }

  @override
  Future<bool> show() async {
    final ad = _ad;
    if (ad == null) return false;
    _ad = null;
    _readiness.add(false);
    final done = Completer<bool>();
    var earned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        unawaited(ad.dispose());
        if (!done.isCompleted) done.complete(earned);
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        unawaited(ad.dispose());
        if (!done.isCompleted) done.complete(false);
      },
    );
    await ad.show(onUserEarnedReward: (_, _) => earned = true);
    final result = await done.future;
    // Vidéo suivante préparée en arrière-plan.
    unawaited(preload());
    return result;
  }
}
