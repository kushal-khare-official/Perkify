import 'package:flutter/material.dart';

enum DealCategory {
  shopping('Shopping', Icons.shopping_bag_rounded, Color(0xFF00C853)),
  food('Food & Dining', Icons.restaurant_rounded, Color(0xFFFF9100)),
  travel('Travel', Icons.flight_rounded, Color(0xFF2979FF)),
  entertainment('Entertainment', Icons.movie_rounded, Color(0xFFFF4081)),
  health('Health & Fitness', Icons.fitness_center_rounded, Color(0xFF00BCD4)),
  finance('Finance', Icons.account_balance_rounded, Color(0xFF546E7A)),
  electronics('Electronics', Icons.devices_rounded, Color(0xFF7C4DFF)),
  other('Other', Icons.local_offer_rounded, Color(0xFF90A4AE));

  const DealCategory(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;

  /// Light tint of the category color for card backgrounds
  Color get tint => color.withValues(alpha: 0.10);

  /// Slightly stronger tint for selected states
  Color get selectedTint => color.withValues(alpha: 0.20);
}
