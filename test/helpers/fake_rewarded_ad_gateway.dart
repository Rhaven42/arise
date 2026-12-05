import 'dart:async';

import 'package:arise/features/ad_rewards/domain/ad_rewards.dart';

/// Régie factice : vidéo prête ou non, regardée jusqu'au bout ou non.
class FakeRewardedAdGateway implements RewardedAdGateway {
  FakeRewardedAdGateway({this.ready = false, this.rewarded = true});

  bool ready;
  bool rewarded;
  int shown = 0;
  final _readiness = StreamController<bool>.broadcast();

  @override
  bool get isReady => ready;

  @override
  Stream<bool> get readiness => _readiness.stream;

  @override
  Future<void> preload() async {}

  @override
  Future<bool> show() async {
    if (!ready) return false;
    shown++;
    return rewarded;
  }
}
