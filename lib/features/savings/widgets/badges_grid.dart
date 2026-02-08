import 'package:flutter/material.dart';
import 'package:perkify/core/theme/app_theme.dart';

class Badge {
  final String name;
  final IconData icon;
  final Color color;
  final String description;
  final bool Function(double totalSavings, int savingsCount) isUnlocked;

  const Badge({
    required this.name,
    required this.icon,
    required this.color,
    required this.description,
    required this.isUnlocked,
  });
}

final allBadges = [
  Badge(
    name: 'First Save',
    icon: Icons.star_rounded,
    color: AppTheme.secondaryAmber,
    description: 'Use your first deal',
    isUnlocked: (total, count) => count >= 1,
  ),
  Badge(
    name: '₹500 Club',
    icon: Icons.workspace_premium_rounded,
    color: const Color(0xFFCD7F32), // Bronze
    description: 'Save ₹500 total',
    isUnlocked: (total, count) => total >= 500,
  ),
  Badge(
    name: '₹1000 Club',
    icon: Icons.workspace_premium_rounded,
    color: const Color(0xFFC0C0C0), // Silver
    description: 'Save ₹1,000 total',
    isUnlocked: (total, count) => total >= 1000,
  ),
  Badge(
    name: '₹5000 Club',
    icon: Icons.workspace_premium_rounded,
    color: const Color(0xFFFFD700), // Gold
    description: 'Save ₹5,000 total',
    isUnlocked: (total, count) => total >= 5000,
  ),
  Badge(
    name: 'Deal Hunter',
    icon: Icons.track_changes_rounded,
    color: AppTheme.primaryTeal,
    description: 'Use 10 deals',
    isUnlocked: (total, count) => count >= 10,
  ),
  Badge(
    name: 'Super Saver',
    icon: Icons.local_fire_department_rounded,
    color: AppTheme.tertiaryCoral,
    description: 'Use 25 deals',
    isUnlocked: (total, count) => count >= 25,
  ),
  Badge(
    name: '₹10K Legend',
    icon: Icons.emoji_events_rounded,
    color: AppTheme.vividPurple,
    description: 'Save ₹10,000 total',
    isUnlocked: (total, count) => total >= 10000,
  ),
  Badge(
    name: 'Centurion',
    icon: Icons.military_tech_rounded,
    color: AppTheme.electricBlue,
    description: 'Use 100 deals',
    isUnlocked: (total, count) => count >= 100,
  ),
];

class BadgesGrid extends StatelessWidget {
  const BadgesGrid({
    super.key,
    required this.totalSavings,
    required this.savingsCount,
  });

  final double totalSavings;
  final int savingsCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Achievements', style: theme.textTheme.titleMedium),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            childAspectRatio: 0.85,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: allBadges.length,
          itemBuilder: (context, index) {
            final badge = allBadges[index];
            final unlocked = badge.isUnlocked(totalSavings, savingsCount);

            return Container(
              decoration: BoxDecoration(
                color: theme.cardTheme.color,
                borderRadius: BorderRadius.circular(16),
                boxShadow: unlocked
                    ? [
                        BoxShadow(
                          color: badge.color.withValues(alpha: 0.25),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        badge.icon,
                        size: 32,
                        color: unlocked
                            ? badge.color
                            : theme.colorScheme.onSurface
                                .withValues(alpha: 0.2),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        badge.name,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: unlocked
                              ? theme.colorScheme.onSurface
                              : theme.colorScheme.onSurface
                                  .withValues(alpha: 0.3),
                        ),
                      ),
                    ],
                  ),
                  if (!unlocked)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Icon(
                        Icons.lock_rounded,
                        size: 14,
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.2),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
