import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

class GeofencesScreen extends StatelessWidget {
  const GeofencesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: const Text('Geofences'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              // TODO: Add geofence
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _GeofenceCard(
            name: 'Home',
            address: '123 Main Street, Sandton',
            radius: 200,
            type: GeofenceType.safeZone,
            isActive: true,
          ),
          const SizedBox(height: 12),
          _GeofenceCard(
            name: 'Work',
            address: '456 Business Park, Rosebank',
            radius: 150,
            type: GeofenceType.safeZone,
            isActive: true,
          ),
          const SizedBox(height: 24),
          Text(
            'How Geofences Work',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.secondary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.shield, color: AppColors.success, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Safe Zones',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Get notified when family members leave these areas.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(Icons.warning, color: AppColors.warning, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Danger Zones',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Get alerts when entering high-risk areas.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum GeofenceType { safeZone, dangerZone }

class _GeofenceCard extends StatelessWidget {
  final String name;
  final String address;
  final int radius;
  final GeofenceType type;
  final bool isActive;

  const _GeofenceCard({
    required this.name,
    required this.address,
    required this.radius,
    required this.type,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    final color = type == GeofenceType.safeZone
        ? AppColors.success
        : AppColors.warning;

    return Container(
      padding: const EdgeInsets.all(16),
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
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              type == GeofenceType.safeZone
                  ? Icons.home
                  : Icons.warning_amber,
              color: color,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  address,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 4),
                Text(
                  '${radius}m radius',
                  style: TextStyle(
                    fontSize: 11,
                    color: color,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: isActive,
            onChanged: (value) {},
            activeColor: color,
          ),
        ],
      ),
    );
  }
}
