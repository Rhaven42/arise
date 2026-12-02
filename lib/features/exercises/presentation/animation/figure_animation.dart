import 'dart:convert';
import 'dart:math' as math;

import 'package:arise/core/anatomy/muscle.dart';
import 'package:arise/core/theme/arise_colors.dart';
import 'package:arise/features/exercises/presentation/animation/figure_motion.dart';
import 'package:arise/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'figure_animation.g.dart';

const String motionsAsset = 'assets/animations/motions.json';

/// Décode le fichier des mouvements.
Map<String, FigureMotion> decodeMotions(String content) {
  final json = jsonDecode(content) as Map<String, dynamic>;
  return {
    for (final entry in json.entries)
      entry.key: FigureMotion.fromJson(entry.value as Map<String, dynamic>),
  };
}

@Riverpod(keepAlive: true)
Future<Map<String, FigureMotion>> figureMotions(Ref ref) async =>
    decodeMotions(await rootBundle.loadString(motionsAsset));

/// Mannequin 2D qui exécute l'exercice en boucle, muscles colorés.
///
/// L'animation s'arrête si le système demande de réduire les animations ;
/// un bouton permet aussi de la mettre en pause.
class FigureAnimation extends ConsumerStatefulWidget {
  const FigureAnimation({
    required this.motionId,
    required this.highlights,
    required this.semanticLabel,
    super.key,
  });

  /// Bouton pause / lecture.
  static const pauseKey = Key('figure-animation-pause');

  final String? motionId;
  final Map<MuscleId, MuscleRole> highlights;
  final String semanticLabel;

  @override
  ConsumerState<FigureAnimation> createState() => _FigureAnimationState();
}

class _FigureAnimationState extends ConsumerState<FigureAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  bool _paused = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _sync(FigureMotion? motion, {required bool reduceMotion}) {
    if (motion == null) return;
    final duration = Duration(
      milliseconds: (motion.cycleSeconds * 1000).round(),
    );
    if (_controller.duration != duration) _controller.duration = duration;
    final shouldRun = !_paused && !reduceMotion;
    if (shouldRun && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!shouldRun && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final motions = ref.watch(figureMotionsProvider).value;
    final motion = motions?[widget.motionId];
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    _sync(motion, reduceMotion: reduceMotion);

    return Semantics(
      label: widget.semanticLabel,
      image: true,
      child: Stack(
        children: [
          Positioned.fill(
            child: motion == null
                ? const SizedBox.shrink()
                // Calque isolé : seule la démonstration est redessinée à
                // chaque image, pas la page entière (silhouettes, textes).
                : RepaintBoundary(
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) => CustomPaint(
                        painter: FigurePainter(
                          motion: motion,
                          t: _controller.value,
                          highlights: widget.highlights,
                        ),
                      ),
                    ),
                  ),
          ),
          if (motion != null && !reduceMotion)
            Positioned(
              right: 0,
              bottom: 0,
              child: IconButton(
                key: FigureAnimation.pauseKey,
                tooltip: _paused ? l10n.animationPlay : l10n.animationPause,
                icon: Icon(
                  _paused ? Icons.play_arrow : Icons.pause,
                  color: AriseColors.parchment,
                ),
                onPressed: () => setState(() => _paused = !_paused),
              ),
            ),
        ],
      ),
    );
  }
}

/// Dessin du mannequin à l'instant [t] de l'animation : mannequin
/// articulé aux membres galbés, muscles travaillés colorés, positions
/// extrêmes en transparence, accessoires et ombre au sol.
class FigurePainter extends CustomPainter {
  FigurePainter({
    required this.motion,
    required this.t,
    required this.highlights,
  });

  final FigureMotion motion;
  final double t;
  final Map<MuscleId, MuscleRole> highlights;

  static final Map<FigureMotion, Rect> _boundsCache = Map.identity();

  /// Cadre englobant toutes les poses de l'animation et ses accessoires.
  static Rect boundsOf(FigureMotion motion) {
    return _boundsCache.putIfAbsent(motion, () {
      Rect? rect;
      void include(Rect r) => rect = rect?.expandToInclude(r) ?? r;
      const samples = 24;
      for (var i = 0; i < samples; i++) {
        final pose = motion.poseAt(i / samples);
        for (final p in computeJoints(
          pose.angles,
          motion.view,
          pose.root,
        ).values) {
          include(
            Rect.fromCircle(
              center: Offset(p.x, p.y),
              radius: FigureProportions.headRadius + 0.06,
            ),
          );
        }
      }
      for (final prop in motion.props) {
        include(switch (prop) {
          PropBox(:final topLeft, :final bottomRight) => Rect.fromLTRB(
            topLeft.x,
            // Un mur ne fait pas grandir le cadre au-dessus du mannequin.
            math.max(topLeft.y, rect?.top ?? topLeft.y),
            bottomRight.x,
            bottomRight.y,
          ),
          PropBar(:final at) => Rect.fromCircle(
            center: Offset(at.x, at.y),
            radius: 0.08,
          ),
        });
      }
      return rect ?? Rect.zero;
    });
  }

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = boundsOf(motion);
    final scale = math.min(
      size.width / bounds.width,
      size.height / bounds.height,
    );
    final offset = Offset(
      (size.width - bounds.width * scale) / 2 - bounds.left * scale,
      (size.height - bounds.height * scale) / 2 - bounds.top * scale,
    );
    Offset at(Point2 p) => Offset(p.x * scale, p.y * scale) + offset;

    final pose = motion.poseAt(t);
    final j = computeJoints(pose.angles, motion.view, pose.root);

    // Sol : au niveau y = 0 s'il est visible, sinon sous le mouvement.
    final floorY = math.min(0, bounds.bottom) * scale + offset.dy;
    final groundY = (motion.ground && bounds.bottom > -0.05)
        ? math.max(floorY, bounds.bottom * scale + offset.dy - 0.06 * scale)
        : null;
    if (groundY != null) _ground(canvas, size, groundY, j, at, scale);

    for (final prop in motion.props) {
      _prop(canvas, prop, at, scale);
    }

    // Pose opposée en silhouette discrète : l'amplitude se lit d'un coup
    // d'œil, même en pause.
    if (motion.keys.length >= 2) {
      final other = _farthestKey(pose);
      _ghost(
        canvas,
        computeJoints(other.angles, motion.view, other.root),
        at,
        scale,
      );
    }
    _trajectory(canvas, at, scale);

    _figure(canvas, j, at, scale);
  }

  void _ground(
    Canvas canvas,
    Size size,
    double y,
    Map<String, Point2> j,
    Offset Function(Point2) at,
    double scale,
  ) {
    canvas
      ..drawRect(
        Rect.fromLTRB(0, y, size.width, size.height),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AriseColors.wood.withValues(alpha: 0.35),
              AriseColors.wood.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromLTRB(0, y, size.width, size.height)),
      )
      ..drawLine(
        Offset(0, y),
        Offset(size.width, y),
        Paint()
          ..shader = LinearGradient(
            colors: [
              const Color(0x00D4A84B),
              AriseColors.gold,
              const Color(0x00D4A84B),
            ],
          ).createShader(Rect.fromLTWH(0, y - 1, size.width, 2))
          ..strokeWidth = 1.5,
      );
    // Ombre portée sous le mannequin (largeur des appuis).
    final xs = [for (final p in j.values) at(p).dx]..sort();
    final width = (xs.last - xs.first).clamp(0.3 * scale, 2.2 * scale);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset((xs.first + xs.last) / 2, y),
        width: width + 0.2 * scale,
        height: 0.07 * scale,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.35),
    );
  }

  void _prop(
    Canvas canvas,
    FigureProp prop,
    Offset Function(Point2) at,
    double scale,
  ) {
    switch (prop) {
      case PropBox(:final topLeft, :final bottomRight):
        final rect = Rect.fromPoints(at(topLeft), at(bottomRight));
        final wall = (bottomRight.y - topLeft.y) > 1.2;
        final r = RRect.fromRectAndRadius(rect, Radius.circular(0.02 * scale));
        canvas
          ..drawRRect(
            r,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: wall
                    ? [AriseColors.stoneLight, AriseColors.stone]
                    : [AriseColors.woodLight, AriseColors.wood],
              ).createShader(rect),
          )
          ..drawRRect(
            r,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5
              ..color = AriseColors.abyss,
          );
        if (!wall) {
          // Arête claire du plateau.
          canvas.drawLine(
            rect.topLeft + const Offset(2, 1.5),
            rect.topRight + const Offset(-2, 1.5),
            Paint()
              ..color = AriseColors.goldBright.withValues(alpha: 0.5)
              ..strokeWidth = 1.5,
          );
        }
      case PropBar(at: final point):
        final c = at(point);
        canvas
          ..drawCircle(c, 0.045 * scale, Paint()..color = AriseColors.abyss)
          ..drawCircle(
            c,
            0.035 * scale,
            Paint()
              ..shader = RadialGradient(
                center: const Alignment(-0.4, -0.4),
                colors: [AriseColors.coinSilver, AriseColors.stoneLight],
              ).createShader(Rect.fromCircle(center: c, radius: 0.035 * scale)),
          );
    }
  }

  /// Pose clé la plus éloignée de la pose courante.
  MotionKey _farthestKey(({Point2 root, Map<String, double> angles}) pose) {
    final now = computeJoints(pose.angles, motion.view, pose.root);
    MotionKey? best;
    var bestDistance = -1.0;
    for (final key in motion.keys) {
      final joints = computeJoints(key.angles, motion.view, key.root);
      var distance = 0.0;
      for (final entry in joints.entries) {
        final p = now[entry.key];
        if (p == null) continue;
        distance +=
            math.pow(entry.value.x - p.x, 2) + math.pow(entry.value.y - p.y, 2);
      }
      if (distance > bestDistance) {
        bestDistance = distance;
        best = key;
      }
    }
    return best ?? motion.keys.first;
  }

  static final Map<FigureMotion, (String, List<Point2>)> _pathCache =
      Map.identity();

  /// Articulation qui se déplace le plus pendant le mouvement, et son
  /// chemin sur un cycle.
  static (String, List<Point2>) pathOf(FigureMotion motion) {
    return _pathCache.putIfAbsent(motion, () {
      const samples = 32;
      final poses = [
        for (var i = 0; i <= samples; i++)
          () {
            final pose = motion.poseAt(i / samples);
            return computeJoints(pose.angles, motion.view, pose.root);
          }(),
      ];
      var bestJoint = 'hand_n';
      var bestSpan = -1.0;
      for (final name in const [
        'hand_n',
        'hand_f',
        'ankle_n',
        'ankle_f',
        'knee_n',
        'head',
        'root',
      ]) {
        var minX = double.infinity;
        var maxX = -double.infinity;
        var minY = double.infinity;
        var maxY = -double.infinity;
        for (final joints in poses) {
          final p = joints[name];
          if (p == null) continue;
          minX = math.min(minX, p.x);
          maxX = math.max(maxX, p.x);
          minY = math.min(minY, p.y);
          maxY = math.max(maxY, p.y);
        }
        final span = (maxX - minX) + (maxY - minY);
        if (span > bestSpan + 0.02) {
          bestSpan = span;
          bestJoint = name;
        }
      }
      return (bestJoint, [for (final joints in poses) joints[bestJoint]!]);
    });
  }

  /// Chemin pointillé de l'articulation la plus mobile, et flèche du sens
  /// du mouvement à l'instant courant.
  void _trajectory(Canvas canvas, Offset Function(Point2) at, double scale) {
    final (_, path) = pathOf(motion);
    if (path.length < 2) return;
    var length = 0.0;
    for (var i = 1; i < path.length; i++) {
      length += (at(path[i]) - at(path[i - 1])).distance;
    }
    // Mouvement presque immobile (gainage, étirement tenu) : rien à tracer.
    if (length < 0.25 * scale) return;
    final dot = Paint()
      ..color = AriseColors.goldBright.withValues(alpha: 0.45)
      ..style = PaintingStyle.fill;
    final step = 0.05 * scale;
    var carry = 0.0;
    for (var i = 1; i < path.length; i++) {
      final a = at(path[i - 1]);
      final b = at(path[i]);
      final d = (b - a).distance;
      var pos = step - carry;
      while (pos < d) {
        canvas.drawCircle(a + (b - a) * (pos / d), 0.011 * scale, dot);
        pos += step;
      }
      carry = d - (pos - step);
    }
    // Flèche : position et direction à l'instant t.
    final n = path.length - 1;
    final i = ((t % 1) * n).floor().clamp(0, n - 1);
    final from = at(path[i]);
    final to = at(path[i + 1]);
    final dir = to - from;
    if (dir.distance < 0.004 * scale) return;
    final u = dir / dir.distance;
    final side = Offset(-u.dy, u.dx);
    final tip = to + u * 0.05 * scale;
    final head = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(
        tip.dx - u.dx * 0.07 * scale + side.dx * 0.04 * scale,
        tip.dy - u.dy * 0.07 * scale + side.dy * 0.04 * scale,
      )
      ..lineTo(
        tip.dx - u.dx * 0.07 * scale - side.dx * 0.04 * scale,
        tip.dy - u.dy * 0.07 * scale - side.dy * 0.04 * scale,
      )
      ..close();
    canvas
      ..drawPath(
        head,
        Paint()
          ..color = AriseColors.abyss
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.018 * scale
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawPath(head, Paint()..color = AriseColors.goldBright);
  }

  void _ghost(
    Canvas canvas,
    Map<String, Point2> j,
    Offset Function(Point2) at,
    double scale,
  ) {
    final paint = Paint()
      ..color = AriseColors.manaBright.withValues(alpha: 0.08)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 0.08 * scale;
    for (final (a, b) in _bones) {
      canvas.drawLine(at(j[a]!), at(j[b]!), paint);
    }
    canvas.drawCircle(
      at(j['head']!),
      FigureProportions.headRadius * scale,
      Paint()..color = AriseColors.manaBright.withValues(alpha: 0.08),
    );
  }

  static const _bones = [
    ('root', 'neck'),
    ('shoulder_n', 'elbow_n'),
    ('elbow_n', 'hand_n'),
    ('shoulder_f', 'elbow_f'),
    ('elbow_f', 'hand_f'),
    ('hip_n', 'knee_n'),
    ('knee_n', 'ankle_n'),
    ('hip_f', 'knee_f'),
    ('knee_f', 'ankle_f'),
  ];

  /// Épaisseur des volumes du corps par rapport aux profils de base.
  static const double _bulk = 1.3;

  /// Couleur de base de la peau du mannequin (côté éloigné assombri).
  Color _skin({required bool far}) => far
      ? Color.lerp(AriseColors.parchmentMuted, AriseColors.abyss, 0.45)!
      : AriseColors.parchment;

  /// Contraction des muscles travaillés : le halo pulse avec l'effort.
  double get _pulse => 0.55 + 0.45 * math.sin(2 * math.pi * t).abs();

  /// Forme galbée d'un segment de [a] à [b] : demi-largeurs avant et
  /// arrière le long du segment (profils échantillonnés de 0 à 1), [front]
  /// étant la direction de l'avant du corps à cet endroit.
  static Path _shape(
    Offset a,
    Offset b,
    List<double> frontProfile,
    List<double> backProfile,
    Offset front,
  ) {
    final d = b - a;
    final length = d.distance;
    final u = length < 1e-6 ? const Offset(0, 1) : d / length;
    var n = Offset(-u.dy, u.dx);
    if (n.dx * front.dx + n.dy * front.dy < 0) n = -n;
    double sample(List<double> profile, double k) {
      final x = k * (profile.length - 1);
      final i = x.floor().clamp(0, profile.length - 2);
      final f = x - i;
      return profile[i] * (1 - f) + profile[i + 1] * f;
    }

    const steps = 12;
    final path = Path();
    for (var i = 0; i <= steps; i++) {
      final k = i / steps;
      final c = a + d * k;
      final p = c + n * sample(frontProfile, k);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    // Bout arrondi.
    path.arcToPoint(
      b - n * sample(backProfile, 1),
      radius: Radius.circular(
        math.max(1, (sample(frontProfile, 1) + sample(backProfile, 1)) / 2),
      ),
      clockwise: n.dx * u.dy - n.dy * u.dx > 0,
    );
    for (var i = steps; i >= 0; i--) {
      final k = i / steps;
      final c = a + d * k;
      final p = c - n * sample(backProfile, k);
      path.lineTo(p.dx, p.dy);
    }
    path
      ..arcToPoint(
        a + n * sample(frontProfile, 0),
        radius: Radius.circular(
          math.max(1, (sample(frontProfile, 0) + sample(backProfile, 0)) / 2),
        ),
        clockwise: n.dx * u.dy - n.dy * u.dx > 0,
      )
      ..close();
    return path;
  }

  /// Peint une forme : contour sombre, remplissage modelé (clair côté
  /// lumière), et halo pulsé si elle travaille.
  void _paintShape(
    Canvas canvas,
    Path path,
    Color color, {
    required double scale,
    required Offset lightFrom,
    required Offset lightTo,
    MuscleRole? role,
    bool far = false,
  }) {
    if (role != null && !far) {
      final glow = role == MuscleRole.primary
          ? AriseColors.musclePrimary
          : AriseColors.muscleSecondary;
      // Halo en deux traits larges et translucides (pas de flou : léger à
      // dessiner à chaque image, même sur un téléphone modeste).
      final alpha = (role == MuscleRole.primary ? 0.32 : 0.18) * _pulse;
      for (final width in [0.11, 0.06]) {
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = width * scale
            ..strokeJoin = StrokeJoin.round
            ..color = glow.withValues(alpha: alpha),
        );
      }
    }
    canvas
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.03 * scale
          ..strokeJoin = StrokeJoin.round
          ..color = AriseColors.abyss,
      )
      ..drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            colors: [
              Color.lerp(color, Colors.white, 0.28)!,
              color,
              Color.lerp(color, Colors.black, 0.35)!,
            ],
            stops: const [0, 0.45, 1],
          ).createShader(Rect.fromPoints(lightFrom, lightTo)),
      );
  }

  Color _segmentColor(FigureSegment segment, {required bool far}) {
    final base = switch (segmentRole(segment, highlights)) {
      MuscleRole.primary => AriseColors.musclePrimary,
      MuscleRole.secondary => Color.lerp(
        AriseColors.parchment,
        AriseColors.muscleSecondary,
        0.75,
      )!,
      null => AriseColors.parchment,
    };
    return far ? Color.lerp(base, AriseColors.abyss, 0.45)! : base;
  }

  void _figure(
    Canvas canvas,
    Map<String, Point2> j,
    Offset Function(Point2) at,
    double scale,
  ) {
    final side = motion.view == MotionView.side;
    final neck = at(j['neck']!);
    final root = at(j['root']!);
    final head = at(j['head']!);
    final up = (head - neck) / math.max((head - neck).distance, 1e-6);
    // Avant du corps (de profil, côté du visage).
    final facing = Offset(-up.dy, up.dx);

    // Avant d'un membre : de profil, perpendiculaire tournée vers l'avant
    // du corps (genou et coude se plient vers l'avant).
    Offset frontOf(Offset a, Offset b) {
      final d = b - a;
      final n = Offset(d.dy, -d.dx);
      return side ? n : facing;
    }

    // Corps un peu plus épais que le squelette : silhouette lisible même
    // en petit.
    List<double> s(List<double> v) => [for (final x in v) x * scale * _bulk];

    void limb(
      String a,
      String b,
      FigureSegment segment, {
      required bool far,
      required List<double> front,
      required List<double> back,
    }) {
      final pa = at(j[a]!);
      final pb = at(j[b]!);
      final f = frontOf(pa, pb);
      final path = _shape(pa, pb, s(front), s(back), f);
      final mid = (pa + pb) / 2;
      final fn = f / math.max(f.distance, 1e-6);
      _paintShape(
        canvas,
        path,
        _segmentColor(segment, far: far),
        scale: scale,
        lightFrom: mid + fn * 0.08 * scale,
        lightTo: mid - fn * 0.08 * scale,
        role: segmentRole(segment, highlights),
        far: far,
      );
    }

    void foot(String sideKey, {required bool far}) {
      final ankle = at(j['ankle_$sideKey']!);
      final toe = at(j['toe_$sideKey']!);
      final path = _shape(
        ankle,
        toe,
        s(const [0.035, 0.03, 0.022]),
        s(const [0.03, 0.028, 0.018]),
        frontOf(ankle, toe),
      );
      final color = Color.lerp(
        AriseColors.wood,
        AriseColors.abyss,
        far ? 0.45 : 0.1,
      )!;
      _paintShape(
        canvas,
        path,
        color,
        scale: scale,
        lightFrom: ankle,
        lightTo: toe,
      );
    }

    void leg(String k, {required bool far}) {
      limb(
        'hip_$k',
        'knee_$k',
        FigureSegment.thigh,
        far: far,
        // Quadriceps galbé devant, ischios derrière.
        front: const [0.06, 0.075, 0.068, 0.05, 0.042],
        back: const [0.068, 0.07, 0.06, 0.048, 0.04],
      );
      limb(
        'knee_$k',
        'ankle_$k',
        FigureSegment.shin,
        far: far,
        // Mollet bombé derrière.
        front: const [0.04, 0.038, 0.034, 0.028, 0.024],
        back: const [0.044, 0.058, 0.05, 0.034, 0.026],
      );
      foot(k, far: far);
    }

    void arm(String k, {required bool far}) {
      limb(
        'shoulder_$k',
        'elbow_$k',
        FigureSegment.upperArm,
        far: far,
        // Biceps devant, triceps derrière.
        front: const [0.045, 0.048, 0.044, 0.034],
        back: const [0.046, 0.05, 0.042, 0.032],
      );
      limb(
        'elbow_$k',
        'hand_$k',
        FigureSegment.forearm,
        far: far,
        front: const [0.034, 0.037, 0.03, 0.024],
        back: const [0.034, 0.035, 0.028, 0.022],
      );
      final hand = at(j['hand_$k']!);
      final r = 0.034 * scale * _bulk;
      canvas
        ..drawCircle(
          hand,
          r + 0.015 * scale,
          Paint()..color = AriseColors.abyss,
        )
        ..drawCircle(hand, r, Paint()..color = _skin(far: far));
    }

    // Côté éloigné d'abord, assombri.
    leg('f', far: side);
    arm('f', far: side);

    // Tronc : de profil, poitrine et ventre devant, fessiers et dos
    // derrière ; de face, épaules larges et taille marquée.
    final torsoFront = side
        ? const [0.085, 0.08, 0.075, 0.1, 0.11, 0.085, 0.06]
        : const [0.12, 0.11, 0.095, 0.13, 0.16, 0.15, 0.07];
    final torsoBack = side
        ? const [0.115, 0.08, 0.07, 0.08, 0.09, 0.08, 0.06]
        : torsoFront;
    final torsoPath = _shape(root, neck, s(torsoFront), s(torsoBack), facing);
    final mid = (root + neck) / 2;
    final role =
        segmentRole(FigureSegment.torso, highlights) ??
        segmentRole(FigureSegment.pelvis, highlights);
    final color = segmentRole(FigureSegment.torso, highlights) != null
        ? _segmentColor(FigureSegment.torso, far: false)
        : _segmentColor(FigureSegment.pelvis, far: false);
    _paintShape(
      canvas,
      torsoPath,
      color,
      scale: scale,
      lightFrom: mid + facing * 0.12 * scale,
      lightTo: mid - facing * 0.12 * scale,
      role: role,
    );
    // Short : bande sombre au bassin (lisibilité du haut et du bas).
    final shorts = _shape(
      root,
      root + (neck - root) * 0.22,
      s(side ? const [0.09, 0.082] : const [0.125, 0.112]),
      s(side ? const [0.12, 0.09] : const [0.125, 0.112]),
      facing,
    );
    canvas.drawPath(
      shorts,
      Paint()..color = AriseColors.wood.withValues(alpha: 0.85),
    );
    // Épaules (deltoïdes).
    for (final k in side ? const ['n'] : const ['n', 'f']) {
      final c = at(j['shoulder_$k']!);
      final r = 0.075 * scale * _bulk;
      final shoulderRole = segmentRole(FigureSegment.shoulder, highlights);
      if (shoulderRole != null) {
        canvas.drawCircle(
          c,
          r * 1.25,
          Paint()
            ..color = AriseColors.musclePrimary.withValues(
              alpha: (shoulderRole == MuscleRole.primary ? 0.4 : 0.22) * _pulse,
            ),
        );
      }
      canvas
        ..drawCircle(c, r + 0.015 * scale, Paint()..color = AriseColors.abyss)
        ..drawCircle(
          c,
          r,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-0.3, -0.4),
              colors: [
                Color.lerp(
                  _segmentColor(FigureSegment.shoulder, far: false),
                  Colors.white,
                  0.25,
                )!,
                _segmentColor(FigureSegment.shoulder, far: false),
              ],
            ).createShader(Rect.fromCircle(center: c, radius: r)),
        );
    }
    leg('n', far: false);
    // Cou.
    canvas.drawPath(
      _shape(
        neck,
        head,
        s(const [0.045, 0.04]),
        s(const [0.045, 0.04]),
        facing,
      ),
      Paint()..color = _skin(far: false),
    );
    _head(canvas, j, at, scale);
    arm('n', far: false);
  }

  void _head(
    Canvas canvas,
    Map<String, Point2> j,
    Offset Function(Point2) at,
    double scale,
  ) {
    final c = at(j['head']!);
    final r = FigureProportions.headRadius * scale * 1.15;
    final outline = 0.016 * scale;
    final neck = at(j['neck']!);
    final up = (c - neck) / math.max((c - neck).distance, 1e-6);
    final facing = Offset(-up.dy, up.dx);
    canvas
      ..drawCircle(c, r + outline, Paint()..color = AriseColors.abyss)
      ..drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.3, -0.4),
            colors: [AriseColors.parchment, AriseColors.parchmentMuted],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    // Cheveux : calotte sombre à l'arrière et au sommet, qui donne le sens
    // de la tête.
    final hair = Paint()..color = AriseColors.wood;
    final back = motion.view == MotionView.side ? -facing : Offset.zero;
    final angle = math.atan2(up.dy, up.dx);
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      motion.view == MotionView.side
          ? math.atan2(back.dy, back.dx) - 1.2
          : angle - 1.25,
      motion.view == MotionView.side ? 2.5 : 2.5,
      false,
      hair
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.45
        ..strokeCap = StrokeCap.round,
    );
    final eye = Paint()..color = AriseColors.abyss;
    if (motion.view == MotionView.side) {
      canvas
        ..drawCircle(c + facing * r * 0.5 + up * r * 0.12, r * 0.13, eye)
        // Nez.
        ..drawCircle(
          c + facing * r * 0.95 - up * r * 0.05,
          r * 0.16,
          Paint()..color = AriseColors.parchmentMuted,
        );
    } else {
      for (final k in const [-1.0, 1.0]) {
        canvas.drawCircle(
          c + facing * r * 0.36 * k + up * r * 0.05,
          r * 0.11,
          eye,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant FigurePainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.motion != motion ||
      oldDelegate.highlights != highlights;
}
