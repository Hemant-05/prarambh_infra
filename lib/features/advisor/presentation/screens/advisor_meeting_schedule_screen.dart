import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/access_helper.dart';
import '../../../../core/widgets/back_button.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/advisor_meeting_model.dart';
import '../providers/advisor_attendance_provider.dart';
import 'advisor_camera_screen.dart';
import 'advisor_meeting_details_screen.dart';

class _ScheduleDateGroup {
  final DateTime date;
  final List<AdvisorMeetingModel> meetings;
  final bool isToday;

  _ScheduleDateGroup({
    required this.date,
    required this.meetings,
    required this.isToday,
  });
}

class AdvisorMeetingScheduleScreen extends StatefulWidget {
  const AdvisorMeetingScheduleScreen({super.key});

  @override
  State<AdvisorMeetingScheduleScreen> createState() =>
      _AdvisorMeetingScheduleScreenState();
}

class _AdvisorMeetingScheduleScreenState
    extends State<AdvisorMeetingScheduleScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshData();
    });
  }

  void _refreshData() {
    final auth = context.read<AuthProvider>();
    final advisorId = auth.currentUser?.id.toString() ?? '';
    final advisorCode = auth.currentUser?.advisorCode ?? '';
    context.read<AdvisorAttendanceProvider>().fetchMeetings(advisorId);
    context
        .read<AdvisorAttendanceProvider>()
        .fetchAttendanceHistory(advisorCode);
  }

  // Filter only upcoming or currently running meetings
  bool _isUpcomingOrRunning(AdvisorMeetingModel meeting) {
    if (meeting.status.toLowerCase() == 'completed' ||
        meeting.checkOutTime != null) {
      return false;
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (meeting.meetingDate.isEmpty) return false;

    try {
      final mDate = DateTime.parse(meeting.meetingDate);
      final meetingDay = DateTime(mDate.year, mDate.month, mDate.day);

      // Future date -> upcoming
      if (meetingDay.isAfter(today)) return true;
      // Past date -> history (do not show in schedule)
      if (meetingDay.isBefore(today)) return false;

      // Today: check if meeting end time has passed
      if (meeting.endTime.isNotEmpty && meeting.endTime != '--:--') {
        try {
          DateTime? endDT;
          if (meeting.endTime.contains('-')) {
            endDT = DateTime.parse(meeting.endTime);
          } else {
            endDT = DateTime.parse('${meeting.meetingDate} ${meeting.endTime}');
          }
          if (now.isAfter(endDT)) {
            return false; // Already finished today -> history
          }
        } catch (_) {}
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  List<_ScheduleDateGroup> _buildScheduleGroups(
    List<AdvisorMeetingModel> allMeetings,
  ) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final todayDateStr = DateFormat('yyyy-MM-dd').format(today);

    // Filter only upcoming or currently running
    final active = allMeetings.where(_isUpcomingOrRunning).toList();

    // Sort meetings chronologically
    active.sort((a, b) {
      int cmp = a.meetingDate.compareTo(b.meetingDate);
      if (cmp != 0) return cmp;
      return a.startTime.compareTo(b.startTime);
    });

    // Today is always present at the top
    final todayMeetings =
        active.where((m) => m.meetingDate == todayDateStr).toList();
    final groups = <_ScheduleDateGroup>[
      _ScheduleDateGroup(date: today, meetings: todayMeetings, isToday: true),
    ];

    // Collect future dates with meetings
    final futureMeetings =
        active.where((m) => m.meetingDate != todayDateStr).toList();
    final Map<String, List<AdvisorMeetingModel>> futureMap = {};
    for (var m in futureMeetings) {
      futureMap.putIfAbsent(m.meetingDate, () => []).add(m);
    }

    final sortedDates = futureMap.keys.toList()..sort();
    for (var dStr in sortedDates) {
      try {
        final d = DateTime.parse(dStr);
        groups.add(
          _ScheduleDateGroup(
            date: DateTime(d.year, d.month, d.day),
            meetings: futureMap[dStr]!,
            isToday: false,
          ),
        );
      } catch (_) {}
    }

    return groups;
  }

  @override
  Widget build(BuildContext context) {
    final primaryBlue = AppColors.getPrimaryBlue(context);
    final provider = context.watch<AdvisorAttendanceProvider>();

    final scaffoldBg = AppColors.getScaffoldColor(context);
    final cardColor = AppColors.getCardColor(context);
    final textColor = AppColors.getTextColor(context);
    final secondaryTextColor = AppColors.getSecondaryTextColor(context);
    final borderColor = AppColors.getBorderColor(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final initialTab = provider.initialMeetingTabIndex ?? 0;
    if (provider.initialMeetingTabIndex != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        provider.clearInitialMeetingTab();
      });
    }

    final scheduleGroups = _buildScheduleGroups(provider.meetings);

    return DefaultTabController(
      initialIndex: initialTab,
      length: 2,
      child: Scaffold(
        backgroundColor: scaffoldBg,
        appBar: AppBar(
          backgroundColor: isDark ? Theme.of(context).cardColor : primaryBlue,
          elevation: 0,
          centerTitle: true,
          leading: backButton(isDark: !isDark),
          title: Text(
            'Attendance & Meeting',
            style: GoogleFonts.montserrat(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.white),
              onPressed: _refreshData,
            ),
          ],
          bottom: TabBar(
            indicatorColor: Colors.white,
            indicatorWeight: 3,
            labelStyle: GoogleFonts.montserrat(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
            unselectedLabelStyle: GoogleFonts.montserrat(
              color: Colors.white,
              fontSize: 13,
            ),
            tabs: const [
              Tab(text: 'Schedule'),
              Tab(text: 'History & Stats'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // TAB 1: SCHEDULE (Google Calendar Style Feed)
            provider.isLoading
                ? Center(child: CircularProgressIndicator(color: primaryBlue))
                : RefreshIndicator(
                    onRefresh: () async => _refreshData(),
                    color: primaryBlue,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 20,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ..._buildScheduleFeed(
                            scheduleGroups,
                            provider,
                            primaryBlue,
                            cardColor,
                            borderColor,
                            textColor,
                            secondaryTextColor,
                            isDark,
                          ),
                          const SizedBox(height: 32),
                        ],
                      ),
                    ),
                  ),

            // TAB 2: HISTORY & STATS (Only Statistics)
            _buildHistoryTab(
              provider,
              primaryBlue,
              cardColor,
              borderColor,
              textColor,
              secondaryTextColor,
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildScheduleFeed(
    List<_ScheduleDateGroup> groups,
    AdvisorAttendanceProvider provider,
    Color primaryBlue,
    Color cardColor,
    Color borderColor,
    Color textColor,
    Color secondaryTextColor,
    bool isDark,
  ) {
    final widgets = <Widget>[];
    int? currentMonth;

    for (int i = 0; i < groups.length; i++) {
      final group = groups[i];

      // Check if we entered a new month (e.g., transition into November 2026)
      if (currentMonth == null || currentMonth != group.date.month) {
        // Show month banner for the new month if it's not today's current month OR if it's the start
        if (i > 0 && currentMonth != group.date.month) {
          widgets.add(_buildMonthBanner(group.date, isDark));
        }
        currentMonth = group.date.month;
      }

      // Date Row (Left date indicator + Right event cards / nothing planned)
      widgets.add(
        _buildDateRow(
          group: group,
          provider: provider,
          primaryBlue: primaryBlue,
          cardColor: cardColor,
          borderColor: borderColor,
          textColor: textColor,
          secondaryTextColor: secondaryTextColor,
          isDark: isDark,
        ),
      );

      widgets.add(const SizedBox(height: 16));
    }

    // If only today exists and has no meetings, show a clean message below
    bool hasAnyFutureMeetings = groups.any((g) => g.meetings.isNotEmpty);
    if (!hasAnyFutureMeetings) {
      widgets.add(
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 16, left: 60),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            children: [
              Icon(Icons.event_available, size: 36, color: Colors.grey[400]),
              const SizedBox(height: 10),
              Text(
                "No Upcoming Meetings",
                style: GoogleFonts.montserrat(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                "You have no upcoming or ongoing meetings scheduled.",
                textAlign: TextAlign.center,
                style: GoogleFonts.montserrat(
                  fontSize: 12,
                  color: secondaryTextColor,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return widgets;
  }

  // Google Calendar style month transition banner
  Widget _buildMonthBanner(DateTime date, bool isDark) {
    final monthYear = DateFormat('MMMM yyyy').format(date);

    return Container(
      width: double.infinity,
      height: 96,
      margin: const EdgeInsets.only(top: 14, bottom: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
              : [const Color(0xFF1E3A8A), const Color(0xFF2563EB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Subtle decorative illustration background (buildings / skyline / calendar motif)
          Positioned(
            right: 12,
            bottom: -6,
            child: Opacity(
              opacity: 0.18,
              child: Row(
                children: [
                  Icon(Icons.apartment, size: 76, color: Colors.white),
                  Icon(Icons.location_city, size: 84, color: Colors.white),
                ],
              ),
            ),
          ),
          // Month & Year title
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  monthYear,
                  style: GoogleFonts.montserrat(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Upcoming Schedule',
                  style: GoogleFonts.montserrat(
                    color: Colors.white.withOpacity(0.75),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Vertical Date Row (Date indicator on left + meeting cards on right)
  Widget _buildDateRow({
    required _ScheduleDateGroup group,
    required AdvisorAttendanceProvider provider,
    required Color primaryBlue,
    required Color cardColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
  }) {
    final dayName = DateFormat('E').format(group.date); // e.g., "Fri", "Mon"
    final dayNumber = group.date.day.toString(); // e.g., "23", "26"

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left Column: Date Indicator
        SizedBox(
          width: 52,
          child: Column(
            children: [
              Text(
                dayName,
                style: GoogleFonts.montserrat(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: group.isToday
                      ? (isDark ? Colors.white : primaryBlue)
                      : Colors.grey,
                ),
              ),
              const SizedBox(height: 4),
              if (group.isToday)
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isDark ? Colors.white : primaryBlue,
                    boxShadow: [
                      BoxShadow(
                        color: (isDark ? Colors.white : primaryBlue)
                            .withOpacity(0.3),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    dayNumber,
                    style: GoogleFonts.montserrat(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.black : Colors.white,
                    ),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    dayNumber,
                    style: GoogleFonts.montserrat(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),

        // Right Column: Meetings or Nothing Planned
        Expanded(
          child: group.meetings.isEmpty
              ? Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 8),
                  child: Text(
                    'Nothing planned.',
                    style: GoogleFonts.montserrat(
                      fontSize: 14,
                      color: secondaryTextColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                )
              : Column(
                  children: group.meetings
                      .map(
                        (m) => _buildGoogleCalendarCard(
                          meeting: m,
                          provider: provider,
                          primaryBlue: primaryBlue,
                          isDark: isDark,
                        ),
                      )
                      .toList(),
                ),
        ),
      ],
    );
  }

  // Google Calendar style rounded event card (pill style in screenshot)
  Widget _buildGoogleCalendarCard({
    required AdvisorMeetingModel meeting,
    required AdvisorAttendanceProvider provider,
    required Color primaryBlue,
    required bool isDark,
  }) {
    bool isCompleted =
        meeting.checkOutTime != null || meeting.status == 'completed';
    bool isOngoing = meeting.checkInTime != null && !isCompleted;

    // Google Calendar style teal card background
    final cardBgColor = isDark
        ? const Color(0xFF267368)
        : const Color(0xFF2E7D6F);

    DateTime? startDateTime;
    DateTime? endDateTime;
    try {
      if (meeting.meetingDate.isNotEmpty &&
          meeting.startTime.isNotEmpty &&
          meeting.startTime != '--:--') {
        startDateTime = DateTime.parse(
          '${meeting.meetingDate} ${meeting.startTime}',
        );
      }
      if (meeting.meetingDate.isNotEmpty &&
          meeting.endTime.isNotEmpty &&
          meeting.endTime != '--:--') {
        endDateTime = DateTime.parse(
          '${meeting.meetingDate} ${meeting.endTime}',
        );
      }
    } catch (_) {}

    final now = DateTime.now();
    bool showCheckIn = false;
    bool showCheckOut = false;
    bool isAttending = false;

    // Check-in logic
    if (meeting.checkInTime == null && meeting.status != 'completed') {
      if (startDateTime != null) {
        DateTime earliestCheckIn =
            startDateTime.subtract(const Duration(minutes: 15));
        bool notEndedYet = endDateTime == null || now.isBefore(endDateTime);
        if (now.isAfter(earliestCheckIn) && notEndedYet) {
          showCheckIn = true;
        }
      } else {
        showCheckIn = true;
      }
    }

    // Check-out logic
    if (meeting.checkInTime != null && meeting.checkOutTime == null) {
      isAttending = true;
      if (startDateTime != null && endDateTime != null) {
        DateTime unlockCheckOutTime =
            startDateTime.add(const Duration(minutes: 10));
        if (now.isAfter(unlockCheckOutTime)) {
          showCheckOut = true;
        }
      } else if (startDateTime != null) {
        DateTime unlockCheckOutTime =
            startDateTime.add(const Duration(minutes: 10));
        if (now.isAfter(unlockCheckOutTime)) {
          showCheckOut = true;
        }
      } else {
        showCheckOut = true;
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AdvisorMeetingDetailsScreen(meeting: meeting),
              ),
            );
          },
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: cardBgColor,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top row: Title and Status Tag
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        meeting.title,
                        style: GoogleFonts.montserrat(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isOngoing
                            ? Colors.amber
                            : Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isOngoing ? 'ONGOING' : 'UPCOMING',
                        style: GoogleFonts.montserrat(
                          color: isOngoing ? Colors.black87 : Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Time Row
                Row(
                  children: [
                    const Icon(
                      Icons.access_time,
                      size: 13,
                      color: Colors.white70,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${_formatTime(meeting.startTime)} - ${_formatTime(meeting.endTime)}',
                      style: GoogleFonts.montserrat(
                        color: Colors.white.withOpacity(0.85),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),

                // Location Row (if present)
                if (meeting.location.isNotEmpty &&
                    meeting.location != 'null') ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 13,
                        color: Colors.white70,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          meeting.location,
                          style: GoogleFonts.montserrat(
                            color: Colors.white.withOpacity(0.85),
                            fontSize: 12,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],

                // Checked-in indicator
                if (meeting.checkInTime != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '✓ Checked in at ${_formatTime(meeting.checkInTime!)}',
                      style: GoogleFonts.montserrat(
                        color: const Color(0xFF86EFAC),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],

                // Action buttons if active
                if (showCheckIn || isAttending || showCheckOut) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: provider.isSaving
                          ? null
                          : () {
                              if (AdvisorAccessHelper.check(
                                context,
                                feature: 'attendance',
                              )) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => AdvisorCameraScreen(
                                      meeting: meeting,
                                      isCheckIn: showCheckIn,
                                    ),
                                  ),
                                );
                              }
                            },
                      icon: provider.isSaving
                          ? const SizedBox(
                              height: 14,
                              width: 14,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Icon(
                              isAttending
                                  ? Icons.exit_to_app
                                  : (showCheckOut
                                        ? Icons.logout
                                        : Icons.camera_alt),
                              size: 16,
                            ),
                      label: Text(
                        isAttending
                            ? 'Exit Meeting'
                            : (showCheckOut ? 'Check Out' : 'Check In'),
                        style: GoogleFonts.montserrat(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isAttending
                            ? Colors.redAccent
                            : (showCheckOut ? Colors.blue : Colors.white),
                        foregroundColor: isAttending || showCheckOut
                            ? Colors.white
                            : const Color(0xFF1E5E56),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  // TAB 2: HISTORY & STATS - Statistics Only (Meeting history removed as requested)
  Widget _buildHistoryTab(
    AdvisorAttendanceProvider provider,
    Color primaryBlue,
    Color cardColor,
    Color borderColor,
    Color textColor,
    Color secondaryTextColor,
  ) {
    if (provider.isLoadingHistory) {
      return Center(child: CircularProgressIndicator(color: primaryBlue));
    }

    final history = provider.history;
    if (history == null) {
      return Center(
        child: Text(
          'No attendance data found',
          style: GoogleFonts.montserrat(color: secondaryTextColor),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Attendance Overview',
            style: GoogleFonts.montserrat(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: textColor,
            ),
          ),
          const SizedBox(height: 16),

          // Stats Summary Cards
          Row(
            children: [
              Expanded(
                child: _buildHistoryStatCard(
                  'Attendance',
                  '${history.summary.attendancePercent.toStringAsFixed(1)}%',
                  Icons.trending_up,
                  Colors.green,
                  cardColor,
                  borderColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildHistoryStatCard(
                  'Total Meetings',
                  history.summary.totalMeetings.toString(),
                  Icons.event,
                  primaryBlue,
                  cardColor,
                  borderColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildHistoryStatCard(
                  'Present',
                  history.summary.present.toString(),
                  Icons.check_circle,
                  Colors.blue,
                  cardColor,
                  borderColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildHistoryStatCard(
                  'Absent',
                  history.summary.absent.toString(),
                  Icons.cancel,
                  Colors.red,
                  cardColor,
                  borderColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildHistoryStatCard(
    String label,
    String value,
    IconData icon,
    Color color,
    Color cardColor,
    Color borderColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 12),
          Text(
            value,
            style: GoogleFonts.montserrat(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.montserrat(
              fontSize: 12,
              color: Colors.grey,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(String timeStr) {
    if (timeStr.isEmpty || timeStr == '--:--') return timeStr;
    try {
      final upper = timeStr.toUpperCase();
      if (upper.contains('AM') || upper.contains('PM')) return timeStr;

      // Handle ISO strings with timezone or Z directly
      if (timeStr.contains('T') || timeStr.endsWith('Z')) {
        try {
          final dt = DateTime.parse(timeStr).toLocal();
          return DateFormat('h:mm a').format(dt);
        } catch (_) {}
      }

      String t = timeStr;
      if (t.contains(' ')) {
        t = t.split(' ').last;
      }

      final parts = t.split(':');
      if (parts.isEmpty) return timeStr;
      final hour = int.parse(parts[0]);
      final minute = parts.length > 1 ? int.parse(parts[1]) : 0;
      final period = hour >= 12 ? 'PM' : 'AM';
      final hour12 = hour % 12 == 0 ? 12 : hour % 12;
      return '$hour12:${minute.toString().padLeft(2, '0')} $period';
    } catch (_) {
      return timeStr;
    }
  }
}
