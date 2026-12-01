import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/admin_team_provider.dart';
import '../../../../core/widgets/custom_team_tree_view.dart';
import '../../../../core/widgets/full_screen_image_viewer.dart';
import '../../../../core/widgets/nested_team_list.dart';
import '../../data/models/team_models.dart';
import 'advisor_profile_screen.dart';

class TeamManagementScreen extends StatefulWidget {
  const TeamManagementScreen({super.key});

  @override
  State<TeamManagementScreen> createState() => _TeamManagementScreenState();
}

class _TeamManagementScreenState extends State<TeamManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final CustomTeamTreeController _treeController = CustomTeamTreeController();

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  bool _isControlsExpanded = true;
  int _currentLayoutType = 0; // 0: Top-Down, 1: Left-Right, 2: Bottom-Up
  bool _showTreeFab = true;
  String _sortBy = 'Newest';
  String? _selectedDesignation;
  final List<String> _designationLevels = [
    'Advisor',
    'Supervisor',
    'Manager',
    'Senior Manager',
    'Chief Manager',
    'Director',
  ];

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
      if (!mounted) return;
      final newQuery = _searchController.text
          .trim()
          .toLowerCase()
          .replaceAll(RegExp(r'\s+'), '');
      if (_searchQuery != newQuery) {
        setState(() {
          _searchQuery = newQuery;
        });
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminTeamProvider>().fetchTeam();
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

  bool _matchesNode(AdvisorNode node, String query) {
    final nameClean = node.name.toLowerCase().replaceAll(RegExp(r'\s+'), '');
    final codeClean = node.code.toLowerCase().replaceAll(RegExp(r'\s+'), '');
    final roleClean = node.role.toLowerCase().replaceAll(RegExp(r'\s+'), '');
    return nameClean.contains(query) ||
        codeClean.contains(query) ||
        roleClean.contains(query);
  }

  bool _hasAnyTreeMatch(AdvisorNode node, String query) {
    if (_matchesNode(node, query)) return true;
    for (final child in node.children) {
      if (_hasAnyTreeMatch(child, query)) return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final primaryBlue = AppColors.getPrimaryBlue(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final provider = context.watch<AdminTeamProvider>();
    final bool searchNotFound = _searchQuery.isNotEmpty &&
        provider.teamTree != null &&
        !_hasAnyTreeMatch(provider.teamTree!, _searchQuery);

    // Filter & Sort flat list count for List View header
    List<AdvisorNode> flatList = [];
    if (provider.teamTree != null) {
      flatList = _flattenTree(provider.teamTree!);

      if (_searchQuery.isNotEmpty) {
        flatList = flatList.where((n) => _matchesNode(n, _searchQuery)).toList();
      }

      if (_selectedDesignation != null) {
        flatList = flatList.where((n) {
          return n.role.toLowerCase().contains(
            _selectedDesignation!.toLowerCase(),
          );
        }).toList();
      }

      flatList.sort((a, b) {
        DateTime? dateA = DateTime.tryParse(a.createdAt);
        DateTime? dateB = DateTime.tryParse(b.createdAt);
        if (dateA == null || dateB == null) return 0;
        return _sortBy == 'Newest'
            ? dateB.compareTo(dateA)
            : dateA.compareTo(dateB);
      });
    }

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF121212)
          : const Color(0xFFF5F7FA),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: _showTreeFab && provider.teamTree != null
          ? FloatingActionButton(
              onPressed: _treeController.centerOnRoot,
              backgroundColor: primaryBlue,
              tooltip: 'Center on Root',
              child: const Icon(Icons.my_location, color: Colors.white),
            )
          : null,
      appBar: AppBar(
        backgroundColor: primaryBlue,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(10),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: isDark ? Colors.grey[900] : Colors.white,
              borderRadius: BorderRadius.circular(8),
            ),
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: primaryBlue.withOpacity(0.3),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(color: primaryBlue.withOpacity(0.1), blurRadius: 8),
                ],
              ),
              labelColor: primaryBlue,
              unselectedLabelColor: Colors.grey[600],
              labelStyle: GoogleFonts.montserrat(
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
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
        ),
      ),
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
                      // Unified Search Bar
                      Container(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                        child: TextField(
                          controller: _searchController,
                          style: GoogleFonts.montserrat(
                            color: isDark ? Colors.white : Colors.black87,
                            fontSize: 14,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Search by name, code or role...',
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
                                ? Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (searchNotFound &&
                                          _tabController.index == 0)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            right: 8.0,
                                          ),
                                          child: Text(
                                            'Not found',
                                            style: GoogleFonts.montserrat(
                                              color: Colors.redAccent,
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.clear,
                                          color: Colors.grey,
                                          size: 18,
                                        ),
                                        onPressed: () {
                                          _searchController.clear();
                                        },
                                      ),
                                    ],
                                  )
                                : null,
                            filled: true,
                            fillColor: isDark ? Colors.grey[900] : Colors.white,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 0,
                              horizontal: 16,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: Colors.grey.withOpacity(0.2),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: Colors.grey.withOpacity(0.2),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: primaryBlue),
                            ),
                          ),
                        ),
                      ),

                      // Dynamic Filter Controls (Only for List View)
                      if (_tabController.index == 1)
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Column(
                            children: [
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Row(
                                  children: [
                                    FilterChip(
                                      selected: _selectedDesignation == null,
                                      label: const Text('All Levels'),
                                      onSelected: (_) => setState(
                                        () => _selectedDesignation = null,
                                      ),
                                      selectedColor: primaryBlue.withOpacity(
                                        0.15,
                                      ),
                                      checkmarkColor: primaryBlue,
                                      labelStyle: GoogleFonts.montserrat(
                                        fontSize: 11,
                                        fontWeight: _selectedDesignation == null
                                            ? FontWeight.bold
                                            : FontWeight.w500,
                                        color: _selectedDesignation == null
                                            ? primaryBlue
                                            : Colors.grey,
                                      ),
                                      backgroundColor: Colors.transparent,
                                      shape: StadiumBorder(
                                        side: BorderSide(
                                          color: _selectedDesignation == null
                                              ? primaryBlue
                                              : Colors.grey.withOpacity(0.3),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    ..._designationLevels.map((level) {
                                      final isSelected =
                                          _selectedDesignation == level;
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                          right: 8,
                                        ),
                                        child: FilterChip(
                                          selected: isSelected,
                                          label: Text(level),
                                          onSelected: (_) => setState(
                                            () => _selectedDesignation =
                                                isSelected ? null : level,
                                          ),
                                          selectedColor: primaryBlue
                                              .withOpacity(0.15),
                                          checkmarkColor: primaryBlue,
                                          labelStyle: GoogleFonts.montserrat(
                                            fontSize: 11,
                                            fontWeight: isSelected
                                                ? FontWeight.bold
                                                : FontWeight.w500,
                                            color: isSelected
                                                ? primaryBlue
                                                : Colors.grey,
                                          ),
                                          backgroundColor: Colors.transparent,
                                          shape: StadiumBorder(
                                            side: BorderSide(
                                              color: isSelected
                                                  ? primaryBlue
                                                  : Colors.grey.withOpacity(
                                                      0.3,
                                                    ),
                                            ),
                                          ),
                                        ),
                                      );
                                    }),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  4,
                                  16,
                                  0,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      '${flatList.length} members found',
                                      style: GoogleFonts.montserrat(
                                        fontSize: 11,
                                        color: Colors.grey,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    TextButton.icon(
                                      onPressed: () {
                                        setState(() {
                                          _sortBy = (_sortBy == 'Newest'
                                              ? 'Oldest'
                                              : 'Newest');
                                        });
                                      },
                                      icon: Icon(
                                        _sortBy == 'Newest'
                                            ? Icons.arrow_downward
                                            : Icons.arrow_upward,
                                        size: 14,
                                        color: primaryBlue,
                                      ),
                                      label: Text(
                                        'Joined: $_sortBy First',
                                        style: GoogleFonts.montserrat(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: primaryBlue,
                                        ),
                                      ),
                                      style: TextButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                        ),
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                      // Tree Layout Direction Toggles (Only in Tree View)
                      if (_tabController.index == 0)
                        Container(
                          height: 58,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.transparent,
                            border: Border(
                              bottom: BorderSide(
                                color: Colors.grey.withOpacity(0.1),
                              ),
                            ),
                          ),
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                _chip(
                                  "Top-Down",
                                  Icons.arrow_downward,
                                  0,
                                  primaryBlue,
                                  isDark,
                                ),
                                const SizedBox(width: 10),
                                _chip(
                                  "Left-Right",
                                  Icons.arrow_forward,
                                  1,
                                  primaryBlue,
                                  isDark,
                                ),
                                const SizedBox(width: 10),
                                _chip(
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
                color: isDark ? Colors.grey[900] : Colors.white,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(12),
                  bottomRight: Radius.circular(12),
                ),
                border: Border.all(color: Colors.grey.withOpacity(0.2)),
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
                          onPressed: () => provider.fetchTeam(),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  )
                : TabBarView(
                    controller: _tabController,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      // ── Tab 1: Custom Tree View ────────────────────────────
                      CustomTeamTreeView<AdvisorNode>(
                        root: provider.teamTree!,
                        controller: _treeController,
                        childrenOf: (node) => node.children,
                        idOf: (node) => node.id == 'root'
                            ? 'root'
                            : (node.code.isNotEmpty ? node.code : node.id),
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
                          node,
                          primaryBlue,
                          isDark,
                          isMatch: isMatch,
                          isActiveMatch: isActiveMatch,
                          isOnPath: isOnPath,
                        ),
                      ),

                      // ── Tab 2: List View ───────────────────────────────────
                      NestedTeamList<AdvisorNode>(
                        roots: provider.teamTree!.id == 'root'
                            ? provider.teamTree!.children
                            : <AdvisorNode>[provider.teamTree!],
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                        query: _searchQuery,
                        highlightQuery: _searchController.text,
                        childrenOf: (node) => node.children,
                        idOf: (node) =>
                            node.id.isNotEmpty ? node.id : node.code,
                        matches: (node, _) => _matchesNode(node, _searchQuery),
                        filter: _selectedDesignation == null
                            ? null
                            : (node) => node.role.toLowerCase().contains(
                                _selectedDesignation!.toLowerCase(),
                              ),
                        comparator: (a, b) {
                          final aDate = DateTime.tryParse(a.createdAt);
                          final bDate = DateTime.tryParse(b.createdAt);
                          if (aDate == null || bDate == null) {
                            return a.name.compareTo(b.name);
                          }
                          return _sortBy == 'Newest'
                              ? bDate.compareTo(aDate)
                              : aDate.compareTo(bDate);
                        },
                        emptyMessage:
                            _searchQuery.isNotEmpty ||
                                _selectedDesignation != null
                            ? 'No advisors match the current filters.'
                            : 'No advisors found.',
                        onRefresh: () => provider.fetchTeam(),
                        itemBuilder: (context, node, row) =>
                            _buildListCard(node, primaryBlue, isDark, row),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  // ── Layout chip ───────────────────────────────────────────────────────────

  Widget _chip(
    String title,
    IconData icon,
    int index,
    Color blue,
    bool isDark,
  ) {
    final bool sel = _currentLayoutType == index;
    return GestureDetector(
      onTap: () => _changeLayout(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: sel ? blue : (isDark ? Colors.grey[850] : Colors.white),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: sel ? blue : Colors.grey.withOpacity(0.2)),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 13,
              color: sel
                  ? Colors.white
                  : (isDark ? Colors.grey[400] : Colors.grey[600]),
            ),
            const SizedBox(width: 5),
            Text(
              title,
              style: GoogleFonts.montserrat(
                fontWeight: sel ? FontWeight.bold : FontWeight.w600,
                fontSize: 12,
                color: sel
                    ? Colors.white
                    : (isDark ? Colors.grey[400] : Colors.grey[600]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Custom tree node card ─────────────────────────────────────────────────

  Widget _buildNodeWidget(
    AdvisorNode node,
    Color blue,
    bool isDark, {
    required bool isMatch,
    required bool isActiveMatch,
    required bool isOnPath,
  }) {
    final bool isRoot = node.id == 'root';
    final statusLower = node.status.trim().toLowerCase();
    final bool isGreyedOut =
        !isRoot &&
        (statusLower == 'suspended' ||
            statusLower == 'inactive' ||
            statusLower == 'terminated');

    String initials = '?';
    final String trimmed = node.name.trim();
    if (trimmed.isNotEmpty) {
      final parts = trimmed.split(' ').where((s) => s.isNotEmpty).toList();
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

    return GestureDetector(
      onTap: isRoot
          ? null
          : () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AdvisorProfileScreen(advisorId: node.id),
              ),
            ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: 170,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: isRoot
              ? (isDark ? const Color(0xFF1E293B) : const Color(0xFFF0F4FF))
              : isGreyedOut
                  ? (isDark ? Colors.grey.shade800 : Colors.grey.shade300)
                  : (isDark ? Colors.grey[900] : Colors.white),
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
              child: InkWell(
                onTap: () {
                  if (node.avatarUrl.isNotEmpty) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => FullScreenImageViewer(
                          imageUrl: node.avatarUrl,
                          heroTag: 'admin_team_tree_${node.code}_${node.id}',
                        ),
                      ),
                    );
                  }
                },
                child: CircleAvatar(
                  radius: 19,
                  backgroundColor: accentColor.withOpacity(0.1),
                  backgroundImage: node.avatarUrl.isNotEmpty
                      ? NetworkImage(node.avatarUrl)
                      : null,
                  child: node.avatarUrl.isEmpty
                      ? Text(
                          initials,
                          style: GoogleFonts.montserrat(
                            fontWeight: FontWeight.bold,
                            color: accentColor,
                            fontSize: 12,
                          ),
                        )
                      : null,
                ),
              ),
            ),
            const SizedBox(height: 6),
            TeamSearchText(
              text: node.name,
              query: _searchController.text,
              style: GoogleFonts.montserrat(
                fontWeight: FontWeight.bold,
                fontSize: 11,
                color: isDark ? Colors.white : Colors.black87,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            TeamSearchText(
              text: node.role,
              query: _searchController.text,
              style: GoogleFonts.montserrat(
                fontSize: 9,
                color: isDark ? Colors.grey[400] : Colors.grey[600],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (!isRoot && node.code.isNotEmpty)
              TeamSearchText(
                text: '• ${node.code}',
                query: _searchController.text,
                style: GoogleFonts.montserrat(
                  fontSize: 9,
                  color: (isActiveMatch || isMatch) ? Colors.orange : blue,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            if (node.createdAt.isNotEmpty && !isRoot)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  node.createdAt,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.montserrat(
                    fontSize: 8,
                    color: Colors.grey[500],
                    fontWeight: FontWeight.w500,
                  ),
                ),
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
      ),
    );
  }

  // ── List card (Dropdown inside list tile, overflow-safe layout) ───────────

  Widget _buildListCard(
    AdvisorNode node,
    Color blue,
    bool isDark,
    TeamHierarchyRow<AdvisorNode> row,
  ) {
    String initials = '?';
    final String trimmed = node.name.trim();
    if (trimmed.isNotEmpty) {
      final parts = trimmed.split(' ').where((s) => s.isNotEmpty).toList();
      initials = parts.length > 1
          ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
          : parts[0][0].toUpperCase();
    }

    final double leftIndent = (row.depth * 12.0).clamp(0.0, 60.0);

    return Padding(
      padding: EdgeInsets.only(left: leftIndent, bottom: 10),
      child: GestureDetector(
        onTap: node.id == 'root'
            ? null
            : () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AdvisorProfileScreen(advisorId: node.id),
                ),
              ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: isDark ? Colors.grey[900] : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: row.depth > 0
                  ? blue.withOpacity(0.18)
                  : Colors.grey.withOpacity(0.14),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.025),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  InkWell(
                    onTap: () {
                      if (node.avatarUrl.isNotEmpty) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => FullScreenImageViewer(
                              imageUrl: node.avatarUrl,
                              heroTag: 'admin_team_list_${node.code}_${node.id}',
                            ),
                          ),
                        );
                      }
                    },
                    child: CircleAvatar(
                      radius: 21,
                      backgroundColor: blue.withOpacity(0.1),
                      backgroundImage: node.avatarUrl.isNotEmpty
                          ? NetworkImage(node.avatarUrl)
                          : null,
                      child: node.avatarUrl.isEmpty
                          ? Text(
                              initials,
                              style: GoogleFonts.montserrat(
                                fontWeight: FontWeight.bold,
                                color: blue,
                                fontSize: 13,
                              ),
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TeamSearchText(
                          text: node.name,
                          query: row.highlightQuery,
                          style: GoogleFonts.montserrat(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.blueGrey.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: TeamSearchText(
                                text: node.role,
                                query: row.highlightQuery,
                                style: GoogleFonts.montserrat(
                                  fontSize: 10,
                                  color: isDark
                                      ? Colors.grey[400]
                                      : Colors.grey[600],
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            TeamSearchText(
                              text: node.code.isEmpty
                                  ? 'No code'
                                  : '#${node.code}',
                              query: row.highlightQuery,
                              style: GoogleFonts.montserrat(
                                fontSize: 10,
                                color: blue,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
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
                          color: Colors.grey[500],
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
              if (node.createdAt.isNotEmpty && node.id != 'root') ...[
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
                      color: Colors.grey[500],
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        'Joined ${node.createdAt}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.montserrat(
                          fontSize: 10,
                          color: Colors.grey[500],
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
      ),
    );
  }

  List<AdvisorNode> _flattenTree(AdvisorNode node) {
    final List<AdvisorNode> list = [];
    if (node.id != 'root') list.add(node);
    for (final child in node.children) {
      list.addAll(_flattenTree(child));
    }
    return list;
  }
}
