import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:wargame/api/territory.api.dart';
import 'package:wargame/models/territory.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Mock territory class for the sake of the UI demonstration.
/// Remove this and use your actual model in production.

class TerritoryInfoSheet extends StatelessWidget {
  const TerritoryInfoSheet({
    super.key,
    required this.territoryUI,
    required this.territoryData,
  });

  final TerritoryUI territoryUI;
  final TerritoryData territoryData;

  static Future<void> show(
    BuildContext context,
    TerritoryUI territoryUI,
    TerritoryData territoryData,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (context) => TerritoryInfoSheet(
        territoryUI: territoryUI,
        territoryData: territoryData,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          height: screenHeight * 0.85,
          width: double.infinity,
          decoration: BoxDecoration(
            // Use theme surface color with opacity for the glassmorphism base
            color: colorScheme.surface.withOpacity(0.85),
            border: Border(
              top: BorderSide(
                color: colorScheme.primary.withOpacity(0.3),
                width: 2,
              ),
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                _buildDragHandle(theme),
                _buildHeader(context, theme),
                Divider(
                  color: colorScheme.outline.withOpacity(0.5),
                  thickness: 1.5,
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 8.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildTerritoryDetails(theme),
                        const SizedBox(height: 24),
                        _buildUpgradeView(theme),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDragHandle(ThemeData theme) {
    return Container(
      margin: const EdgeInsets.only(top: 12, bottom: 8),
      width: 48,
      height: 4,
      decoration: BoxDecoration(
        color: theme.colorScheme.outline,
        borderRadius: BorderRadius.circular(2),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withOpacity(0.5),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ThemeData theme) {
    final colorScheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        children: [
          // Country Flag Placeholder
          Container(
            width: 48,
            height: 32,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: colorScheme.outline, width: 1.5),
            ),
            clipBehavior: Clip.antiAlias,
            child: SvgPicture.asset(
              'assets/flags/${territoryData.ownerCountryCode.toLowerCase()}.svg',
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 16),
          // Titles
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "${territoryData.ownerCountryName.toUpperCase()} (${territoryUI.country.toUpperCase()})",
                  style: TextStyle(
                    color: colorScheme.onSurfaceVariant,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                Text(
                  territoryUI.name.toUpperCase(),
                  style: TextStyle(
                    color: colorScheme.onSurface,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.0,
                    shadows: [
                      Shadow(
                        color: theme.shadowColor,
                        blurRadius: 4,
                        offset: const Offset(1, 1),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Close button
          IconButton(
            icon: Icon(Icons.close, color: colorScheme.onSurfaceVariant),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _buildTerritoryDetails(ThemeData theme) {
    final colorScheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        // Slightly darker inner container
        color: colorScheme.surfaceContainerHighest.withOpacity(0.6),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colorScheme.outline, width: 1.5),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildDetailItem(
            theme,
            Icons.groups,
            'POPULATION',
            territoryUI.population.toString(),
          ),
          _buildDetailItem(
            theme,
            Icons.military_tech,
            'TROOPS',
            territoryUI.troops.toString(),
          ),
          _buildDetailItem(theme, Icons.factory, 'PRODUCTION', '${1 + 1}/hr'),
        ],
      ),
    );
  }

  Widget _buildDetailItem(
    ThemeData theme,
    IconData icon,
    String label,
    String value,
  ) {
    final colorScheme = theme.colorScheme;
    return Column(
      children: [
        Icon(
          icon,
          color: colorScheme.primary,
          size: 28,
          shadows: [Shadow(color: colorScheme.primary, blurRadius: 8)],
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            color: colorScheme.onSurface,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: colorScheme.onSurfaceVariant,
            fontSize: 10,
            letterSpacing: 1.0,
          ),
        ),
      ],
    );
  }

  Widget _buildUpgradeView(ThemeData theme) {
    final colorScheme = theme.colorScheme;

    // We define a fixed height for the whole block.
    // By giving the image a width equal to this height, it becomes a perfect square.
    const double blockHeight = 200.0;

    return Container(
      height: blockHeight,
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colorScheme.outline, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withOpacity(0.4),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // LEFT SIDE: Square Building Image
          Container(
            width: blockHeight, // Width == Height, perfectly square
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainer,
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(7),
              ),
              image: const DecorationImage(
                image: NetworkImage(
                  'https://images.unsplash.com/photo-1584347713437-020583b6329c?auto=format&fit=crop&q=80&w=400&h=200',
                ),
                fit: BoxFit.cover,
                colorFilter: ColorFilter.mode(Colors.black54, BlendMode.darken),
              ),
            ),
            child: Center(
              child: Icon(
                Icons.shield,
                size: 48,
                color: Colors.white.withOpacity(0.3),
              ),
            ),
          ),

          // RIGHT SIDE: Details and Upgrade Button
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(8.0), // Reduced padding
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment:
                    MainAxisAlignment.spaceBetween, // Spread elements evenly
                children: [
                  // Title and Level
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'BUNKER',
                        style: TextStyle(
                          color: colorScheme.onSurface,
                          fontSize: 16, // Slightly smaller font
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const Spacer(),
                      // Level indicator taking space previously used by progress bar
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: colorScheme.outline.withOpacity(0.5),
                          ),
                        ),
                        child: Text(
                          'LVL 1',
                          style: TextStyle(
                            color: colorScheme.onSurfaceVariant,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Stats Block
                  Column(
                    children: [
                      _buildStatRow(theme, Icons.security, 'DEFENSE', '+12%'),
                      _buildStatRow(theme, Icons.groups, 'CAPACITY', '+20%'),
                      _buildStatRow(theme, Icons.shield_moon, 'ARMOR', '+8%'),
                    ],
                  ),

                  // Upgrade Button
                  _buildUpgradeButton(theme),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatRow(
    ThemeData theme,
    IconData icon,
    String label,
    String bonus,
  ) {
    final colorScheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4.0),
      child: Row(
        children: [
          Icon(icon, color: colorScheme.onSurfaceVariant, size: 14),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: colorScheme.onSurfaceVariant,
                fontSize: 10,
                letterSpacing: 0.5,
              ),
            ),
          ),
          Text(
            bonus,
            style: TextStyle(
              color: colorScheme.primary,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              shadows: [Shadow(color: colorScheme.primary, blurRadius: 4)],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpgradeButton(ThemeData theme) {
    final colorScheme = theme.colorScheme;
    return GestureDetector(
      onTap: () {
        // Handle upgrade logic
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          border: Border.all(color: colorScheme.primary, width: 1.5),
          borderRadius: BorderRadius.circular(4),
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [colorScheme.primary.withOpacity(0.2), Colors.transparent],
          ),
          boxShadow: [
            BoxShadow(
              color: colorScheme.primary.withOpacity(0.1),
              blurRadius: 4,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Column(
          children: [
            Text(
              'UPGRADE',
              style: TextStyle(
                color: colorScheme.primary,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 2.0,
                shadows: [Shadow(color: colorScheme.primary, blurRadius: 4)],
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildCostItem(theme, Icons.monetization_on, '24.5k'),
                const SizedBox(width: 12),
                _buildCostItem(theme, Icons.view_in_ar, '18.2k'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCostItem(ThemeData theme, IconData icon, String amount) {
    return Row(
      children: [
        Icon(icon, color: theme.colorScheme.onSurfaceVariant, size: 12),
        const SizedBox(width: 4),
        Text(
          amount,
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
