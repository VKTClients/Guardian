import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_theme.dart';
import '../../blocs/panic/panic_bloc.dart';

class PanicButton extends StatefulWidget {
  final double size;
  final VoidCallback? onLongPress;

  const PanicButton({
    super.key,
    this.size = 140,
    this.onLongPress,
  });

  @override
  State<PanicButton> createState() => _PanicButtonState();
}

class _PanicButtonState extends State<PanicButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PanicBloc, PanicState>(
      builder: (context, state) {
        final isIdle = state is PanicIdle;

        return AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: isIdle ? _pulseAnimation.value : 1.0,
              child: child,
            );
          },
          child: GestureDetector(
            onTap: isIdle
                ? () => context.read<PanicBloc>().add(PanicButtonPressed())
                : null,
            onLongPress: widget.onLongPress,
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.4),
                    blurRadius: 20,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.warning_rounded,
                      color: AppColors.white,
                      size: widget.size * 0.35,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'PANIC',
                      style: TextStyle(
                        color: AppColors.white,
                        fontSize: widget.size * 0.14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class PanicCountdownOverlay extends StatelessWidget {
  final int secondsRemaining;
  final VoidCallback onCancel;

  const PanicCountdownOverlay({
    super.key,
    required this.secondsRemaining,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primary,
      child: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '$secondsRemaining',
              style: const TextStyle(
                color: AppColors.white,
                fontSize: 120,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Sending alert in...',
              style: TextStyle(
                color: AppColors.white,
                fontSize: 24,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 48),
            _CancelSlider(onCancel: onCancel),
          ],
        ),
      ),
    );
  }
}

class _CancelSlider extends StatefulWidget {
  final VoidCallback onCancel;

  const _CancelSlider({required this.onCancel});

  @override
  State<_CancelSlider> createState() => _CancelSliderState();
}

class _CancelSliderState extends State<_CancelSlider> {
  double _dragPosition = 0;
  final double _maxDrag = 200;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 280,
      height: 60,
      decoration: BoxDecoration(
        color: AppColors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Stack(
        children: [
          Center(
            child: Text(
              'Slide to cancel',
              style: TextStyle(
                color: AppColors.white.withOpacity(0.8),
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Positioned(
            left: _dragPosition,
            top: 5,
            child: GestureDetector(
              onHorizontalDragUpdate: (details) {
                setState(() {
                  _dragPosition += details.delta.dx;
                  _dragPosition = _dragPosition.clamp(0, _maxDrag);
                });
              },
              onHorizontalDragEnd: (details) {
                if (_dragPosition >= _maxDrag * 0.8) {
                  widget.onCancel();
                } else {
                  setState(() {
                    _dragPosition = 0;
                  });
                }
              },
              child: Container(
                width: 50,
                height: 50,
                decoration: const BoxDecoration(
                  color: AppColors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.chevron_right,
                  color: AppColors.primary,
                  size: 30,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
