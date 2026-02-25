import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class SlideActionButton extends StatefulWidget {
  final String text;
  final VoidCallback onSlideComplete;
  final Color baseColor;
  final Color iconColor;
  final bool isCheckIn; // true for Check In (Blue/Green), false for Check Out (Red/Orange)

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
  double _dragValue = 0.0;
  final double _height = 56.0;
  final double _padding = 4.0;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 300));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDragUpdate(DragUpdateDetails details, double maxWidth) {
    if (_completed) return;
    
    final maxDrag = maxWidth - _height;
    double newDrag = _dragValue + details.delta.dx;
    
    // Clamp
    newDrag = newDrag.clamp(0.0, maxDrag);

    setState(() {
      _dragValue = newDrag;
    });
  }

  void _onDragEnd(DragEndDetails details, double maxWidth) {
    if (_completed) return;

    final maxDrag = maxWidth - _height;
    final threshold = maxDrag * 0.7; // 70% threshold

    if (_dragValue > threshold) {
      // Animate to completion
      final currentDrag = _dragValue;
      _controller.reset(); // Reset before starting new animation
      
      final animation = Tween<double>(begin: currentDrag, end: maxDrag).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeOutQuart), // Smoother
      );
      
      animation.addListener(() {
        setState(() {
          _dragValue = animation.value;
        });
      });

      animation.addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          setState(() {
            _completed = true;
          });
          widget.onSlideComplete();
        }
      });
      
      _controller.forward();
    } else {
      reset();
    }
  }

  void reset() {
    // Public method to reset the slider
    if (!mounted) return;
    setState(() {
      _completed = false;
    });
    
    final currentDrag = _dragValue;
    _controller.reset();
    
    final animation = Tween<double>(begin: currentDrag, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );
    
    animation.addListener(() {
      if (mounted) {
        setState(() {
          _dragValue = animation.value;
        });
      }
    });
    
    _controller.forward();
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
                color: (widget.isCheckIn ? AppTheme.primaryColor : const Color(0xFFFF6F61)).withOpacity(0.3),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Center Text
              Center(
                child: Padding(
                  padding: EdgeInsets.only(left: _height), // Offset text slightly
                  child: Text(
                    widget.text,
                    style: AppTheme.textTheme.labelLarge?.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),

              // Draggable Handle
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
