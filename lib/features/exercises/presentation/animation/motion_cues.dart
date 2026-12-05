import 'dart:math' as math;

import 'package:arise/features/exercises/presentation/animation/figure_motion.dart';

/// Phase d'une répétition : on descend (en inspirant) ou on remonte (en
/// expirant, pendant l'effort).
enum MotionPhase { down, up }

/// Phases d'un mouvement, déduites de l'articulation qui monte et descend
/// le plus (bassin pour un squat, main pour un curl, pieds pour une
/// relevée de jambes).
///
/// Seuls les exercices de renforcement en ont ([FigureMotion.cues]), et
/// seulement s'ils font une descente et une remontée nettes par cycle.
class MotionCues {
  MotionCues._(this._phases);

  final List<MotionPhase> _phases;

  static const _samples = 96;

  /// Amplitude verticale minimale pour parler de descente et de remontée.
  static const _minSpan = 0.04;

  /// Hystérésis des changements de sens (évite les hésitations).
  static const _deadBand = 0.02;

  static final Map<FigureMotion, MotionCues?> _cache = Map.identity();

  /// Phases de [motion], ou rien s'il n'a pas de descente et de remontée
  /// nettes.
  static MotionCues? of(FigureMotion motion) =>
      _cache.putIfAbsent(motion, () => _build(motion));

  static MotionCues? _build(FigureMotion motion) {
    if (!motion.cues) return null;
    final poses = [
      for (var i = 0; i < _samples; i++)
        () {
          final pose = motion.poseAt(i / _samples);
          return computeJoints(pose.angles, motion.view, pose.root);
        }(),
    ];
    double span(Iterable<double> values) =>
        values.reduce(math.max) - values.reduce(math.min);
    List<double> track(String joint) => [for (final p in poses) p[joint]!.y];

    // Articulation qui monte et descend le plus ; les pieds et les mains ne
    // comptent que s'ils bougent ensemble (pas de pédalage ni de course).
    String? best;
    var bestSpan = _minSpan;
    for (final joint in const [
      'root',
      'head',
      'hand_n',
      'hand_f',
      'ankle_n',
      'ankle_f',
    ]) {
      final ys = track(joint);
      final vertical = span(ys);
      if (vertical <= bestSpan) continue;
      final pair = switch (joint) {
        'hand_n' => 'hand_f',
        'hand_f' => 'hand_n',
        'ankle_n' => 'ankle_f',
        'ankle_f' => 'ankle_n',
        _ => null,
      };
      if (pair != null && !_together(ys, track(pair))) continue;
      best = joint;
      bestSpan = vertical;
    }
    if (best == null) return null;

    // Sens du mouvement à chaque image (y vers le bas), avec hystérésis.
    final ys = track(best);
    final phases = List<MotionPhase?>.filled(_samples, null);
    var reversals = 0;
    var anchor = ys.first;
    MotionPhase? current;
    // Deux tours pour que le début du cycle hérite du sens de la fin.
    for (var i = 0; i < 2 * _samples; i++) {
      final y = ys[i % _samples];
      MotionPhase? next;
      if (y > anchor + _deadBand) next = MotionPhase.down;
      if (y < anchor - _deadBand) next = MotionPhase.up;
      if (next != null) {
        if (next != current && current != null && i >= _samples) {
          reversals++;
        }
        current = next;
        anchor = y;
      } else if (current == MotionPhase.down && y > anchor ||
          current == MotionPhase.up && y < anchor) {
        anchor = y;
      }
      if (i >= _samples) phases[i - _samples] = current;
    }
    // Une seule descente et une seule remontée par cycle.
    if (reversals != 2 || phases.contains(null)) return null;
    return MotionCues._([for (final p in phases) p!]);
  }

  /// Vrai si les deux trajectoires verticales vont dans le même sens.
  static bool _together(List<double> a, List<double> b) {
    final ma = a.reduce((x, y) => x + y) / a.length;
    final mb = b.reduce((x, y) => x + y) / b.length;
    var cov = 0.0;
    var va = 0.0;
    var vb = 0.0;
    for (var i = 0; i < a.length; i++) {
      cov += (a[i] - ma) * (b[i] - mb);
      va += (a[i] - ma) * (a[i] - ma);
      vb += (b[i] - mb) * (b[i] - mb);
    }
    if (va == 0 || vb == 0) return true;
    return cov / math.sqrt(va * vb) > 0.6;
  }

  /// Phase à l'instant [t] du cycle (0 ≤ t < 1).
  MotionPhase phaseAt(double t) =>
      _phases[((t % 1) * _samples).floor().clamp(0, _samples - 1)];
}
