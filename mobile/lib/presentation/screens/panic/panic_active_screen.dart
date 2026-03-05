import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../blocs/panic/panic_bloc.dart';

class PanicActiveScreen extends StatelessWidget {
  const PanicActiveScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PanicBloc, PanicState>(
      listener: (context, state) {
        if (state is PanicIdle) {
          context.go('/home');
        }
      },
      builder: (context, state) {
        if (state is! PanicActive) {
          return const SizedBox.shrink();
        }

        return Scaffold(
          backgroundColor: AppColors.primary,
          body: SafeArea(
            child: Column(
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.white.withOpacity(0.5),
                              blurRadius: 8,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'PANIC ACTIVE',
                        style: TextStyle(
                          color: AppColors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 2,
                        ),
                      ),
                    ],
                  ),
                ),

                const Divider(color: Colors.white24, height: 1),

                // Status updates
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _StatusItem(
                          icon: Icons.check_circle,
                          text: 'Alert sent successfully',
                          isComplete: true,
                        ),
                        const SizedBox(height: 16),
                        _StatusItem(
                          icon: Icons.location_on,
                          text: 'Location sharing active',
                          isComplete: true,
                        ),
                        const SizedBox(height: 16),
                        _StatusItem(
                          icon: Icons.sms,
                          text: 'SMS delivered',
                          isComplete: state.panicEvent.status.index >= 2,
                        ),
                        const SizedBox(height: 16),
                        _StatusItem(
                          icon: Icons.people,
                          text: '${state.contactsNotified}/${state.totalContacts} contacts notified',
                          isComplete: state.contactsNotified == state.totalContacts,
                        ),

                        const SizedBox(height: 32),

                        // Location info
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Your Location',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${state.panicEvent.latitude.toStringAsFixed(6)}, ${state.panicEvent.longitude.toStringAsFixed(6)}',
                                style: const TextStyle(
                                  color: AppColors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              if (state.panicEvent.accuracyMeters != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  'Accuracy: ${state.panicEvent.accuracyMeters!.toStringAsFixed(0)}m',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),

                        const Spacer(),

                        // Last update time
                        Center(
                          child: Text(
                            'Last update: ${_formatTime(state.panicEvent.triggeredAt)}',
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // I'm Safe button
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => _showSafeConfirmation(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success,
                        foregroundColor: AppColors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: const Text(
                        "I'M SAFE",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);

    if (diff.inSeconds < 60) {
      return '${diff.inSeconds}s ago';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    } else {
      return '${diff.inHours}h ago';
    }
  }

  void _showSafeConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm you are safe'),
        content: const Text(
          'This will notify your contacts that you are safe and end the emergency alert.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              context.read<PanicBloc>().add(const PanicResolved());
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.success,
            ),
            child: const Text("Yes, I'm Safe"),
          ),
        ],
      ),
    );
  }
}

class _StatusItem extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool isComplete;

  const _StatusItem({
    required this.icon,
    required this.text,
    required this.isComplete,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          isComplete ? Icons.check_circle : Icons.radio_button_unchecked,
          color: isComplete ? AppColors.white : Colors.white54,
          size: 24,
        ),
        const SizedBox(width: 12),
        Text(
          text,
          style: TextStyle(
            color: isComplete ? AppColors.white : Colors.white54,
            fontSize: 16,
            fontWeight: isComplete ? FontWeight.w500 : FontWeight.w400,
          ),
        ),
      ],
    );
  }
}
