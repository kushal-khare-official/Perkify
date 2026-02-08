import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:perkify/data/models/custom_category.dart';
import 'package:perkify/data/models/transaction.dart';
import 'package:perkify/data/repositories/transaction_repository.dart';

/// Result of the category picker — either a built-in or custom category.
class CategoryPickerResult {
  final SpendCategory? builtIn;
  final int? customCategoryId;
  final String label;

  const CategoryPickerResult.builtIn(SpendCategory cat)
      : builtIn = cat,
        customCategoryId = null,
        label = '';

  const CategoryPickerResult.custom(int id, this.label)
      : builtIn = null,
        customCategoryId = id;
}

/// Shows a bottom sheet with all built-in + custom categories.
/// Returns a [CategoryPickerResult] when the user taps one, or null on dismiss.
Future<CategoryPickerResult?> showCategoryPickerSheet(
  BuildContext context,
  WidgetRef ref, {
  SpendCategory? currentCategory,
}) {
  return showModalBottomSheet<CategoryPickerResult>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _CategoryPickerContent(
      ref: ref,
      currentCategory: currentCategory,
    ),
  );
}

class _CategoryPickerContent extends StatelessWidget {
  const _CategoryPickerContent({
    required this.ref,
    this.currentCategory,
  });

  final WidgetRef ref;
  final SpendCategory? currentCategory;

  static const _builtInIcons = <SpendCategory, IconData>{
    SpendCategory.food: Icons.restaurant_rounded,
    SpendCategory.shopping: Icons.shopping_bag_rounded,
    SpendCategory.transport: Icons.directions_car_rounded,
    SpendCategory.bills: Icons.receipt_long_rounded,
    SpendCategory.entertainment: Icons.movie_rounded,
    SpendCategory.health: Icons.local_hospital_rounded,
    SpendCategory.travel: Icons.flight_rounded,
    SpendCategory.transfers: Icons.swap_horiz_rounded,
    SpendCategory.subscriptions: Icons.subscriptions_rounded,
    SpendCategory.investments: Icons.trending_up_rounded,
    SpendCategory.salary: Icons.account_balance_wallet_rounded,
    SpendCategory.creditCardBill: Icons.credit_card_rounded,
    SpendCategory.investmentWithdrawal: Icons.savings_rounded,
    SpendCategory.other: Icons.category_rounded,
  };

  static const _builtInColors = <SpendCategory, Color>{
    SpendCategory.food: Color(0xFFFF9100),
    SpendCategory.shopping: Color(0xFF00C853),
    SpendCategory.transport: Color(0xFF2979FF),
    SpendCategory.bills: Color(0xFF546E7A),
    SpendCategory.entertainment: Color(0xFFFF4081),
    SpendCategory.health: Color(0xFF00BCD4),
    SpendCategory.travel: Color(0xFF7C4DFF),
    SpendCategory.transfers: Color(0xFF78909C),
    SpendCategory.subscriptions: Color(0xFFE040FB),
    SpendCategory.investments: Color(0xFF6200EA),
    SpendCategory.salary: Color(0xFF00E676),
    SpendCategory.creditCardBill: Color(0xFFD50000),
    SpendCategory.investmentWithdrawal: Color(0xFF00897B),
    SpendCategory.other: Color(0xFF90A4AE),
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final customCats = ref.watch(customCategoriesProvider);

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.85,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            // Handle
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Text(
                    'Select Category',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => _showCreateCategoryDialog(context),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('New'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                children: [
                  // Built-in categories
                  Text(
                    'Built-in Categories',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildGrid(
                    context,
                    SpendCategory.values.map((cat) {
                      return _CategoryItem(
                        label: cat.label,
                        icon: _builtInIcons[cat] ?? Icons.category_rounded,
                        color:
                            _builtInColors[cat] ?? const Color(0xFF90A4AE),
                        isSelected: cat == currentCategory,
                        onTap: () => Navigator.of(context)
                            .pop(CategoryPickerResult.builtIn(cat)),
                      );
                    }).toList(),
                  ),
                  // Custom categories
                  customCats.when(
                    data: (cats) {
                      if (cats.isEmpty) return const SizedBox.shrink();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 16),
                          Text(
                            'Your Categories',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.5),
                            ),
                          ),
                          const SizedBox(height: 8),
                          _buildGrid(
                            context,
                            cats.map((cat) {
                              return _CategoryItem(
                                label: cat.name,
                                icon: cat.icon,
                                color: cat.color,
                                isSelected: false,
                                onTap: () => Navigator.of(context).pop(
                                  CategoryPickerResult.custom(
                                      cat.id!, cat.name),
                                ),
                                onLongPress: () =>
                                    _showEditDeleteSheet(context, cat),
                              );
                            }).toList(),
                          ),
                        ],
                      );
                    },
                    loading: () => const SizedBox.shrink(),
                    error: (_, _) => const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildGrid(BuildContext context, List<_CategoryItem> items) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: items,
    );
  }

  static const _displayTypeOptions = <CategoryDisplayType, (String, IconData, Color)>{
    CategoryDisplayType.expense: ('Expense', Icons.arrow_downward_rounded, Colors.red),
    CategoryDisplayType.investment: ('Investment', Icons.trending_up_rounded, Colors.blue),
    CategoryDisplayType.transfer: ('Transfer', Icons.swap_horiz_rounded, Colors.grey),
    CategoryDisplayType.credit: ('Credit', Icons.arrow_upward_rounded, Colors.green),
  };

  void _showCreateCategoryDialog(BuildContext context) {
    final nameController = TextEditingController();
    String selectedIcon = 'category_rounded';
    int selectedColor = 0xFF90A4AE;
    CategoryDisplayType selectedDisplayType = CategoryDisplayType.expense;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setDialogState) {
          final theme = Theme.of(ctx);
          return AlertDialog(
            title: const Text('New Category'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Category Name',
                      hintText: 'e.g. Education, Pets, Gifts',
                    ),
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 16),
                  Text('Type',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.6),
                      )),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: CategoryDisplayType.values.map((type) {
                      final (label, icon, color) = _displayTypeOptions[type]!;
                      final isSelected = type == selectedDisplayType;
                      return GestureDetector(
                        onTap: () => setDialogState(
                            () => selectedDisplayType = type),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? color.withValues(alpha: 0.15)
                                : theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(8),
                            border: isSelected
                                ? Border.all(color: color, width: 2)
                                : null,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(icon, size: 16, color: color),
                              const SizedBox(width: 4),
                              Text(
                                label,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: isSelected
                                      ? color
                                      : theme.colorScheme.onSurface
                                          .withValues(alpha: 0.7),
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  Text('Icon',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.6),
                      )),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children:
                        CustomCategory.availableIconNames.map((iconName) {
                      final isSelected = iconName == selectedIcon;
                      return GestureDetector(
                        onTap: () =>
                            setDialogState(() => selectedIcon = iconName),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? theme.colorScheme.primary
                                    .withValues(alpha: 0.15)
                                : theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(8),
                            border: isSelected
                                ? Border.all(
                                    color: theme.colorScheme.primary,
                                    width: 2)
                                : null,
                          ),
                          child: Icon(
                            CustomCategory.resolveIcon(iconName),
                            size: 18,
                            color: isSelected
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurface
                                    .withValues(alpha: 0.6),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  Text('Color',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.6),
                      )),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: CustomCategory.availableColors.map((colorVal) {
                      final isSelected = colorVal == selectedColor;
                      return GestureDetector(
                        onTap: () =>
                            setDialogState(() => selectedColor = colorVal),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: Color(colorVal),
                            shape: BoxShape.circle,
                            border: isSelected
                                ? Border.all(
                                    color: theme.colorScheme.onSurface,
                                    width: 3)
                                : null,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () async {
                  final name = nameController.text.trim();
                  if (name.isEmpty) return;
                  final dao = ref.read(customCategoryDaoProvider);
                  final id = await dao.insert(CustomCategory(
                    name: name,
                    iconName: selectedIcon,
                    colorValue: selectedColor,
                    displayType: selectedDisplayType,
                  ));
                  ref.invalidate(customCategoriesProvider);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  // Return the newly created category
                  if (context.mounted) {
                    Navigator.of(context).pop(
                      CategoryPickerResult.custom(id, name),
                    );
                  }
                },
                child: const Text('Create'),
              ),
            ],
          );
        });
      },
    );
  }

  void _showEditDeleteSheet(BuildContext context, CustomCategory cat) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                cat.name,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.edit_rounded),
                title: const Text('Edit'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _showEditCategoryDialog(context, cat);
                },
              ),
              ListTile(
                leading: Icon(Icons.delete_rounded, color: Colors.red[400]),
                title: Text('Delete',
                    style: TextStyle(color: Colors.red[400])),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (dCtx) => AlertDialog(
                      title: const Text('Delete Category'),
                      content: Text(
                          'Delete "${cat.name}"? Transactions using it will revert to their original category.'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(dCtx).pop(false),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          style: FilledButton.styleFrom(
                              backgroundColor: Colors.red),
                          onPressed: () => Navigator.of(dCtx).pop(true),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );
                  if (confirm == true) {
                    final dao = ref.read(customCategoryDaoProvider);
                    await dao.delete(cat.id!);
                    ref.invalidate(customCategoriesProvider);
                  }
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  void _showEditCategoryDialog(BuildContext context, CustomCategory cat) {
    final nameController = TextEditingController(text: cat.name);
    String selectedIcon = cat.iconName;
    int selectedColor = cat.colorValue;
    CategoryDisplayType selectedDisplayType = cat.displayType;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setDialogState) {
          final theme = Theme.of(ctx);
          return AlertDialog(
            title: const Text('Edit Category'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Category Name',
                    ),
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 16),
                  Text('Type',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.6),
                      )),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: CategoryDisplayType.values.map((type) {
                      final (label, icon, color) = _displayTypeOptions[type]!;
                      final isSelected = type == selectedDisplayType;
                      return GestureDetector(
                        onTap: () => setDialogState(
                            () => selectedDisplayType = type),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? color.withValues(alpha: 0.15)
                                : theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(8),
                            border: isSelected
                                ? Border.all(color: color, width: 2)
                                : null,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(icon, size: 16, color: color),
                              const SizedBox(width: 4),
                              Text(
                                label,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: isSelected
                                      ? color
                                      : theme.colorScheme.onSurface
                                          .withValues(alpha: 0.7),
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  Text('Icon',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.6),
                      )),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children:
                        CustomCategory.availableIconNames.map((iconName) {
                      final isSelected = iconName == selectedIcon;
                      return GestureDetector(
                        onTap: () =>
                            setDialogState(() => selectedIcon = iconName),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? theme.colorScheme.primary
                                    .withValues(alpha: 0.15)
                                : theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(8),
                            border: isSelected
                                ? Border.all(
                                    color: theme.colorScheme.primary,
                                    width: 2)
                                : null,
                          ),
                          child: Icon(
                            CustomCategory.resolveIcon(iconName),
                            size: 18,
                            color: isSelected
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurface
                                    .withValues(alpha: 0.6),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  Text('Color',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.6),
                      )),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: CustomCategory.availableColors.map((colorVal) {
                      final isSelected = colorVal == selectedColor;
                      return GestureDetector(
                        onTap: () =>
                            setDialogState(() => selectedColor = colorVal),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: Color(colorVal),
                            shape: BoxShape.circle,
                            border: isSelected
                                ? Border.all(
                                    color: theme.colorScheme.onSurface,
                                    width: 3)
                                : null,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () async {
                  final name = nameController.text.trim();
                  if (name.isEmpty) return;
                  final dao = ref.read(customCategoryDaoProvider);
                  await dao.update(cat.copyWith(
                    name: name,
                    iconName: selectedIcon,
                    colorValue: selectedColor,
                    displayType: selectedDisplayType,
                  ));
                  ref.invalidate(customCategoriesProvider);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                child: const Text('Save'),
              ),
            ],
          );
        });
      },
    );
  }
}

class _CategoryItem extends StatelessWidget {
  const _CategoryItem({
    required this.label,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.onTap,
    this.onLongPress,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        width: 100,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.15)
              : theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
          border: isSelected
              ? Border.all(color: color, width: 2)
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 4),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight:
                    isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
