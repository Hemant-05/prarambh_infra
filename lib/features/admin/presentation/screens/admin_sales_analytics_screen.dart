import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/excel_helper.dart';
import '../../../../core/utils/ui_helper.dart';
import '../providers/admin_analytics_provider.dart';
import '../../data/models/sales_analytics_model.dart';
import 'admin_deals_screen.dart';
import 'advisor_profile_screen.dart';
import 'lead_management_screen.dart';
import '../widgets/admin_add_lead_dialog.dart';
import '../providers/admin_project_provider.dart';
import '../../data/models/project_model.dart';
import 'package:prarambh_infra/core/utils/pip_helper.dart';

class AdminSalesAnalyticsScreen extends StatefulWidget {
  const AdminSalesAnalyticsScreen({super.key});

  @override
  State<AdminSalesAnalyticsScreen> createState() => _AdminSalesAnalyticsScreenState();
}

class _AdminSalesAnalyticsScreenState extends State<AdminSalesAnalyticsScreen> {
  String? _selectedProjectId;
  int? _selectedYear;
  int? _selectedMonth;

  static const List<String> _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  void _fetchAnalytics() {
    context.read<AdminAnalyticsProvider>().fetchSalesAnalytics(
      projectId: _selectedProjectId,
      month: _selectedMonth,
      year: _selectedYear,
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final analyticsProvider = context.read<AdminAnalyticsProvider>();
      analyticsProvider.fetchSalesAnalytics();
      analyticsProvider.fetchAdvisorIncomeList();
      final projProvider = context.read<AdminProjectProvider>();
      if (projProvider.projects.isEmpty) {
        projProvider.fetchProjects();
      }
    });
  }

  Future<void> _exportBusinessAnalysis() async {
    final provider = context.read<AdminAnalyticsProvider>();
    final records = await provider.fetchExportBusinessAnalysisData();
    if (!mounted) return;

    if (records == null) {
      UIHelper.showError(
        context,
        provider.exportError ?? 'Failed to export business analytics data.',
      );
      return;
    }

    if (records.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No business analytics data available to export.'),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Generating Excel file...')),
    );

    final exported = await ExcelHelper.exportBusinessAnalysisToExcel(records);
    if (!mounted) return;
    if (!exported) {
      UIHelper.showError(context, 'Failed to generate Excel file.');
    }
  }

  Future<void> _exportAdvisorIncome() async {
    final provider = context.read<AdminAnalyticsProvider>();
    final records = await provider.fetchExportAdvisorIncomeData();
    if (!mounted) return;

    if (records == null) {
      UIHelper.showError(
        context,
        provider.exportError ?? 'Failed to export advisor income data.',
      );
      return;
    }

    if (records.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No advisor income data available to export.'),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Generating Advisor Income Excel file...')),
    );

    final exported = await ExcelHelper.exportAdvisorIncomeToExcel(records);
    if (!mounted) return;
    if (!exported) {
      UIHelper.showError(context, 'Failed to share advisor income Excel file.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminAnalyticsProvider>();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryBlue = AppColors.getPrimaryBlue(context);

    return Scaffold(
      backgroundColor: AppColors.getScaffoldColor(context),
      appBar: AppBar(
        backgroundColor: isDark ? Theme.of(context).cardColor : primaryBlue,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          'Sales Analytics',
          style: GoogleFonts.montserrat(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          provider.isExporting
              ? const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  ),
                )
              : IconButton(
                  icon: const Icon(Icons.download, color: Colors.white),
                  tooltip: 'Export Business Analytics',
                  onPressed: _exportBusinessAnalysis,
                ),
        ],
      ),
      body: Column(
        children: [
          _buildProjectDropdown(context),
          Expanded(
            child: provider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : provider.errorMessage != null
                    ? _buildErrorView(provider.errorMessage!)
                    : provider.analyticsData == null
                        ? RefreshIndicator(
                            onRefresh: () => provider.fetchSalesAnalytics(
                              projectId: _selectedProjectId,
                              month: _selectedMonth,
                              year: _selectedYear,
                            ),
                            child: ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: const [
                                SizedBox(height: 180),
                                Center(
                                  child: Text("No analytics data available"),
                                ),
                              ],
                            ),
                          )
                        : _buildMainContent(context, provider.analyticsData!),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'admin_sales_analytics_add_lead_fab',
        onPressed: () {
          showDialog(
            context: context,
            builder: (context) => const AdminAddLeadDialog(),
          ).then((added) {
            if (added == true) {
              _fetchAnalytics();
            }
          });
        },
        backgroundColor: primaryBlue,
        elevation: 4,
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text(
          'Add Lead',
          style: GoogleFonts.montserrat(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildProjectDropdown(BuildContext context) {
    final projectProvider = context.watch<AdminProjectProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentYear = DateTime.now().year;
    final years = List<int>.generate(
      (currentYear - 2000 + 1).clamp(1, 200),
      (index) => currentYear - index,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? Theme.of(context).cardColor : Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.getBorderColor(context))),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.business_outlined, color: AppColors.getPrimaryBlue(context)),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedProjectId,
                    isExpanded: true,
                    hint: Text(
                      'All Projects',
                      style: GoogleFonts.montserrat(
                        fontWeight: FontWeight.w600,
                        color: AppColors.getTextColor(context),
                      ),
                    ),
                    icon: const Icon(Icons.arrow_drop_down),
                    items: [
                      DropdownMenuItem<String>(
                        value: null,
                        child: Text('All Projects', style: GoogleFonts.montserrat(fontWeight: FontWeight.w600)),
                      ),
                      ...projectProvider.projects.map((project) {
                        return DropdownMenuItem<String>(
                          value: project.id.toString(),
                          child: Text(
                            project.projectName,
                            style: GoogleFonts.montserrat(fontWeight: FontWeight.w500),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }),
                    ],
                    onChanged: (String? newValue) {
                      setState(() {
                        _selectedProjectId = newValue;
                      });
                      _fetchAnalytics();
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: AppColors.getScaffoldColor(context),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.getBorderColor(context)),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int?>(
                      value: _selectedYear,
                      isExpanded: true,
                      icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
                      style: GoogleFonts.montserrat(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.getTextColor(context),
                      ),
                      items: [
                        DropdownMenuItem<int?>(
                          value: null,
                          child: Text(
                            'All Years',
                            style: GoogleFonts.montserrat(fontWeight: FontWeight.w600),
                          ),
                        ),
                        ...years.map(
                          (year) => DropdownMenuItem<int?>(
                            value: year,
                            child: Text(year.toString()),
                          ),
                        ),
                      ],
                      onChanged: (val) {
                        setState(() => _selectedYear = val);
                        _fetchAnalytics();
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: AppColors.getScaffoldColor(context),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.getBorderColor(context)),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int?>(
                      value: _selectedMonth,
                      isExpanded: true,
                      icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
                      style: GoogleFonts.montserrat(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.getTextColor(context),
                      ),
                      items: [
                        DropdownMenuItem<int?>(
                          value: null,
                          child: Text(
                            'All Months',
                            style: GoogleFonts.montserrat(fontWeight: FontWeight.w600),
                          ),
                        ),
                        ...List<DropdownMenuItem<int?>>.generate(
                          12,
                          (idx) => DropdownMenuItem<int?>(
                            value: idx + 1,
                            child: Text(_monthNames[idx]),
                          ),
                        ),
                      ],
                      onChanged: (val) {
                        setState(() => _selectedMonth = val);
                        _fetchAnalytics();
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildErrorView(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 60),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _fetchAnalytics,
            child: const Text('Retry'),
          )
        ],
      ),
    );
  }

  Widget _buildMainContent(BuildContext context, SalesAnalyticsModel data) {
    final provider = context.watch<AdminAnalyticsProvider>();
    return RefreshIndicator(
      onRefresh: () async {
        await Future.wait([
          provider.fetchSalesAnalytics(
            projectId: _selectedProjectId,
            month: _selectedMonth,
            year: _selectedYear,
          ),
          provider.fetchAdvisorIncomeList(),
        ]);
      },
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSummaryCards(data.summary),
          const SizedBox(height: 30),
          _buildSectionHeader("COMMISSION TREND (MONTHLY)"),
          const SizedBox(height: 16),
          _buildMonthlyBarChart(data.barChartMonthly),
          const SizedBox(height: 30),
          _buildSectionHeader("BOOKINGS BY PROJECT"),
          const SizedBox(height: 16),
          _buildProjectPieChart(data.pieChartProjects),
          if (data.funnelChartLeads.isNotEmpty && data.funnelChartLeads.any((e) => e.count > 0)) ...[
            _buildSectionHeader("SALES OVERVIEW"),
            const SizedBox(height: 16),
            _buildLeadFunnel(data.funnelChartLeads),
            const SizedBox(height: 30),
          ],
          _buildSectionHeader("TOP PERFORMERS"),
          const SizedBox(height: 16),
          _buildTopAdvisorsList(data.topAdvisors),
          const SizedBox(height: 30),
          _buildAdvisorIncomeSection(context, provider),
          const SizedBox(height: 40),
        ],
      ),
    ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: GoogleFonts.montserrat(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: AppColors.getTextColor(context),
      ),
    );
  }

  Widget _buildSummaryCards(SalesSummary summary) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                "TOTAL COMMISSION",
                "₹${_formatCurrency(summary.totalRevenue)}",
                Icons.account_balance_wallet,
                Colors.blue,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildSummaryCard(
                "TOTAL DEALS",
                summary.totalDeals.toString(),
                Icons.handshake,
                Colors.orange,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AdminDealsScreen()),
                  );
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                "ACTIVE ADVISORS",
                summary.totalActiveAdvisors.toString(),
                Icons.groups_outlined,
                Colors.green,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildSummaryCard(
                "SITE VISITS",
                summary.totalSiteVisits.toString(),
                Icons.location_on_outlined,
                Colors.purple,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSummaryCard(String title, String value, IconData icon, Color color, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.getCardColor(context),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: GoogleFonts.montserrat(
              fontSize: 12,
              color: AppColors.getSecondaryTextColor(context),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.montserrat(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.getTextColor(context),
            ),
          ),
        ],
      ),
    ),
  );
}

  Widget _buildMonthlyBarChart(List<MonthlyChartData> data) {
    if (data.isEmpty) return const Center(child: Text("No monthly data"));

    return Container(
      height: 250,
      padding: const EdgeInsets.fromLTRB(10, 20, 20, 10),
      decoration: BoxDecoration(
        color: AppColors.getCardColor(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.getBorderColor(context)),
      ),
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.center,
          groupsSpace: 40,
          maxY: (data.map((e) => e.totalRevenue).reduce((a, b) => a > b ? a : b) * 1.3).toDouble(),
          barTouchData: BarTouchData(
            enabled: false,
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (group) => Theme.of(context).brightness == Brightness.dark 
                  ? Colors.grey[800]! 
                  : Colors.grey[200]!,
              tooltipRoundedRadius: 8,
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                return BarTooltipItem(
                  _formatCurrencyShort(rod.toY),
                  TextStyle(
                    color: Theme.of(context).brightness == Brightness.dark 
                        ? Colors.white 
                        : Colors.black87,
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  int index = value.toInt();
                  if (index < 0 || index >= data.length) return const SizedBox();
                  return Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(
                      data[index].month.split(' ')[0],
                      style: GoogleFonts.montserrat(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.getSecondaryTextColor(context),
                      ),
                    ),
                  );
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                getTitlesWidget: (value, meta) {
                  return Text(
                    _formatCurrencyShort(value),
                    style: TextStyle(
                      fontSize: 9,
                      color: AppColors.getSecondaryTextColor(context),
                      fontWeight: FontWeight.bold,
                    ),
                  );
                },
              ),
            ),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: (data.map((e) => e.totalRevenue).reduce((a, b) => a > b ? a : b) / 3).toDouble(),
            getDrawingHorizontalLine: (value) => FlLine(
              color: AppColors.getBorderColor(context),
              strokeWidth: 1,
              dashArray: [5, 5],
            ),
          ),
          borderData: FlBorderData(show: false),
          barGroups: data.asMap().entries.map((entry) {
            return BarChartGroupData(
              x: entry.key,
              showingTooltipIndicators: [0],
              barRods: [
                BarChartRodData(
                  toY: entry.value.totalRevenue,
                  gradient: LinearGradient(
                    colors: [
                      AppColors.getPrimaryBlue(context),
                      AppColors.getPrimaryBlue(context).withOpacity(0.7),
                    ],
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                  ),
                  width: 35,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                  backDrawRodData: BackgroundBarChartRodData(
                    show: true,
                    toY: (data.map((e) => e.totalRevenue).reduce((a, b) => a > b ? a : b) * 1.3).toDouble(),
                    color: AppColors.getBorderColor(context).withOpacity(0.1),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildProjectPieChart(List<ProjectChartData> data) {
    if (data.isEmpty) return const Center(child: Text("No project data"));

    List<Color> colors = [Colors.blue, Colors.orange, Colors.green, Colors.purple, Colors.teal];

    return Container(
      height: 220,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.getCardColor(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.getBorderColor(context)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 1,
            child: PieChart(
              PieChartData(
                sectionsSpace: 2,
                centerSpaceRadius: 0, // Making it a solid pie chart
                sections: data.asMap().entries.map((entry) {
                  return PieChartSectionData(
                    color: colors[entry.key % colors.length],
                    value: entry.value.dealsCount.toDouble(),
                    title: '${entry.value.dealsCount}',
                    radius: 80,
                    titleStyle: GoogleFonts.montserrat(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 1,
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: data.asMap().entries.map((entry) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: colors[entry.key % colors.length],
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            entry.value.projectName,
                            style: GoogleFonts.montserrat(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.getTextColor(context),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeadFunnel(List<FunnelStageData> data) {
    if (data.isEmpty) return const Center(child: Text("No funnel data"));

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.getCardColor(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.getBorderColor(context)),
      ),
      child: Column(
        children: data.map((item) {
          double maxCount = data.isEmpty ? 1 : data.map((e) => e.count).reduce((a, b) => a > b ? a : b).toDouble();
          if (maxCount == 0) maxCount = 1;
          double widthFactor = item.count / maxCount;
          
          return GestureDetector(
            onTap: () {
              int tabIndex = 0;
              final stageLabel = item.stage.toLowerCase();
              if (stageLabel == 'suspecting' || stageLabel.contains('suspect')) {
                tabIndex = 1;
              } else if (stageLabel == 'prospecting' || stageLabel.contains('prospect')) tabIndex = 2;
              else if (stageLabel == 'site visit' || stageLabel.contains('site')) tabIndex = 3;
              else if (stageLabel == 'pending_verification' || stageLabel.contains('pending')) tabIndex = 4;
              else if (stageLabel == 'dead') tabIndex = 5;
              else if (stageLabel == 'completed') tabIndex = 6;
              
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => LeadManagementScreen(initialIndex: tabIndex),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      item.displayLabel,
                      style: GoogleFonts.montserrat(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      item.count.toString(),
                      style: GoogleFonts.montserrat(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.blue),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Stack(
                  children: [
                    Container(
                      height: 12,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    FractionallySizedBox(
                      widthFactor: widthFactor.clamp(0.05, 1.0),
                      child: Container(
                        height: 12,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Colors.blue, Colors.blue.withOpacity(0.6)],
                          ),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            )
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTopAdvisorsList(List<AdvisorPerformanceData> advisors) {
    if (advisors.isEmpty) return const Center(child: Text("No advisor data"));

    return Container(
      decoration: BoxDecoration(
        color: AppColors.getCardColor(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.getBorderColor(context)),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: advisors.length,
        separatorBuilder: (context, index) => Divider(height: 1, color: AppColors.getBorderColor(context)),
        itemBuilder: (context, index) {
          final advisor = advisors[index];
          return InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AdvisorProfileScreen(advisorId: advisor.advisorCode),
                ),
              );
            },
            child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: CircleAvatar(
              radius: 25,
              backgroundColor: Colors.blue.withOpacity(0.1),
              backgroundImage: advisor.profilePhoto != null && advisor.profilePhoto!.isNotEmpty
                  ? (advisor.profilePhoto!.startsWith('http') 
                      ? NetworkImage(advisor.profilePhoto!) 
                      : NetworkImage("https://workiees.com/${advisor.profilePhoto}"))
                  : null,
              child: advisor.profilePhoto == null || advisor.profilePhoto!.isEmpty
                  ? Text(advisor.fullName[0].toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold))
                  : null,
            ),
            title: Text(
              advisor.fullName,
              style: GoogleFonts.montserrat(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            subtitle: Text(
              "Code: ${advisor.advisorCode}",
              style: GoogleFonts.montserrat(fontSize: 12, color: AppColors.getSecondaryTextColor(context)),
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  "₹${_formatCurrency(advisor.totalRevenue)}",
                  style: GoogleFonts.montserrat(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.green),
                ),
                Text(
                  "${advisor.totalDeals} Deals",
                  style: GoogleFonts.montserrat(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.blue),
                ),
              ],
            ),
            )
          );
        },
      ),
    );
  }

  Widget _buildAdvisorIncomeSection(
    BuildContext context,
    AdminAnalyticsProvider provider,
  ) {
    final primaryBlue = AppColors.getPrimaryBlue(context);
    final records = provider.advisorIncomeRecords;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: _buildSectionHeader("ADVISORS INCOME")),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: provider.isExportingAdvisorIncome
                  ? null
                  : _exportAdvisorIncome,
              style: OutlinedButton.styleFrom(
                foregroundColor: primaryBlue,
                side: BorderSide(color: primaryBlue.withValues(alpha: 0.4)),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              icon: provider.isExportingAdvisorIncome
                  ? SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: primaryBlue,
                      ),
                    )
                  : const Icon(Icons.download_outlined, size: 16),
              label: Text(
                provider.isExportingAdvisorIncome ? 'Exporting...' : 'Export',
                style: GoogleFonts.montserrat(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (provider.isLoadingAdvisorIncome && records.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.getCardColor(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.getBorderColor(context)),
            ),
            child: const Center(child: CircularProgressIndicator()),
          )
        else if (provider.advisorIncomeError != null && records.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.getCardColor(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.getBorderColor(context)),
            ),
            child: Column(
              children: [
                Text(
                  provider.advisorIncomeError!,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.montserrat(
                    fontSize: 12,
                    color: Colors.redAccent,
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => provider.fetchAdvisorIncomeList(),
                  child: const Text('Retry'),
                ),
              ],
            ),
          )
        else if (records.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.getCardColor(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.getBorderColor(context)),
            ),
            child: Center(
              child: Text(
                'No advisor income data available',
                style: GoogleFonts.montserrat(
                  fontSize: 13,
                  color: AppColors.getSecondaryTextColor(context),
                ),
              ),
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: AppColors.getCardColor(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.getBorderColor(context)),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: records.length,
              separatorBuilder: (_, __) => Divider(
                height: 1,
                color: AppColors.getBorderColor(context),
              ),
              itemBuilder: (context, index) {
                final raw = records[index];
                final item = raw is Map
                    ? Map<String, dynamic>.from(raw)
                    : <String, dynamic>{};
                final advisorName =
                    (item['advisor_name']?.toString().trim().isNotEmpty ??
                        false)
                    ? item['advisor_name'].toString().trim()
                    : 'Unknown Advisor';
                final advisorCode =
                    item['advisor_code']?.toString().trim() ?? '';
                final projectName =
                    item['project_name']?.toString().trim() ?? '';
                final unitNumber = item['unit_number']?.toString().trim() ?? '';
                final status = item['status']?.toString().trim() ?? 'Pending';
                final createdAt =
                    item['created_at']?.toString().split(' ').first ?? '';
                final commission =
                    double.tryParse(
                      item['total_commission']?.toString() ?? '0',
                    ) ??
                    0.0;
                final isPaid = status.toLowerCase() == 'paid';
                final statusColor = isPaid ? Colors.green : Colors.orange;

                final subtitleParts = <String>[
                  if (advisorCode.isNotEmpty) advisorCode,
                  if (projectName.isNotEmpty)
                    unitNumber.isNotEmpty
                        ? '$projectName (Unit $unitNumber)'
                        : projectName,
                  if (createdAt.isNotEmpty) createdAt,
                ];

                return ListTile(
                  onTap: advisorCode.isEmpty
                      ? null
                      : () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  AdvisorProfileScreen(advisorId: advisorCode),
                            ),
                          );
                        },
                  leading: CircleAvatar(
                    backgroundColor: primaryBlue.withValues(alpha: 0.1),
                    child: Text(
                      advisorName[0].toUpperCase(),
                      style: GoogleFonts.montserrat(
                        fontWeight: FontWeight.bold,
                        color: primaryBlue,
                      ),
                    ),
                  ),
                  title: Text(
                    advisorName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.montserrat(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  subtitle: Text(
                    subtitleParts.join(' • '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.montserrat(
                      fontSize: 11,
                      color: AppColors.getSecondaryTextColor(context),
                    ),
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        PipHelper.formatPip(commission),
                        style: GoogleFonts.montserrat(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: isPaid ? Colors.green : primaryBlue,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          status,
                          style: GoogleFonts.montserrat(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: statusColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  String _formatCurrency(double amount) {
    if (amount >= 10000000) {
      return "${(amount / 10000000).toStringAsFixed(2)} Cr";
    } else if (amount >= 100000) {
      return "${(amount / 100000).toStringAsFixed(2)} L";
    } else {
      return amount.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},');
    }
  }

  String _formatCurrencyShort(double amount) {
    if (amount >= 10000000) {
      return "${(amount / 10000000).toStringAsFixed(1)}C";
    } else if (amount >= 100000) {
      return "${(amount / 100000).toStringAsFixed(1)}L";
    } else if (amount >= 1000) {
      return "${(amount / 1000).toStringAsFixed(1)}K";
    } else {
      return amount.toStringAsFixed(0);
    }
  }
}
