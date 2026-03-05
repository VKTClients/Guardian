import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

class SubscriptionScreen extends StatelessWidget {
  const SubscriptionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: const Text('Subscription'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Current plan card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.primaryDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Guardian Premium',
                        style: TextStyle(
                          color: AppColors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Active',
                          style: TextStyle(
                            color: AppColors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'R29/month',
                    style: TextStyle(
                      color: AppColors.white.withOpacity(0.9),
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today,
                        color: AppColors.white,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Renews on 15 March 2026',
                        style: TextStyle(
                          color: AppColors.white.withOpacity(0.8),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Features
            Text(
              'Your Benefits',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),

            Container(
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
              child: Column(
                children: [
                  _FeatureRow(
                    icon: Icons.warning_rounded,
                    title: 'Unlimited Panic Alerts',
                    isIncluded: true,
                  ),
                  const Divider(height: 24),
                  _FeatureRow(
                    icon: Icons.people,
                    title: 'Up to 10 Emergency Contacts',
                    isIncluded: true,
                  ),
                  const Divider(height: 24),
                  _FeatureRow(
                    icon: Icons.map,
                    title: 'Full Risk Radar Access',
                    isIncluded: true,
                  ),
                  const Divider(height: 24),
                  _FeatureRow(
                    icon: Icons.fence,
                    title: 'Unlimited Geofences',
                    isIncluded: true,
                  ),
                  const Divider(height: 24),
                  _FeatureRow(
                    icon: Icons.family_restroom,
                    title: 'Family Circle',
                    isIncluded: true,
                  ),
                  const Divider(height: 24),
                  _FeatureRow(
                    icon: Icons.support_agent,
                    title: 'Priority Support',
                    isIncluded: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Spot fees
            Text(
              'Pay-Per-Use Services',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),

            Container(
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
              child: Column(
                children: [
                  _SpotFeeRow(
                    title: 'Security Dispatch',
                    description: 'Armed response to your location',
                    price: 'R150/dispatch',
                  ),
                  const Divider(height: 24),
                  _SpotFeeRow(
                    title: 'Escort Service',
                    description: 'Security escort for travel',
                    price: 'R200/hour',
                  ),
                  const Divider(height: 24),
                  _SpotFeeRow(
                    title: 'Patrol Request',
                    description: 'Area patrol check',
                    price: 'R75/patrol',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Manage subscription
            OutlinedButton(
              onPressed: () {
                // TODO: Manage subscription
              },
              child: const Text('Manage Subscription'),
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: () {
                  // TODO: Cancel subscription
                },
                child: Text(
                  'Cancel Subscription',
                  style: TextStyle(color: AppColors.grey500),
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool isIncluded;

  const _FeatureRow({
    required this.icon,
    required this.title,
    required this.isIncluded,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          color: isIncluded ? AppColors.primary : AppColors.grey400,
          size: 20,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
        Icon(
          isIncluded ? Icons.check_circle : Icons.cancel,
          color: isIncluded ? AppColors.success : AppColors.grey400,
          size: 20,
        ),
      ],
    );
  }
}

class _SpotFeeRow extends StatelessWidget {
  final String title;
  final String description;
  final String price;

  const _SpotFeeRow({
    required this.title,
    required this.description,
    required this.price,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(
                description,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.secondary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            price,
            style: const TextStyle(
              color: AppColors.secondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
