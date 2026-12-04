import 'dart:io';

import 'package:arise/features/exercises/presentation/animation/figure_animation.dart';
import 'package:arise/features/exercises/presentation/animation/figure_motion.dart';
import 'package:arise/features/exercises/presentation/animation/motion_cues.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final motions = decodeMotions(File(motionsAsset).readAsStringSync());

  test('le squat descend puis remonte', () {
    final cues = MotionCues.of(motions['squat']!)!;
    expect(cues.phaseAt(0.3), MotionPhase.down);
    expect(cues.phaseAt(0.8), MotionPhase.up);
  });

  test('le curl monte la charge puis la redescend', () {
    final cues = MotionCues.of(motions['biceps_curl']!)!;
    expect(cues.phaseAt(0.3), MotionPhase.up);
    expect(cues.phaseAt(0.8), MotionPhase.down);
  });

  test('pas de phases pour le gainage, les étirements ni le cardio', () {
    for (final id in ['plank', 'hamstring_stretch', 'running', 'burpee']) {
      expect(MotionCues.of(motions[id]!), isNull, reason: id);
    }
  });

  test('chaque exercice de renforcement a une descente et une montée', () {
    final missing = [
      for (final MapEntry(:key, :value) in motions.entries)
        if (value.cues && MotionCues.of(value) == null) key,
    ];
    expect(missing, isEmpty);
  });

  test('le matériel tenu est lu depuis les mouvements', () {
    expect(motions['biceps_curl']!.held, HeldItem.dumbbell);
    expect(motions['deadlift']!.held, HeldItem.barbell);
    expect(motions['kettlebell_swing']!.held, HeldItem.kettlebell);
    expect(motions['band_pull_apart']!.held, HeldItem.band);
    expect(motions['jump_rope']!.held, HeldItem.rope);
    expect(motions['squat']!.held, isNull);
  });
}
