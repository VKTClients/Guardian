import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

class FamilyCircleScreen extends StatelessWidget {
  const FamilyCircleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: const Text('Family Circle'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_outlined),
            onPressed: () {
              // TODO: Invite member
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Circle info card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.secondary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.secondary.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: AppColors.secondary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.people,
                      color: AppColors.white,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'My Family',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        Text(
                          '4 members',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      // TODO: Show invite code
                    },
                    child: const Text('Invite'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Members section
            Text(
              'Members',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),

            _MemberCard(
              name: 'You',
              status: 'Home',
              lastSeen: 'Now',
              batteryLevel: 85,
              isOnline: true,
              isYou: true,
            ),
            const SizedBox(height: 8),
            _MemberCard(
              name: 'Mom',
              status: 'Work',
              lastSeen: '5 min ago',
              batteryLevel: 62,
              isOnline: true,
            ),
            const SizedBox(height: 8),
            _MemberCard(
              name: 'Dad',
              status: 'Driving',
              lastSeen: '2 min ago',
              batteryLevel: 45,
              isOnline: true,
            ),
            const SizedBox(height: 8),
            _MemberCard(
              name: 'Sister',
              status: 'Unknown',
              lastSeen: '1 hour ago',
              batteryLevel: 20,
              isOnline: false,
            ),

            const SizedBox(height: 24),

            // Phase 3 notice
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.grey100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: AppColors.grey500,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Coming Soon',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          'Real-time location sharing, movement history, and more features are coming in the next update.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MemberCard extends StatelessWidget {
  final String name;
  final String status;
  final String lastSeen;
  final int batteryLevel;
  final bool isOnline;
  final bool isYou;

  const _MemberCard({
    required this.name,
    required this.status,
    required this.lastSeen,
    required this.batteryLevel,
    required this.isOnline,
    this.isYou = false,
  });

  Color get _batteryColor {
    if (batteryLevel > 50) return AppColors.success;
    if (batteryLevel > 20) return AppColors.warning;
    return AppColors.error;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: AppColors.grey200.withOpacity(0.5),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Avatar with online indicator
          Stack(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.grey200,
                child: Text(
                  name[0].toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.grey600,
                    fontWeight: FontWeight.w600,
                    fontSize: 18,
                  ),
                ),
              ),
              if (isOnline)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: AppColors.success,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.white, width: 2),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (isYou) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'You',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Icon(
                      Icons.location_on,
                      size: 12,
                      color: isOnline ? AppColors.grey500 : AppColors.grey400,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      status,
                      style: TextStyle(
                        fontSize: 12,
                        color: isOnline ? AppColors.grey600 : AppColors.grey400,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '• $lastSeen',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Battery
          Column(
            children: [
              Row(
                children: [
                  Icon(
                    batteryLevel > 20
                        ? Icons.battery_std
                        : Icons.battery_alert,
                    size: 16,
                    color: _batteryColor,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '$batteryLevel%',
                    style: TextStyle(
                      fontSize: 12,
                      color: _batteryColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
