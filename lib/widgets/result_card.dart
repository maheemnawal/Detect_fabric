import 'package:flutter/material.dart';
import '../services/fabric_classifier.dart';

class ResultCard extends StatelessWidget {
  final FabricPrediction prediction;

  const ResultCard({super.key, required this.prediction});

  Color _labelColor(String label, ColorScheme cs) {
    switch (label.toLowerCase()) {
      case 'defect free':
        return Colors.greenAccent;
      case 'hole':
        return Colors.redAccent;
      case 'teared':
        return Colors.orangeAccent;
      case 'stain':
        return Colors.amberAccent;
      case 'lines':
        return Colors.purpleAccent;
      default:
        return cs.primary;
    }
  }

  IconData _labelIcon(String label) {
    switch (label.toLowerCase()) {
      case 'defect free':
        return Icons.check_circle_outline;
      case 'hole':
        return Icons.radio_button_unchecked;
      case 'teared':
        return Icons.content_cut;
      case 'stain':
        return Icons.water_drop_outlined;
      case 'lines':
        return Icons.format_list_bulleted;
      default:
        return Icons.help_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final topColor = _labelColor(prediction.label, cs);
    final isDefectFree = prediction.label.toLowerCase() == 'defect free';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: topColor.withOpacity(0.4), width: 1.5),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            topColor.withOpacity(0.08),
            cs.surface.withOpacity(0.6),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(18)),
              color: topColor.withOpacity(0.1),
            ),
            child: Row(
              children: [
                Icon(_labelIcon(prediction.label), color: topColor, size: 28),
                const SizedBox(width: 10),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'DETECTION RESULT',
                        style: TextStyle(
                          color: cs.onSurface.withOpacity(0.5),
                          fontSize: 10,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        prediction.label.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: topColor,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: topColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: topColor.withOpacity(0.4), width: 1),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FittedBox(
                          child: Text(
                            '${(prediction.confidence * 100).toStringAsFixed(1)}%',
                            style: TextStyle(
                              color: topColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        Text(
                          'CONF.',
                          style: TextStyle(
                            color: topColor.withOpacity(0.7),
                            fontSize: 9,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (isDefectFree)
            _StatusBanner(
              icon: Icons.verified_outlined,
              message: 'No fabric defects detected',
              color: Colors.greenAccent,
            )
          else
            _StatusBanner(
              icon: Icons.warning_amber_rounded,
              message: 'Defect detected — requires inspection',
              color: Colors.orangeAccent,
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CLASS PROBABILITIES',
                  style: TextStyle(
                    color: cs.onSurface.withOpacity(0.4),
                    fontSize: 10,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 12),
                ...prediction.allScores.map(
                  (s) => _ScoreBar(
                    score: s,
                    isTop: s.label == prediction.label,
                    color: _labelColor(s.label, cs),
                    cs: cs,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  final IconData icon;
  final String message;
  final Color color;

  const _StatusBanner({
    required this.icon,
    required this.message,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: color.withOpacity(0.08),
      child: Row(
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 8),
          Text(
            message,
            style: TextStyle(
              color: color,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreBar extends StatefulWidget {
  final LabelScore score;
  final bool isTop;
  final Color color;
  final ColorScheme cs;

  const _ScoreBar({
    required this.score,
    required this.isTop,
    required this.color,
    required this.cs,
  });

  @override
  State<_ScoreBar> createState() => _ScoreBarState();
}

class _ScoreBarState extends State<_ScoreBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();

    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _anim = Tween<double>(
      begin: 0,
      end: widget.score.score,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));

    Future.delayed(
      const Duration(milliseconds: 100),
      () => _ctrl.forward(),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.score.label.toUpperCase(),
                style: TextStyle(
                  color: widget.isTop
                      ? widget.color
                      : widget.cs.onSurface.withOpacity(0.5),
                  fontSize: 11,
                ),
              ),
              Text(
                '${(widget.score.score * 100).toStringAsFixed(1)}%',
                style: TextStyle(
                  color: widget.isTop
                      ? widget.color
                      : widget.cs.onSurface.withOpacity(0.4),
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          AnimatedBuilder(
            animation: _anim,
            builder: (_, __) {
              return Container(
                height: 6,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: widget.cs.onSurface.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: _anim.value.clamp(0.0, 1.0),
                    child: Container(
                      decoration: BoxDecoration(
                        color: widget.color,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}