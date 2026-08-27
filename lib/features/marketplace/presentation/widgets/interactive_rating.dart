import 'package:flutter/material.dart';

class InteractiveRating extends StatefulWidget {
  final double initialRating;
  final Function(double) onRatingChanged;

  const InteractiveRating({
    super.key,
    required this.initialRating,
    required this.onRatingChanged,
  });

  @override
  State<InteractiveRating> createState() => _InteractiveRatingState();
}

class _InteractiveRatingState extends State<InteractiveRating> {
  late double _currentRating;

  @override
  void initState() {
    super.initState();
    _currentRating = widget.initialRating;
  }

  void _updateRating(Offset localPosition, double maxWidth) {
    setState(() {
      _currentRating = (localPosition.dx / maxWidth * 5).clamp(0.0, 5.0);
      // Round to nearest half star for better UX
      _currentRating = (_currentRating * 2).round() / 2;
    });
    widget.onRatingChanged(_currentRating);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return GestureDetector(
          onHorizontalDragUpdate: (details) => _updateRating(details.localPosition, constraints.maxWidth),
          onTapDown: (details) => _updateRating(details.localPosition, constraints.maxWidth),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(5, (index) {
              IconData icon;
              if (_currentRating >= index + 1) {
                icon = Icons.star;
              } else if (_currentRating >= index + 0.5) {
                icon = Icons.star_half;
              } else {
                icon = Icons.star_border;
              }
              return Icon(icon, color: Colors.amber, size: 32);
            }),
          ),
        );
      },
    );
  }
}
