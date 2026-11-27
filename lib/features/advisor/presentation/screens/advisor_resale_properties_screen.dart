import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:prarambh_infra/core/theme/app_colors.dart';
import 'package:prarambh_infra/core/widgets/back_button.dart';
import 'package:prarambh_infra/features/admin/data/models/project_model.dart';
import 'package:prarambh_infra/features/admin/data/models/unit_model.dart';
import 'package:prarambh_infra/features/advisor/data/models/resale_unit_model.dart';
import 'package:prarambh_infra/features/advisor/presentation/providers/advisor_dashboard_provider.dart';
import 'package:prarambh_infra/features/advisor/presentation/providers/advisor_project_provider.dart';
import 'package:prarambh_infra/features/advisor/presentation/screens/advisor_unit_details_screen.dart';

class AdvisorResalePropertiesScreen extends StatefulWidget {
  const AdvisorResalePropertiesScreen({super.key});

  @override
  State<AdvisorResalePropertiesScreen> createState() =>
      _AdvisorResalePropertiesScreenState();
}

class _AdvisorResalePropertiesScreenState
    extends State<AdvisorResalePropertiesScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _statusFilter = 'All'; // 'All', 'Available', 'Sold Out'
  String _selectedColony = 'All'; // 'All' or specific colony name

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<AdvisorDashboardProvider>();
      if (provider.resaleUnits.isEmpty && !provider.isLoadingResale) {
        provider.fetchResaleUnits();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _handleResaleTap(BuildContext context, ResaleUnitModel resale) {
    final projectProvider = context.read<AdvisorProjectProvider>();

    // 1. Find the project in the local projects list or create fallback
    final project = projectProvider.projects.firstWhere(
      (p) => p.id == resale.projectId,
      orElse: () => ProjectModel(
        id: resale.projectId,
        projectName: resale.colonyName,
        description: 'Project details for ${resale.colonyName}',
        developerName: 'N/A',
        reraNumber: 'N/A',
        tncpNumber: '',
        landOwnerName: '',
        projectType: resale.propertyType,
        constructionStatus: 'Ready to Move',
        status: 'Active',
        fullAddress: resale.colonyName,
        locationMapUrl: '',
        city: 'N/A',
        marketValue: resale.totalValue,
        totalPlots: 0,
        buildArea: '',
        budgetRange: '',
        ratePerSqft: double.tryParse(resale.ratePerSqft) ?? 0,
        videoUrl: '',
        brochureUrl: '',
        brochureFile: '',
        images: resale.unitImages,
        amenities: [],
        specialties: [],
        createdAt: DateTime.now(),
      ),
    );

    // 2. Map ResaleUnitModel to UnitModel
    final unit = UnitModel(
      id: resale.id,
      projectId: resale.projectId,
      towerName: resale.towerName,
      floorNumber: resale.floorNumber,
      unitNumber: resale.unitNumber,
      configuration: resale.configuration,
      propertyType: resale.propertyType,
      saleCategory: resale.saleCategory,
      facing: resale.facing,
      location: 'N/A',
      plotNumber: resale.plotNumber,
      plotDimensions: resale.plotDimensions,
      areaSqft: double.tryParse(resale.areaSqft) ?? 0,
      buildupArea: 0,
      ratePerSqft: double.tryParse(resale.ratePerSqft) ?? 0,
      size: resale.areaSqft,
      availabilityStatus: resale.availabilityStatus,
      unitImages: resale.unitImages,
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AdvisorUnitDetailsScreen(unit: unit, project: project),
      ),
    );
  }

  String _formatPrice(double totalVal) {
    if (totalVal >= 10000000) {
      return '₹${(totalVal / 10000000).toStringAsFixed(2)} Cr';
    } else if (totalVal >= 100000) {
      return '₹${(totalVal / 100000).toStringAsFixed(2)} L';
    } else {
      return '₹${NumberFormat('#,##0', 'en_IN').format(totalVal)}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryBlue = AppColors.getPrimaryBlue(context);
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final scaffoldBg = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final provider = context.watch<AdvisorDashboardProvider>();

    final allUnits = provider.resaleUnits;
    final colonies = ['All', ...allUnits.map((u) => u.colonyName.trim()).where((c) => c.isNotEmpty).toSet()];

    // Apply filtering
    final filteredUnits = allUnits.where((unit) {
      // Status filter
      if (_statusFilter == 'Available' && !unit.isAvailable) return false;
      if (_statusFilter == 'Sold Out' && unit.isAvailable) return false;

      // Colony filter
      if (_selectedColony != 'All' && unit.colonyName.trim() != _selectedColony) {
        return false;
      }

      // Search query
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchColony = unit.colonyName.toLowerCase().contains(q);
        final matchUnit = unit.unitNumber.toLowerCase().contains(q);
        final matchPlot = unit.plotNumber.toLowerCase().contains(q);
        final matchConfig = unit.configuration.toLowerCase().contains(q);
        final matchType = unit.propertyType.toLowerCase().contains(q);
        final matchFacing = unit.facing.toLowerCase().contains(q);
        return matchColony || matchUnit || matchPlot || matchConfig || matchType || matchFacing;
      }

      return true;
    }).toList();

    final availableCount = allUnits.where((u) => u.isAvailable).length;

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        elevation: 0.5,
        leading: backButton(isDark: isDark),
        centerTitle: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Resale Properties',
              style: GoogleFonts.montserrat(
                color: isDark ? Colors.white : const Color(0xFF1E293B),
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            Text(
              '$availableCount Available · ${allUnits.length} Total Listed',
              style: GoogleFonts.montserrat(
                color: isDark ? Colors.white60 : Colors.grey.shade600,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => provider.fetchResaleUnits(),
        color: primaryBlue,
        child: Column(
          children: [
            // Search and Filter Bar
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              color: isDark ? const Color(0xFF1E293B) : Colors.white,
              child: Column(
                children: [
                  // Search Box
                  Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark ? Colors.white12 : Colors.grey.shade200,
                      ),
                    ),
                    child: TextField(
                      controller: _searchController,
                      onChanged: (val) {
                        setState(() {
                          _searchQuery = val.trim();
                        });
                      },
                      style: GoogleFonts.montserrat(
                        fontSize: 13,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search by colony, plot, unit, configuration...',
                        hintStyle: GoogleFonts.montserrat(
                          fontSize: 12,
                          color: isDark ? Colors.white38 : Colors.grey.shade500,
                        ),
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          size: 20,
                          color: isDark ? Colors.white54 : Colors.grey.shade600,
                        ),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {
                                    _searchQuery = '';
                                  });
                                },
                              )
                            : null,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Filter Chips Row
                  Row(
                    children: [
                      // Status filters
                      _buildStatusFilterChip('All', allUnits.length, isDark, primaryBlue),
                      const SizedBox(width: 8),
                      _buildStatusFilterChip('Available', availableCount, isDark, Colors.green),
                      const SizedBox(width: 8),
                      _buildStatusFilterChip('Sold Out', allUnits.length - availableCount, isDark, Colors.red),
                    ],
                  ),

                  // Colony Filter Chips (if more than 1 colony exists)
                  if (colonies.length > 2) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 30,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: colonies.length,
                        itemBuilder: (context, index) {
                          final colony = colonies[index];
                          final isSelected = _selectedColony == colony;
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: FilterChip(
                              label: Text(
                                colony == 'All' ? 'All Colonies' : colony,
                                style: GoogleFonts.montserrat(
                                  fontSize: 11,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                  color: isSelected
                                      ? Colors.white
                                      : (isDark ? Colors.white70 : Colors.black87),
                                ),
                              ),
                              selected: isSelected,
                              showCheckmark: false,
                              selectedColor: primaryBlue,
                              backgroundColor: isDark ? Colors.white10 : Colors.grey.shade100,
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                                side: BorderSide(
                                  color: isSelected
                                      ? primaryBlue
                                      : (isDark ? Colors.white12 : Colors.grey.shade200),
                                ),
                              ),
                              onSelected: (_) {
                                setState(() {
                                  _selectedColony = colony;
                                });
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const Divider(height: 1, thickness: 1),

            // Main Content Area
            Expanded(
              child: provider.isLoadingResale && allUnits.isEmpty
                  ? Center(
                      child: CircularProgressIndicator(color: primaryBlue),
                    )
                  : filteredUnits.isEmpty
                      ? _buildEmptyState(isDark, primaryBlue)
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics(),
                          ),
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                          itemCount: filteredUnits.length,
                          itemBuilder: (context, index) {
                            return _buildResaleItemCard(
                              context,
                              filteredUnits[index],
                              isDark,
                              cardBg,
                              primaryBlue,
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusFilterChip(
    String label,
    int count,
    bool isDark,
    Color activeColor,
  ) {
    final isSelected = _statusFilter == label;
    return GestureDetector(
      onTap: () {
        setState(() {
          _statusFilter = label;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected
              ? activeColor.withOpacity(0.15)
              : (isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? activeColor
                : (isDark ? Colors.white12 : Colors.grey.shade200),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: GoogleFonts.montserrat(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected
                    ? activeColor
                    : (isDark ? Colors.white70 : Colors.black87),
              ),
            ),
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: isSelected
                    ? activeColor
                    : (isDark ? Colors.white12 : Colors.grey.shade300),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: GoogleFonts.montserrat(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: isSelected
                      ? Colors.white
                      : (isDark ? Colors.white70 : Colors.black87),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(bool isDark, Color primaryBlue) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.home_work_outlined,
                size: 54,
                color: Colors.amber,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'No Resale Properties Found',
              style: GoogleFonts.montserrat(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _searchQuery.isNotEmpty || _statusFilter != 'All' || _selectedColony != 'All'
                  ? 'Try clearing or modifying your search and filter criteria.'
                  : 'There are currently no resale property listings available.',
              textAlign: TextAlign.center,
              style: GoogleFonts.montserrat(
                fontSize: 12,
                color: isDark ? Colors.white54 : Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 20),
            if (_searchQuery.isNotEmpty || _statusFilter != 'All' || _selectedColony != 'All')
              OutlinedButton.icon(
                onPressed: () {
                  setState(() {
                    _searchController.clear();
                    _searchQuery = '';
                    _statusFilter = 'All';
                    _selectedColony = 'All';
                  });
                },
                icon: const Icon(Icons.clear_all, size: 18),
                label: Text(
                  'Reset Filters',
                  style: GoogleFonts.montserrat(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: primaryBlue,
                  side: BorderSide(color: primaryBlue),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildResaleItemCard(
    BuildContext context,
    ResaleUnitModel unit,
    bool isDark,
    Color cardBg,
    Color primaryBlue,
  ) {
    final isAvailable = unit.isAvailable;
    final statusColor = isAvailable ? Colors.green : Colors.red;
    final formattedPrice = _formatPrice(unit.totalValue);
    final hasImages = unit.unitImages.isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white12 : Colors.grey.shade200,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () => _handleResaleTap(context, unit),
          borderRadius: BorderRadius.circular(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image Header (if images available)
              if (hasImages)
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  child: Stack(
                    children: [
                      SizedBox(
                        height: 140,
                        width: double.infinity,
                        child: Image.network(
                          unit.unitImages.first,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Container(
                            color: Colors.amber.withOpacity(0.1),
                            child: const Icon(
                              Icons.broken_image_outlined,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withOpacity(0.2),
                                Colors.black.withOpacity(0.55),
                              ],
                            ),
                          ),
                        ),
                      ),
                      // Top badges overlay
                      Positioned(
                        top: 10,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: primaryBlue.withOpacity(0.9),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            unit.configuration.isNotEmpty ? unit.configuration : unit.propertyType,
                            style: GoogleFonts.montserrat(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 10,
                        right: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: statusColor,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            isAvailable ? 'Available' : 'Sold Out',
                            style: GoogleFonts.montserrat(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      // Colony Name overlaid on bottom
                      Positioned(
                        bottom: 10,
                        left: 12,
                        right: 12,
                        child: Row(
                          children: [
                            const Icon(
                              Icons.location_on,
                              size: 14,
                              color: Colors.amber,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                unit.colonyName.trim(),
                                style: GoogleFonts.montserrat(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              else
                // Banner header without image
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.12),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.amber.withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.home_work_outlined,
                          size: 16,
                          color: Colors.amber,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          unit.colonyName.trim(),
                          style: GoogleFonts.montserrat(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : const Color(0xFF1E293B),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isAvailable ? 'Available' : 'Sold Out',
                          style: GoogleFonts.montserrat(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: statusColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Card Body
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Configuration & Category pills if not shown on image
                    if (!hasImages)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: primaryBlue.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                unit.configuration.isNotEmpty
                                    ? unit.configuration
                                    : unit.propertyType,
                                style: GoogleFonts.montserrat(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: primaryBlue,
                                ),
                              ),
                            ),
                            if (unit.propertyType.isNotEmpty && unit.configuration.isNotEmpty) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: isDark ? Colors.white10 : Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  unit.propertyType,
                                  style: GoogleFonts.montserrat(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: isDark ? Colors.white70 : Colors.grey.shade700,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),

                    // Property Specs Grid
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.black.withOpacity(0.2)
                            : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isDark ? Colors.white10 : Colors.grey.shade200,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildSpecItem(
                              icon: Icons.tag,
                              label: 'Unit / Plot',
                              value: unit.plotNumber.isNotEmpty
                                  ? 'Plot #${unit.plotNumber}'
                                  : (unit.unitNumber.isNotEmpty ? 'Unit #${unit.unitNumber}' : 'N/A'),
                              isDark: isDark,
                            ),
                          ),
                          Container(
                            height: 28,
                            width: 1,
                            color: isDark ? Colors.white12 : Colors.grey.shade300,
                          ),
                          Expanded(
                            child: _buildSpecItem(
                              icon: Icons.square_foot,
                              label: 'Total Area',
                              value: '${double.tryParse(unit.areaSqft)?.toStringAsFixed(0) ?? unit.areaSqft} sq.ft',
                              isDark: isDark,
                            ),
                          ),
                          if (unit.facing.isNotEmpty) ...[
                            Container(
                              height: 28,
                              width: 1,
                              color: isDark ? Colors.white12 : Colors.grey.shade300,
                            ),
                            Expanded(
                              child: _buildSpecItem(
                                icon: Icons.explore_outlined,
                                label: 'Facing',
                                value: unit.facing,
                                isDark: isDark,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    if (unit.plotDimensions.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            Icons.straighten_outlined,
                            size: 13,
                            color: isDark ? Colors.white54 : Colors.grey.shade600,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Dimensions: ${unit.plotDimensions}',
                            style: GoogleFonts.montserrat(
                              fontSize: 11,
                              color: isDark ? Colors.white60 : Colors.grey.shade700,
                            ),
                          ),
                          if (unit.towerName.isNotEmpty) ...[
                            Text(
                              '  ·  Tower: ${unit.towerName}',
                              style: GoogleFonts.montserrat(
                                fontSize: 11,
                                color: isDark ? Colors.white60 : Colors.grey.shade700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],

                    const SizedBox(height: 14),

                    // Price & Action Row
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Total Resale Price',
                              style: GoogleFonts.montserrat(
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                                color: isDark ? Colors.white54 : Colors.grey.shade600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              formattedPrice,
                              style: GoogleFonts.montserrat(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: primaryBlue,
                              ),
                            ),
                            Text(
                              '₹${unit.ratePerSqft}/sq.ft',
                              style: GoogleFonts.montserrat(
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                                color: isDark ? Colors.white38 : Colors.grey.shade500,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        ElevatedButton.icon(
                          onPressed: () => _handleResaleTap(context, unit),
                          icon: const Icon(Icons.arrow_forward, size: 14),
                          label: Text(
                            'View Details',
                            style: GoogleFonts.montserrat(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryBlue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            elevation: 0,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSpecItem({
    required IconData icon,
    required String label,
    required String value,
    required bool isDark,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 11,
                color: isDark ? Colors.white54 : Colors.grey.shade600,
              ),
              const SizedBox(width: 3),
              Text(
                label,
                style: GoogleFonts.montserrat(
                  fontSize: 9,
                  fontWeight: FontWeight.w500,
                  color: isDark ? Colors.white54 : Colors.grey.shade600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: GoogleFonts.montserrat(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : const Color(0xFF1E293B),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
