import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:wargame/api/territory.api.dart';
import 'package:wargame/api/troop.api.dart';
import 'package:wargame/models/territory.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Mock territory class for the sake of the UI demonstration.
/// Remove this and use your actual model in production.

class TerritoryInfoSheet extends StatefulWidget {
  const TerritoryInfoSheet({
    super.key,
    required this.territoryUI,
    required this.territoryData,
    required this.gameId,
  });

  final TerritoryUI territoryUI;
  final TerritoryData territoryData;

  /// Needed for every /troops/:gameId/* call.
  final int gameId;

  static Future show(
    BuildContext context,
    TerritoryUI territoryUI,
    TerritoryData territoryData, {
    required int gameId,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (context) => TerritoryInfoSheet(
        territoryUI: territoryUI,
        territoryData: territoryData,
        gameId: gameId,
      ),
    );
  }

  @override
  State<TerritoryInfoSheet> createState() => _TerritoryInfoSheetState();
}

class _TerritoryInfoSheetState extends State<TerritoryInfoSheet> {
  final TroopApi _troopApi = TroopApi();

  bool _isLoadingTypes = true;
  List<TroopBuildDetails> _troopTypes = [];
  String? _typesError;

  bool _isLoadingTroops = true;
  List<Troop> _troopsOnField = [];

  // Id of the troop type currently being submitted, so we can show a
  // spinner on its button and block double-taps.
  int? _buildingTroopTypeId;

  static const List<String> _mockTroopNames = [
    'Infantry',
    'Cavalry',
    'Artillery',
    'Tank Division',
    'Scout Unit',
    'Elite Guard',
  ];

  @override
  void initState() {
    super.initState();
    _loadTroopTypes();
    _loadTroopsOnField();
  }

  Future _loadTroopTypes() async {
    setState(() {
      _isLoadingTypes = true;
      _typesError = null;
    });
    try {
      final types = await _troopApi.getAvailableTroopTypes(widget.gameId);
      if (!mounted) return;
      setState(() {
        _troopTypes = types;
        _isLoadingTypes = false;
      });
    } on TroopApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _typesError = e.message;
        _isLoadingTypes = false;
      });
    }
  }

  Future _loadTroopsOnField() async {
    setState(() => _isLoadingTroops = true);
    try {
      final troops = await _troopApi.getTroopsByPoligon(
        widget.gameId,
        widget.territoryData.id as String,
      );
      if (!mounted) return;
      setState(() {
        _troopsOnField = troops;
        _isLoadingTroops = false;
      });
    } on TroopApiException {
      // Non-critical for this view - fall back to the mock population
      // count already shown in territoryUI.
      if (!mounted) return;
      setState(() => _isLoadingTroops = false);
    }
  }

  Future _onBuildPressed(TroopBuildDetails type) async {
    if (_buildingTroopTypeId != null) return;

    setState(() => _buildingTroopTypeId = type.id);
    try {
      final task = await _troopApi.createBuildTask(
        gameId: widget.gameId,
        territoryId: widget.territoryUI.poligonId,
        troopBuildDetailsId: type.id,
      );
      if (!mounted) return;
      final secondsLeft = task.finishTime.difference(DateTime.now()).inSeconds;
      _showSnack(
        '${_troopTypeName(type.id)} build started - ready in ${secondsLeft}s',
      );
    } on TroopApiException catch (e) {
      if (!mounted) return;
      _showSnack(e.message, isError: true);
    } finally {
      if (mounted) setState(() => _buildingTroopTypeId = null);
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.redAccent : null,
      ),
    );
  }

  String _troopTypeName(int id) => _mockTroopNames[id % _mockTroopNames.length];

  /// Placeholder pricing - the backend has no price field yet, so this
  /// derives a plausible cost from the troop's stats. Swap this out once
  /// TroopBuildDetails exposes a real `cost`.
  int _mockPrice(TroopBuildDetails type) =>
      100 + type.health * 2 + type.attackPower * 5;

  String _formatBuildTime(int buildTimeMS) {
    final duration = Duration(milliseconds: buildTimeMS);
    if (duration.inMinutes >= 1) {
      final minutes = duration.inMinutes;
      final seconds = duration.inSeconds % 60;
      return '${minutes}m ${seconds}s';
    }
    return '${duration.inSeconds}s';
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
                        const SizedBox(height: 24),
                        _buildTroopTypesSection(theme),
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
              'assets/flags/${widget.territoryData.ownerCountryCode.toLowerCase()}.svg',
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
                  "${widget.territoryData.ownerCountryName.toUpperCase()} (${widget.territoryUI.country.toUpperCase()})",
                  style: TextStyle(
                    color: colorScheme.onSurfaceVariant,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                Text(
                  widget.territoryUI.name.toUpperCase(),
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
    final troopsCount = _isLoadingTroops
        ? widget.territoryUI.troops
        : _troopsOnField.length;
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
            widget.territoryUI.population.toString(),
          ),
          _buildDetailItem(
            theme,
            Icons.military_tech,
            'TROOPS',
            troopsCount.toString(),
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

  // -----------------------------------------------------------------------
  // TROOP TYPES SECTION - GET /troops/:gameId/types + POST /troops/:gameId/build
  // -----------------------------------------------------------------------

  Widget _buildTroopTypesSection(ThemeData theme) {
    final colorScheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'AVAILABLE TROOPS',
          style: TextStyle(
            color: colorScheme.onSurface,
            fontSize: 14,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        _buildTroopTypesBody(theme),
      ],
    );
  }

  Widget _buildTroopTypesBody(ThemeData theme) {
    final colorScheme = theme.colorScheme;

    if (_isLoadingTypes) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: CircularProgressIndicator(color: colorScheme.primary),
        ),
      );
    }

    if (_typesError != null) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest.withOpacity(0.6),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: colorScheme.error.withOpacity(0.6)),
        ),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: colorScheme.error, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _typesError!,
                style: TextStyle(color: colorScheme.error, fontSize: 12),
              ),
            ),
            TextButton(onPressed: _loadTroopTypes, child: const Text('RETRY')),
          ],
        ),
      );
    }

    if (_troopTypes.isEmpty) {
      return Text(
        'No troop types available for this mode.',
        style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 12),
      );
    }

    return Column(
      children: [
        for (final type in _troopTypes) ...[
          _buildTroopTypeCard(theme, type),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _buildTroopTypeCard(ThemeData theme, TroopBuildDetails type) {
    final colorScheme = theme.colorScheme;
    final isBuilding = _buildingTroopTypeId == type.id;
    final isAnyBuilding = _buildingTroopTypeId != null;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colorScheme.outline, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withOpacity(0.3),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          // Icon badge
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: colorScheme.outline.withOpacity(0.5)),
            ),
            child: Icon(
              Icons.military_tech,
              color: colorScheme.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          // Name + stats
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _troopTypeName(type.id),
                  style: TextStyle(
                    color: colorScheme.onSurface,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    _buildMiniStat(theme, Icons.favorite, '${type.health}'),
                    const SizedBox(width: 10),
                    _buildMiniStat(theme, Icons.bolt, '${type.attackPower}'),
                    const SizedBox(width: 10),
                    _buildMiniStat(
                      theme,
                      Icons.timer,
                      _formatBuildTime(type.buildTimeMS),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.monetization_on,
                      color: Colors.amber.shade600,
                      size: 12,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${_mockPrice(type)}g',
                      style: TextStyle(
                        color: Colors.amber.shade600,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Build button
          _buildBuildButton(
            theme,
            isBuilding: isBuilding,
            disabled: isAnyBuilding,
            onTap: () => _onBuildPressed(type),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat(ThemeData theme, IconData icon, String value) {
    final colorScheme = theme.colorScheme;
    return Row(
      children: [
        Icon(icon, color: colorScheme.onSurfaceVariant, size: 12),
        const SizedBox(width: 3),
        Text(
          value,
          style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 11),
        ),
      ],
    );
  }

  Widget _buildBuildButton(
    ThemeData theme, {
    required bool isBuilding,
    required bool disabled,
    required VoidCallback onTap,
  }) {
    final colorScheme = theme.colorScheme;
    final isDisabled = disabled && !isBuilding;

    return GestureDetector(
      onTap: isDisabled ? null : onTap,
      child: Container(
        width: 76,
        padding: const EdgeInsets.symmetric(vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colorScheme.surface,
          border: Border.all(
            color: isDisabled
                ? colorScheme.outline.withOpacity(0.4)
                : colorScheme.primary,
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(4),
          gradient: isDisabled
              ? null
              : LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    colorScheme.primary.withOpacity(0.2),
                    Colors.transparent,
                  ],
                ),
        ),
        child: isBuilding
            ? SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: colorScheme.primary,
                ),
              )
            : Text(
                'BUILD',
                style: TextStyle(
                  color: isDisabled ? colorScheme.outline : colorScheme.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.0,
                ),
              ),
      ),
    );
  }
}
