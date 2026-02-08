import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

/// How a custom category's transactions are displayed.
enum CategoryDisplayType {
  expense,    // red, - sign
  investment, // blue, no sign
  transfer,   // grey, +/- based on transaction type
  credit,     // green, + sign
}

/// A user-created spending category.
class CustomCategory extends Equatable {
  final int? id;
  final String name;
  final String iconName;
  final int colorValue;
  final CategoryDisplayType displayType;

  const CustomCategory({
    this.id,
    required this.name,
    this.iconName = 'category_rounded',
    this.colorValue = 0xFF90A4AE,
    this.displayType = CategoryDisplayType.expense,
  });

  Color get color => Color(colorValue);

  IconData get icon => _iconMap[iconName] ?? Icons.category_rounded;

  CustomCategory copyWith({
    int? id,
    String? name,
    String? iconName,
    int? colorValue,
    CategoryDisplayType? displayType,
  }) {
    return CustomCategory(
      id: id ?? this.id,
      name: name ?? this.name,
      iconName: iconName ?? this.iconName,
      colorValue: colorValue ?? this.colorValue,
      displayType: displayType ?? this.displayType,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'iconName': iconName,
      'colorValue': colorValue,
      'displayType': displayType.index,
    };
  }

  factory CustomCategory.fromMap(Map<String, dynamic> map) {
    return CustomCategory(
      id: map['id'] as int?,
      name: map['name'] as String? ?? 'Custom',
      iconName: map['iconName'] as String? ?? 'category_rounded',
      colorValue: map['colorValue'] as int? ?? 0xFF90A4AE,
      displayType: CategoryDisplayType.values[
          ((map['displayType'] as int?) ?? 0)
              .clamp(0, CategoryDisplayType.values.length - 1)],
    );
  }

  @override
  List<Object?> get props => [id, name, iconName, colorValue, displayType];

  /// Predefined icon choices for custom categories.
  static const Map<String, IconData> _iconMap = {
    'category_rounded': Icons.category_rounded,
    'restaurant_rounded': Icons.restaurant_rounded,
    'shopping_bag_rounded': Icons.shopping_bag_rounded,
    'directions_car_rounded': Icons.directions_car_rounded,
    'receipt_long_rounded': Icons.receipt_long_rounded,
    'movie_rounded': Icons.movie_rounded,
    'local_hospital_rounded': Icons.local_hospital_rounded,
    'flight_rounded': Icons.flight_rounded,
    'swap_horiz_rounded': Icons.swap_horiz_rounded,
    'subscriptions_rounded': Icons.subscriptions_rounded,
    'trending_up_rounded': Icons.trending_up_rounded,
    'account_balance_wallet_rounded': Icons.account_balance_wallet_rounded,
    'school_rounded': Icons.school_rounded,
    'pets_rounded': Icons.pets_rounded,
    'child_care_rounded': Icons.child_care_rounded,
    'home_rounded': Icons.home_rounded,
    'fitness_center_rounded': Icons.fitness_center_rounded,
    'local_cafe_rounded': Icons.local_cafe_rounded,
    'brush_rounded': Icons.brush_rounded,
    'card_giftcard_rounded': Icons.card_giftcard_rounded,
    'build_rounded': Icons.build_rounded,
    'local_gas_station_rounded': Icons.local_gas_station_rounded,
  };

  /// Available icon names for the category picker UI.
  static List<String> get availableIconNames => _iconMap.keys.toList();

  /// Resolve an icon name to an IconData.
  static IconData resolveIcon(String name) =>
      _iconMap[name] ?? Icons.category_rounded;

  /// Available color choices.
  static const List<int> availableColors = [
    0xFFFF9100, // orange
    0xFF00C853, // green
    0xFF2979FF, // blue
    0xFF546E7A, // blue grey
    0xFFFF4081, // pink
    0xFF00BCD4, // cyan
    0xFF7C4DFF, // purple
    0xFF78909C, // grey
    0xFFE040FB, // magenta
    0xFF6200EA, // deep purple
    0xFF00E676, // light green
    0xFF90A4AE, // light grey
    0xFFFF5252, // red
    0xFFFFD740, // amber
    0xFF18FFFF, // light blue
    0xFF69F0AE, // teal
  ];
}
