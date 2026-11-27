import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:prarambh_infra/features/admin/presentation/providers/admin_provider.dart';
import 'package:prarambh_infra/features/admin/presentation/screens/admin_profile_screen.dart';
import 'package:prarambh_infra/features/admin/presentation/screens/admin_projects_screen.dart';
import 'package:prarambh_infra/features/admin/presentation/screens/team_management_screen.dart';
import 'admin_deals_screen.dart';

import 'package:provider/provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../core/utils/excel_helper.dart';
import '../../../../core/utils/ui_helper.dart';
import '../providers/admin_advisor_provider.dart';
import '../providers/admin_enquiry_provider.dart';
import '../providers/admin_project_provider.dart';
import '../providers/admin_deal_provider.dart';
import '../providers/admin_team_provider.dart';
import '../providers/admin_profile_provider.dart';
import '../widgets/admin_drawer.dart';
import '../widgets/admin_home_view.dart';
import '../../../../core/widgets/top_performers_dialog.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _setupErrorListeners();
      context.read<AdminProvider>().fetchDashboardData();

      final adminId =
          context.read<AuthProvider>().currentUser?.id.toString() ?? '1';
      TopPerformersDialog.show(
        context,
        userId: adminId,
        onViewTeam: () {
          context.read<AdminProvider>().setDashboardIndex(
            3,
          ); // Team tab index is 3
        },
      );
    });
  }

  void _setupErrorListeners() {
    // Listen to AdminProvider
    context.read<AdminProvider>().addListener(() {
      final error = context.read<AdminProvider>().errorMessage;
      if (error != null && mounted) {
        UIHelper.showError(context, UIHelper.summarizeError(error));
        context.read<AdminProvider>().clearError();
      }
    });

    // Listen to AdminEnquiryProvider
    context.read<AdminEnquiryProvider>().addListener(() {
      final error = context.read<AdminEnquiryProvider>().error;
      if (error != null && mounted) {
        UIHelper.showError(context, UIHelper.summarizeError(error));
        context.read<AdminEnquiryProvider>().clearError();
      }
    });

    // Listen to AdminAdvisorProvider
    context.read<AdminAdvisorProvider>().addListener(() {
      final error = context.read<AdminAdvisorProvider>().errorMessage;
      if (error != null && mounted) {
        UIHelper.showError(context, UIHelper.summarizeError(error));
        context.read<AdminAdvisorProvider>().clearError();
      }
    });
  }

  // 1. Your list of screens
  final List<Widget> _views = [
    const AdminHomeView(),
    const AdminProjectsScreen(),
    const AdminDealsScreen(),
    const TeamManagementScreen(),
    const AdminProfileScreen(),
  ];

  // 2. ADD THIS: A matching list of titles
  final List<String> _pageTitles = [
    'ADMIN DASHBOARD',
    'PROJECT MANAGEMENT',
    'BOOKING MANAGEMENT',
    'TEAM MANAGEMENT',
    'MY PROFILE',
  ];

  Future<void> _exportBusinessMis(BuildContext context) async {
    final adminProvider = context.read<AdminProvider>();
    if (adminProvider.isExporting) return;

    final data = await adminProvider.fetchExportBusinessMisData();
    if (!context.mounted) return;

    if (data == null) {
      UIHelper.showError(
        context,
        UIHelper.summarizeError(
          adminProvider.exportError ?? 'Failed to export Business MIS',
        ),
      );
      return;
    }

    if ((data is Map && data.isEmpty) || (data is List && data.isEmpty)) {
      UIHelper.showError(context, 'No Business MIS data available to export');
      return;
    }

    final shared = await ExcelHelper.exportBusinessMisToExcel(data);
    if (!context.mounted) return;
    if (!shared) {
      UIHelper.showError(context, 'Failed to share Business MIS Excel file');
    }
  }

  void _refreshCurrentPage(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.read<AdminProvider>().fetchDashboardData();
        break;
      case 1:
        context.read<AdminProjectProvider>().fetchProjects();
        break;
      case 2:
        context.read<AdminDealProvider>().fetchAllDeals();
        break;
      case 3:
        context.read<AdminTeamProvider>().fetchTeam();
        break;
      case 4:
        final userId =
            context.read<AuthProvider>().currentUser?.id.toString() ?? '1';
        context.read<AdminProfileProvider>().fetchProfile(userId);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (context.watch<AuthProvider>().currentUser == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final primaryBlue = Theme.of(context).primaryColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final adminProvider = context.watch<AdminProvider>();
    final currentIndex = adminProvider.dashboardIndex;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      drawer: const AdminDrawer(),

      appBar: AppBar(
        backgroundColor: isDark ? Theme.of(context).cardColor : primaryBlue,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          _pageTitles[currentIndex],
          style: GoogleFonts.montserrat(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          if (currentIndex == 0)
            IconButton(
              icon: adminProvider.isExporting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.download, color: Colors.white),
              tooltip: 'Export Business MIS',
              onPressed: adminProvider.isExporting
                  ? null
                  : () => _exportBusinessMis(context),
            )
          else
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.white),
              tooltip: 'Refresh Data',
              onPressed: () => _refreshCurrentPage(context, currentIndex),
            ),
        ],
      ),

      body: _views[currentIndex],

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: currentIndex,
        onTap: (index) {
          adminProvider.setDashboardIndex(index);
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: isDark ? Theme.of(context).cardColor : primaryBlue,
        selectedItemColor: Colors.white,
        unselectedItemColor: Colors.white70,
        selectedLabelStyle: GoogleFonts.montserrat(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
        unselectedLabelStyle: GoogleFonts.montserrat(
          fontSize: 10,
          color: Colors.white70,
        ),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_filled), label: 'HOME'),
          BottomNavigationBarItem(icon: Icon(Icons.business), label: 'PROJECT'),
          BottomNavigationBarItem(
            icon: Icon(Icons.handshake_outlined),
            label: 'BOOKING',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people_alt_outlined),
            label: 'TEAM',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'PROFILE',
          ),
        ],
      ),
    );
  }
}
