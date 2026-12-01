import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/custom_team_tree_view.dart';
import '../../../../core/widgets/profile_image.dart';
import '../../../../core/widgets/nested_team_list.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/advisor_team_provider.dart';
import '../../data/models/advisor_team_model.dart';
import 'advisor_promotion_screen.dart';
import 'career_growth_screen.dart';
import 'team_activity_attendance_screen.dart';
import '../../../recruitment/presentation/screens/recruiter_dashboard_screen.dart';

class AdvisorTeamScreen extends StatefulWidget {
  const AdvisorTeamScreen({super.key});

  @override
  State<AdvisorTeamScreen> createState() => _AdvisorTeamScreenState();
}

class _AdvisorTeamScreenState extends State<AdvisorTeamScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final CustomTeamTreeController _treeController = CustomTeamTreeController();

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  int _currentLayoutType = 0; // 0: Top-Down, 1: Left-Right, 2: Bottom-Up
  bool _showTreeFab = true;
  bool _isControlsExpanded = true;

  void _onTabChanged() {
    if (mounted) {
      setState(() => _showTreeFab = _tabController.index == 0);
    }
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_onTabChanged);

    _searchController.addListener(() {
      final newQuery = _searchController.text
          .trim()
          .toLowerCase()
          .replaceAll(RegExp(r'\s+'), '');
      if (_searchQuery != newQuery) {
        setState(() => _searchQuery = newQuery);
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final advisorId =
          context.read<AuthProvider>().currentUser?.id.toString() ?? '';
      if (advisorId.isNotEmpty) {
        context.read<AdvisorTeamProvider>().fetchTeamTree(advisorId);
      }
    });
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _changeLayout(int index) {
    setState(() => _currentLayoutType = index);
  }

  bool _matchesNode(AdvisorTeamNode node, String query) {
    final name = node.fullName.toLowerCase().replaceAll(RegExp(r'\s+'), '');
    final code = node.advisorCode.toLowerCase().replaceAll(RegExp(r'\s+'), '');
    final role = node.designation.toLowerCase().replaceAll(RegExp(r'\s+'), '');
    return name.contains(query) ||
        code.contains(query) ||
        role.contains(query);
  }

  @override
  Widget build(BuildContext context) {
    final primaryBlue = Theme.of(context).primaryColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = Theme.of(context).cardColor;
    final textColor = Theme.of(context).textTheme.bodyLarge?.color;
    final provider = context.watch<AdvisorTeamProvider>();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: _showTreeFab && provider.teamTree != null
          ? FloatingActionButton(
              heroTag: 'advisor_team_center_fab',
              onPressed: _treeController.centerOnRoot,
              backgroundColor: primaryBlue,
              elevation: 4,
              tooltip: 'Center on Root',
              child: const Icon(Icons.my_location, color: Colors.white),
            )
          : null,
      body: Column(
        children: [
          // 1. Collapsible Upper Controls
          AnimatedSize(
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            clipBehavior: Clip.hardEdge,
            child: !_isControlsExpanded
                ? const SizedBox(width: double.infinity)
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Search Bar
                      Container(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                        child: TextField(
                          controller: _searchController,
                          style: GoogleFonts.montserrat(
                            color: textColor,
                            fontSize: 14,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Search member by name, code or role...',
                            hintStyle: GoogleFonts.montserrat(
                              color: Colors.grey,
                              fontSize: 13,
                            ),
                            prefixIcon: const Icon(
                              Icons.search,
                              color: Colors.grey,
                              size: 20,
                            ),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(
                                      Icons.clear,
                                      color: Colors.grey,
                                      size: 18,
                                    ),
                                    onPressed: () {
                                      _searchController.clear();
                                      FocusScope.of(context).unfocus();
                                    },
                                  )
                                : null,
                            filled: true,
                            fillColor: cardColor,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 0,
                              horizontal: 16,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: AppColors.getBorderColor(context),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: AppColors.getBorderColor(context),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: primaryBlue),
                            ),
                          ),
                        ),
                      ),

                      // Tab Bar
                      Container(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.getBorderColor(context),
                          ),
                        ),
                        child: TabBar(
                          controller: _tabController,
                          indicator: BoxDecoration(
                            color: primaryBlue,
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: [
                              BoxShadow(
                                color: primaryBlue.withOpacity(0.2),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          labelColor: Colors.white,
                          unselectedLabelColor: Colors.grey[600],
                          labelStyle: GoogleFonts.montserrat(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                          indicatorSize: TabBarIndicatorSize.tab,
                          padding: const EdgeInsets.all(4),
                          tabs: const [
                            Tab(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.account_tree, size: 16),
                                  SizedBox(width: 8),
                                  Text('Tree View'),
                                ],
                              ),
                            ),
                            Tab(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.list_alt, size: 16),
                                  SizedBox(width: 8),
                                  Text('List View'),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Tree Layout Direction Toggles (Only in Tree View)
                      if (_tabController.index == 0)
                        SizedBox(
                          height: 50,
                          width: double.infinity,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 6,
                            ),
                            child: Row(
                              children: [
                                _chip(
                                  context,
                                  "Top-Down",
                                  Icons.arrow_downward,
                                  0,
                                  primaryBlue,
                                  isDark,
                                ),
                                const SizedBox(width: 10),
                                _chip(
                                  context,
                                  "Left-Right",
                                  Icons.arrow_forward,
                                  1,
                                  primaryBlue,
                                  isDark,
                                ),
                                const SizedBox(width: 10),
                                _chip(
                                  context,
                                  "Bottom-Up",
                                  Icons.arrow_upward,
                                  2,
                                  primaryBlue,
                                  isDark,
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
          ),

          // 2. Expand/Collapse Toggle Button
          GestureDetector(
            onTap: () =>
                setState(() => _isControlsExpanded = !_isControlsExpanded),
            child: Container(
              width: 60,
              height: 24,
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(12),
                  bottomRight: Radius.circular(12),
                ),
                border: Border.all(color: AppColors.getBorderColor(context)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                _isControlsExpanded
                    ? Icons.keyboard_arrow_up
                    : Icons.keyboard_arrow_down,
                size: 18,
                color: Colors.grey,
              ),
            ),
          ),

          // 3. Tab Views
          Expanded(
            child: provider.isLoading
                ? Center(child: CircularProgressIndicator(color: primaryBlue))
                : provider.teamTree == null
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.people_outline,
                          size: 48,
                          color: Theme.of(context).hintColor,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          provider.errorMessage ?? 'No team data available.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.montserrat(
                            color: Theme.of(context).hintColor,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            final id =
                                context
                                    .read<AuthProvider>()
                                    .currentUser
                                    ?.id
                                    .toString() ??
                                '';
                            if (id.isNotEmpty) provider.fetchTeamTree(id);
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  )
                : TabBarView(
                    controller: _tabController,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      // --- TAB 1: CUSTOM TREE VIEW ---
                      CustomTeamTreeView<AdvisorTeamNode>(
                        root: provider.teamTree!,
                        controller: _treeController,
                        childrenOf: (node) => node.children,
                        idOf: (node) => node.advisorCode.isNotEmpty
                            ? node.advisorCode
                            : node.id,
                        matches: _matchesNode,
                        searchQuery: _searchQuery,
                        layoutType: _currentLayoutType,
                        primaryColor: primaryBlue,
                        nodeBuilder: (
                          context,
                          node,
                          isMatch,
                          isActiveMatch,
                          isOnPath,
                        ) =>
                            _buildNodeWidget(
                          context,
                          node,
                          primaryBlue,
                          isDark,
                          isRoot: node.advisorCode == provider.teamTree!.advisorCode,
                          isMatch: isMatch,
                          isActiveMatch: isActiveMatch,
                          isOnPath: isOnPath,
                        ),
                      ),

                      // --- TAB 2: LIST VIEW ---
                      Column(
                        children: [
                          _buildQuickActions(context, primaryBlue, isDark),
                          Expanded(
                            child: NestedTeamList<AdvisorTeamNode>(
                              roots: provider.teamTree!.children,
                              padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                              query: _searchQuery,
                              highlightQuery: _searchController.text,
                              childrenOf: (node) => node.children,
                              idOf: (node) => node.id.isNotEmpty
                                  ? node.id
                                  : node.advisorCode,
                              matches: (node, _) =>
                                  _matchesNode(node, _searchQuery),
                              emptyMessage: _searchQuery.isNotEmpty
                                  ? 'No team members match your search.'
                                  : 'No team members found.',
                              onRefresh: () {
                                final advisorId =
                                    context
                                        .read<AuthProvider>()
                                        .currentUser
                                        ?.id
                                        .toString() ??
                                    '';
                                return advisorId.isEmpty
                                    ? Future<void>.value()
                                    : provider.fetchTeamTree(advisorId);
                              },
                              itemBuilder: (context, node, row) =>
                                  _buildListCard(
                                    context,
                                    node,
                                    primaryBlue,
                                    isDark,
                                    row,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  // --- WIDGET BUILDERS ---

  Widget _chip(
    BuildContext context,
    String title,
    IconData icon,
    int index,
    Color blue,
    bool isDark,
  ) {
    final bool sel = _currentLayoutType == index;
    final secondaryTextColor = Theme.of(context).textTheme.bodySmall?.color;
    final cardColor = Theme.of(context).cardColor;

    return GestureDetector(
      onTap: () => _changeLayout(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: sel ? blue : cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: sel ? blue : AppColors.getBorderColor(context),
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 13,
              color: sel ? Colors.white : secondaryTextColor,
            ),
            const SizedBox(width: 5),
            Text(
              title,
              style: GoogleFonts.montserrat(
                fontWeight: sel ? FontWeight.bold : FontWeight.w600,
                fontSize: 12,
                color: sel ? Colors.white : secondaryTextColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNodeWidget(
    BuildContext context,
    AdvisorTeamNode node,
    Color blue,
    bool isDark, {
    required bool isRoot,
    required bool isMatch,
    required bool isActiveMatch,
    required bool isOnPath,
  }) {
    final cardColor = Theme.of(context).cardColor;
    final textColor = Theme.of(context).textTheme.bodyLarge?.color;
    final secondaryTextColor = Theme.of(context).textTheme.bodySmall?.color;
    final statusLower = node.status.trim().toLowerCase();
    final bool isGreyedOut =
        !isRoot &&
        (statusLower == 'suspended' ||
            statusLower == 'inactive' ||
            statusLower == 'terminated');

    String initials = '?';
    final parts = node.fullName
        .trim()
        .split(' ')
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.isNotEmpty) {
      initials = parts.length > 1
          ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
          : parts[0][0].toUpperCase();
    }

    final Color borderColor = isActiveMatch
        ? Colors.orange
        : isMatch
            ? Colors.amber
            : isOnPath
                ? Colors.green
                : isGreyedOut
                    ? Colors.grey.shade500
                    : (isRoot ? blue : blue.withOpacity(0.25));

    final double borderWidth = isActiveMatch
        ? 3.0
        : (isMatch || isOnPath ? 2.2 : (isRoot ? 2.0 : 1.0));

    final Color accentColor = isActiveMatch
        ? Colors.orange
        : (isMatch
            ? Colors.amber
            : (isOnPath
                ? Colors.green
                : (isGreyedOut ? Colors.grey.shade600 : blue)));

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: 170,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: isRoot
            ? (isDark ? const Color(0xFF1E293B) : const Color(0xFFF0F4FF))
            : isGreyedOut
                ? (isDark ? Colors.grey.shade800 : Colors.grey.shade300)
                : cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: [
          BoxShadow(
            color: isActiveMatch
                ? Colors.orange.withOpacity(0.45)
                : (isOnPath
                    ? Colors.green.withOpacity(0.25)
                    : (isRoot
                        ? blue.withOpacity(0.18)
                        : Colors.black.withOpacity(0.05))),
            blurRadius: isActiveMatch ? 14 : (isOnPath ? 10 : (isRoot ? 14 : 8)),
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(
                color: (isActiveMatch || isMatch || isOnPath)
                    ? accentColor
                    : blue.withOpacity(0.4),
                width: 1.5,
              ),
            ),
            child: ProfileImage(
              imageUrl: node.profilePhoto.isNotEmpty ? node.profilePhoto : null,
              initials: initials,
              heroTag: 'team_tree_${identityHashCode(node)}',
              radius: 19,
            ),
          ),
          const SizedBox(height: 6),
          TeamSearchText(
            text: node.fullName,
            query: _searchController.text,
            style: GoogleFonts.montserrat(
              fontWeight: FontWeight.bold,
              fontSize: 11,
              color: textColor,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          TeamSearchText(
            text: node.designation,
            query: _searchController.text,
            style: GoogleFonts.montserrat(
              fontSize: 9,
              color: secondaryTextColor,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          TeamSearchText(
            text: '#${node.advisorCode}',
            query: _searchController.text,
            style: GoogleFonts.montserrat(
              fontSize: 9,
              color: (isActiveMatch || isMatch) ? Colors.orange : blue,
              fontWeight: FontWeight.bold,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (node.children.isNotEmpty) ...[
            const SizedBox(height: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: accentColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${node.children.length} member${node.children.length == 1 ? '' : 's'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.montserrat(
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  color: accentColor,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context, Color blue, bool isDark) {
    final cardColor = Theme.of(context).cardColor;
    final advisorCode =
        context.read<AuthProvider>().currentUser?.advisorCode ?? '';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: cardColor,
        border: Border(
          bottom: BorderSide(color: AppColors.getBorderColor(context)),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _quickActionBtn(
            context,
            icon: Icons.account_balance_wallet_outlined,
            label: 'Income',
            blue: blue,
            isDark: isDark,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdvisorPromotionScreen()),
            ),
          ),
          _quickActionBtn(
            context,
            icon: Icons.trending_up,
            label: 'Status',
            blue: blue,
            isDark: isDark,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CareerGrowthScreen()),
            ),
          ),
          _quickActionBtn(
            context,
            icon: Icons.person_add_alt_1_outlined,
            label: 'Recruit',
            blue: blue,
            isDark: isDark,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const RecruiterDashboardScreen(),
              ),
            ),
          ),
          _quickActionBtn(
            context,
            icon: Icons.calendar_month_outlined,
            label: 'Attend.',
            blue: blue,
            isDark: isDark,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    TeamActivityAttendanceScreen(advisorCode: advisorCode),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickActionBtn(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color blue,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withOpacity(0.07)
                  : const Color(0xFFF0F4FF),
              shape: BoxShape.circle,
              border: Border.all(color: blue.withOpacity(0.18), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(isDark ? 0.15 : 0.05),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(icon, color: blue, size: 22),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: GoogleFonts.montserrat(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white70 : const Color(0xFF1A2340),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListCard(
    BuildContext context,
    AdvisorTeamNode node,
    Color blue,
    bool isDark,
    TeamHierarchyRow<AdvisorTeamNode> row,
  ) {
    final cardColor = Theme.of(context).cardColor;
    final textColor = Theme.of(context).textTheme.bodyLarge?.color;
    final secondaryTextColor = Theme.of(context).textTheme.bodySmall?.color;

    String initials = '?';
    final parts = node.fullName
        .trim()
        .split(' ')
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.isNotEmpty) {
      initials = parts.length > 1
          ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
          : parts[0][0].toUpperCase();
    }

    Color statusBg = Colors.grey.shade100;
    Color statusText = Colors.grey.shade700;
    if (node.status.toLowerCase() == 'active') {
      statusBg = Colors.green.shade50;
      statusText = Colors.green.shade700;
    } else if (node.status.toLowerCase() == 'pending') {
      statusBg = Colors.orange.shade50;
      statusText = Colors.orange.shade800;
    } else if (node.status.toLowerCase() == 'inactive') {
      statusBg = Colors.red.shade50;
      statusText = Colors.red.shade700;
    }

    if (isDark) {
      statusBg = statusText.withOpacity(0.15);
    }

    final double leftIndent = (row.depth * 12.0).clamp(0.0, 60.0);

    return Padding(
      padding: EdgeInsets.only(left: leftIndent, bottom: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: row.depth > 0
                ? blue.withOpacity(0.2)
                : AppColors.getBorderColor(context),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.025),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                ProfileImage(
                  imageUrl: node.profilePhoto.isNotEmpty
                      ? node.profilePhoto
                      : null,
                  initials: initials,
                  heroTag: 'team_list_${identityHashCode(node)}',
                  radius: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TeamSearchText(
                        text: node.fullName,
                        query: row.highlightQuery,
                        style: GoogleFonts.montserrat(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: textColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      TeamSearchText(
                        text: node.advisorCode.isEmpty
                            ? 'No code'
                            : '#${node.advisorCode}',
                        query: row.highlightQuery,
                        style: GoogleFonts.montserrat(
                          fontSize: 11,
                          color: blue,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${node.children.length}',
                      style: GoogleFonts.montserrat(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: blue,
                      ),
                    ),
                    Text(
                      'Team',
                      style: GoogleFonts.montserrat(
                        fontSize: 9,
                        color: secondaryTextColor ?? Colors.grey,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                if (row.hasChildren) ...[
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: row.isFiltering ? null : row.toggle,
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: blue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        row.isExpanded
                            ? Icons.keyboard_arrow_down
                            : Icons.keyboard_arrow_right,
                        color: row.isFiltering ? Colors.grey : blue,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: TeamSearchText(
                    text: node.designation.toUpperCase(),
                    query: row.highlightQuery,
                    style: GoogleFonts.montserrat(
                      fontSize: 9,
                      color: blue,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: statusText.withOpacity(0.2),
                    ),
                  ),
                  child: Text(
                    node.status.toUpperCase(),
                    style: GoogleFonts.montserrat(
                      fontSize: 9,
                      color: statusText,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
            if (node.createdAt.isNotEmpty) ...[
              const SizedBox(height: 8),
              Divider(
                height: 1,
                thickness: 0.6,
                color: Colors.grey.withOpacity(0.12),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 11,
                    color: secondaryTextColor,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      'Joined ${node.createdAt}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.montserrat(
                        fontSize: 10,
                        color: secondaryTextColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
