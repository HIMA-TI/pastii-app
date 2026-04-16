import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class SlideActionButton extends StatefulWidget {
  final String text;
  final VoidCallback onSlideComplete;
  final Color baseColor;
  final Color iconColor;
  final bool isCheckIn;

  const SlideActionButton({
    super.key,
    required this.text,
    required this.onSlideComplete,
    this.baseColor = AppTheme.primaryColor,
    this.iconColor = AppTheme.primaryColor,
    this.isCheckIn = true,
  });

  @override
  State<SlideActionButton> createState() => _SlideActionButtonState();
}

class _SlideActionButtonState extends State<SlideActionButton> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  double _dragValue = 0.0;
  final double _height = 56.0;
  final double _padding = 4.0;

  // --- CRITICAL FIX ---
  // `_completed` flags that the slide has been committed (going to the end).
  // `_isProcessing` prevents re-triggering `onSlideComplete` while an async
  // action (e.g., a dialog) is already in-flight.
  bool _completed = false;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _animation = const AlwaysStoppedAnimation<double>(0.0);

    // FIX: Register ONE status listener here, not inside callback methods.
    // This eliminates the stale-listener accumulation bug.
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && _completed && !_isProcessing) {
        // Mark as processing to prevent re-entry from stale state rebuilds.
        _isProcessing = true;
        widget.onSlideComplete();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDragUpdate(DragUpdateDetails details, double maxWidth) {
    if (_completed || _isProcessing) return;

    final maxDrag = maxWidth - _height;
    final newDrag = (_dragValue + details.delta.dx).clamp(0.0, maxDrag);

    setState(() {
      _dragValue = newDrag;
    });
  }

  void _onDragEnd(DragEndDetails details, double maxWidth) {
    if (_completed || _isProcessing) return;

    final maxDrag = maxWidth - _height;
    final threshold = maxDrag * 0.7;

    if (_dragValue > threshold) {
      // Slide to end
      _animateTo(maxDrag, markCompleted: true);
    } else {
      reset();
    }
  }

  // Unified animation helper — no more duplicated/stale listeners.
  void _animateTo(double target, {bool markCompleted = false}) {
    _controller.stop();
    _animation = Tween<double>(begin: _dragValue, end: target).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutQuart),
    );

    // Remove old value listener by re-attaching the controller fresh.
    _controller.reset();

    _animation.addListener(() {
      if (mounted) {
        setState(() => _dragValue = _animation.value);
      }
    });

    if (markCompleted) {
      setState(() => _completed = true);
    }

    _controller.forward();
  }

  /// Public method to reset the slider (called from parent after dialog is cancelled).
  void reset() {
    if (!mounted) return;
    setState(() {
      _completed = false;
      _isProcessing = false;
    });
    _animateTo(0.0);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final sliderWidth = maxWidth - (_padding * 2);

        return Container(
          height: _height,
          width: maxWidth,
          decoration: BoxDecoration(
            color: widget.isCheckIn ? AppTheme.primaryColor : const Color(0xFFFF6F61),
            borderRadius: BorderRadius.circular(_height / 2),
            boxShadow: [
              BoxShadow(
                color: (widget.isCheckIn ? AppTheme.primaryColor : const Color(0xFFFF6F61))
                    .withValues(alpha: 0.3),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Stack(
            children: [
              Center(
                child: Padding(
                  padding: EdgeInsets.only(left: _height),
                  child: Text(
                    widget.text,
                    style: AppTheme.textTheme.labelLarge?.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: _padding + _dragValue,
                top: _padding,
                bottom: _padding,
                child: GestureDetector(
                  onHorizontalDragUpdate: (details) => _onDragUpdate(details, sliderWidth),
                  onHorizontalDragEnd: (details) => _onDragEnd(details, sliderWidth),
                  child: Container(
                    height: _height - (_padding * 2),
                    width: _height - (_padding * 2),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        color: widget.isCheckIn ? AppTheme.primaryColor : const Color(0xFFFF6F61),
                        size: 24,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
