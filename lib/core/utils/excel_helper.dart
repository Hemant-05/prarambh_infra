import 'dart:io';
import 'package:excel/excel.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../features/admin/data/models/lead_models.dart';

class ExcelHelper {
  static const String _xlsxMimeType =
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

  static Future<bool> _buildAndShareExcel({
    required String prefix,
    required List<String> headers,
    required List<List<CellValue>> rows,
    required String shareText,
  }) async {
    try {
      final excel = Excel.createExcel();
      final String sheetName =
          prefix.length > 31 ? prefix.substring(0, 31) : prefix;
      final Sheet sheetObject = excel[sheetName];
      excel.setDefaultSheet(sheetName);
      if (sheetName != 'Sheet1' && excel.sheets.containsKey('Sheet1')) {
        excel.delete('Sheet1');
      }

      for (int i = 0; i < headers.length; i++) {
        final cell = sheetObject.cell(
          CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0),
        );
        cell.value = TextCellValue(headers[i]);
        cell.cellStyle = CellStyle(
          bold: true,
          backgroundColorHex: ExcelColor.blue,
          fontColorHex: ExcelColor.white,
          horizontalAlign: HorizontalAlign.Center,
        );
      }

      for (int i = 0; i < rows.length; i++) {
        final row = rows[i];
        for (int j = 0; j < row.length; j++) {
          sheetObject
              .cell(CellIndex.indexByColumnRow(columnIndex: j, rowIndex: i + 1))
              .value = row[j];
        }
      }

      final String fileName =
          "${prefix}_${DateFormat('yyyy-MM-dd_HHmm').format(DateTime.now())}.xlsx";
      final directory = await getTemporaryDirectory();
      final String path = "${directory.path}/$fileName";
      final File file = File(path);

      final List<int>? bytes = excel.encode();
      if (bytes != null) {
        await file.writeAsBytes(bytes, flush: true);
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(path, mimeType: _xlsxMimeType)],
            text: shareText,
            subject: shareText,
          ),
        );
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('$prefix Excel Export Error: $e');
      return false;
    }
  }

  static Future<bool> exportLeadsToExcel(
    List<dynamic> leads, {
    String prefix = 'Priority_Leads',
  }) async {
    final rows = leads.map((item) {
      if (item is LeadModel) {
        return <CellValue>[
          TextCellValue(item.id),
          TextCellValue(item.clientName),
          TextCellValue(item.clientNumber),
          TextCellValue(item.advisorCode),
          TextCellValue(item.source),
          TextCellValue(item.clientAge),
          TextCellValue(item.clientOccupation),
          TextCellValue(item.leadCategory),
          TextCellValue(item.leadPotential),
          TextCellValue(item.clientAddress),
          TextCellValue(item.ownsHouse),
          TextCellValue(item.annualIncome),
          TextCellValue(item.keyDecisionMaker ? 'Yes' : 'No'),
          TextCellValue(item.isPriority ? 'Yes' : 'No'),
          TextCellValue(item.stage),
          TextCellValue(item.propertyId == 0 ? '' : item.propertyId.toString()),
          TextCellValue(item.callOutCome),
          TextCellValue(item.reason),
          TextCellValue(item.notes),
          TextCellValue(item.reminder),
          TextCellValue(item.meetingPoint),
          TextCellValue(item.communicationAttempt.toString()),
          TextCellValue(item.createdAt),
          TextCellValue(item.updatedAt),
        ];
      }
      final lead = Map<String, dynamic>.from(item as Map);
      return <CellValue>[
        TextCellValue(lead['id']?.toString() ?? ''),
        TextCellValue(lead['client_name']?.toString() ?? ''),
        TextCellValue(lead['client_number']?.toString() ?? ''),
        TextCellValue(lead['advisor_code']?.toString() ?? ''),
        TextCellValue(lead['source']?.toString() ?? ''),
        TextCellValue(lead['client_age']?.toString() ?? ''),
        TextCellValue(lead['client_occupation']?.toString() ?? ''),
        TextCellValue(lead['lead_category']?.toString() ?? ''),
        TextCellValue(lead['lead_potential']?.toString() ?? ''),
        TextCellValue(lead['client_address']?.toString() ?? ''),
        TextCellValue(lead['owns_house']?.toString() ?? ''),
        TextCellValue(lead['annual_income']?.toString() ?? ''),
        TextCellValue(
          lead['key_decision_maker']?.toString() == '1' ||
                  lead['key_decision_maker'] == true
              ? 'Yes'
              : 'No',
        ),
        TextCellValue(
          lead['is_priority']?.toString() == '1' || lead['is_priority'] == true
              ? 'Yes'
              : 'No',
        ),
        TextCellValue(lead['stage']?.toString() ?? ''),
        TextCellValue(
          lead['property_id']?.toString() == '0'
              ? ''
              : lead['property_id']?.toString() ?? '',
        ),
        TextCellValue(lead['call_outcome']?.toString() ?? ''),
        TextCellValue(lead['reason']?.toString() ?? ''),
        TextCellValue(lead['notes']?.toString() ?? ''),
        TextCellValue(lead['reminder']?.toString() ?? ''),
        TextCellValue(lead['meeting_point']?.toString() ?? ''),
        TextCellValue(lead['communication_attempt']?.toString() ?? '0'),
        TextCellValue(lead['created_at']?.toString() ?? ''),
        TextCellValue(lead['updated_at']?.toString() ?? ''),
      ];
    }).toList();

    return _buildAndShareExcel(
      prefix: prefix,
      headers: const [
        'ID',
        'Client Name',
        'Client Number',
        'Advisor Code',
        'Source',
        'Age',
        'Occupation',
        'Category (A/B/C)',
        'Potential (Hot/Warm/Cold)',
        'Client Address',
        'Owns House',
        'Annual Income',
        'Decision Maker',
        'Is Priority',
        'Stage',
        'Property ID',
        'Call Outcome',
        'Reason',
        'Notes',
        'Reminder',
        'Meeting Point',
        'Comm. Attempts',
        'Created At',
        'Updated At',
      ],
      rows: rows,
      shareText: '$prefix Export',
    );
  }

  static Future<bool> exportRecruitmentToExcel(
    List<dynamic> records, {
    String prefix = 'Recruitment_Data',
  }) async {
    final rows = records.map((raw) {
      final item = Map<String, dynamic>.from(raw as Map);
      return <CellValue>[
        TextCellValue(item['id']?.toString() ?? ''),
        TextCellValue(
          (item['Advisor_code'] ?? item['advisor_code'])?.toString() ?? '',
        ),
        TextCellValue(item['full_name']?.toString().trim() ?? ''),
        TextCellValue(item['designation']?.toString().trim() ?? ''),
        TextCellValue(item['advisor_type']?.toString().trim() ?? ''),
        TextCellValue(item['status']?.toString().trim() ?? ''),
        TextCellValue(item['created_at']?.toString().trim() ?? ''),
        TextCellValue(item['leader_name']?.toString().trim() ?? ''),
        TextCellValue(item['leader_code']?.toString().trim() ?? ''),
      ];
    }).toList();

    return _buildAndShareExcel(
      prefix: prefix,
      headers: const [
        'ID',
        'Advisor Code',
        'Full Name',
        'Designation',
        'Advisor Type',
        'Status',
        'Created At',
        'Leader Name',
        'Leader Code',
      ],
      rows: rows,
      shareText: 'Recruitment Data Export',
    );
  }

  static Future<bool> exportMeetingsToExcel(
    List<dynamic> records, {
    String prefix = 'Meetings_Data',
  }) async {
    final rows = records.map((raw) {
      final item = Map<String, dynamic>.from(raw as Map);
      return <CellValue>[
        TextCellValue(item['id']?.toString() ?? ''),
        TextCellValue(item['title']?.toString().trim() ?? ''),
        TextCellValue(item['location']?.toString().trim() ?? ''),
        TextCellValue(item['meeting_date']?.toString().trim() ?? ''),
        TextCellValue(item['start_time']?.toString().trim() ?? ''),
        TextCellValue(item['end_time']?.toString().trim() ?? ''),
        TextCellValue(item['total_attendees']?.toString() ?? '0'),
      ];
    }).toList();

    return _buildAndShareExcel(
      prefix: prefix,
      headers: const [
        'ID',
        'Title',
        'Location',
        'Meeting Date',
        'Start Time',
        'End Time',
        'Total Attendees',
      ],
      rows: rows,
      shareText: 'Meetings Data Export',
    );
  }

  static Future<bool> exportBusinessAnalysisToExcel(
    List<dynamic> records, {
    String prefix = 'Business_Analytics',
  }) async {
    final rows = records.map((raw) {
      final item = Map<String, dynamic>.from(raw as Map);
      return <CellValue>[
        TextCellValue(item['deal_id']?.toString() ?? ''),
        TextCellValue(item['client_name']?.toString().trim() ?? ''),
        TextCellValue(item['advisor_code']?.toString().trim() ?? ''),
        TextCellValue(item['project_name']?.toString().trim() ?? ''),
        TextCellValue(item['unit_number']?.toString().trim() ?? ''),
        TextCellValue(item['token_amount']?.toString().trim() ?? ''),
        TextCellValue(item['net_deal_value']?.toString().trim() ?? ''),
        TextCellValue(item['gross_value']?.toString().trim() ?? ''),
        TextCellValue(item['created_at']?.toString().trim() ?? ''),
      ];
    }).toList();

    return _buildAndShareExcel(
      prefix: prefix,
      headers: const [
        'Deal ID',
        'Client Name',
        'Advisor Code',
        'Project Name',
        'Unit Number',
        'Token Amount',
        'Net Deal Value',
        'Gross Value',
        'Created At',
      ],
      rows: rows,
      shareText: 'Business Analytics Export',
    );
  }

  static Future<bool> exportUpcomingInstallmentsToExcel(
    List<dynamic> records, {
    String prefix = 'Upcoming_Installments',
  }) async {
    final rows = records.map((raw) {
      final item = Map<String, dynamic>.from(raw as Map);
      final overdue = item['is_overdue'] == true ||
          item['is_overdue']?.toString() == '1' ||
          item['is_overdue']?.toString().toLowerCase() == 'true';
      return <CellValue>[
        TextCellValue(item['deal_id']?.toString() ?? ''),
        TextCellValue(item['installment_index']?.toString() ?? ''),
        TextCellValue(item['client_name']?.toString().trim() ?? ''),
        TextCellValue(item['client_number']?.toString().trim() ?? ''),
        TextCellValue(item['advisor_code']?.toString().trim() ?? ''),
        TextCellValue(item['advisor_name']?.toString().trim() ?? ''),
        TextCellValue(item['project_name']?.toString().trim() ?? ''),
        TextCellValue(item['unit_number']?.toString().trim() ?? ''),
        TextCellValue(item['installment_date']?.toString().trim() ?? ''),
        TextCellValue(item['installment_amount']?.toString().trim() ?? ''),
        TextCellValue(item['installment_status']?.toString().trim() ?? ''),
        TextCellValue(overdue ? 'Yes' : 'No'),
      ];
    }).toList();

    return _buildAndShareExcel(
      prefix: prefix,
      headers: const [
        'Deal ID',
        'Installment #',
        'Client Name',
        'Client Number',
        'Advisor Code',
        'Advisor Name',
        'Project Name',
        'Unit Number',
        'Installment Date',
        'Installment Amount',
        'Status',
        'Is Overdue',
      ],
      rows: rows,
      shareText: 'Upcoming Installments Export',
    );
  }

  static Future<bool> exportBusinessMisToExcel(
    dynamic misData, {
    String prefix = 'Business_MIS',
  }) async {
    if (misData is List) {
      final rows = misData.map((raw) {
        final item = Map<String, dynamic>.from(raw as Map);
        return <CellValue>[
          TextCellValue(item['total_projects']?.toString() ?? '0'),
          TextCellValue(item['total_units']?.toString() ?? '0'),
          TextCellValue(item['units_sold']?.toString() ?? '0'),
          TextCellValue(item['active_advisors']?.toString() ?? '0'),
          TextCellValue(item['total_leads']?.toString() ?? '0'),
          TextCellValue(item['total_revenue_generated']?.toString() ?? '0'),
          TextCellValue(item['total_commission_paid']?.toString() ?? '0'),
        ];
      }).toList();

      return _buildAndShareExcel(
        prefix: prefix,
        headers: const [
          'Total Projects',
          'Total Units',
          'Units Sold',
          'Active Advisors',
          'Total Leads',
          'Total Revenue Generated',
          'Total Commission Paid',
        ],
        rows: rows,
        shareText: 'Business MIS Export',
      );
    }

    final item = Map<String, dynamic>.from(misData as Map);
    const knownLabels = <String, String>{
      'total_projects': 'Total Projects',
      'total_units': 'Total Units',
      'units_sold': 'Units Sold',
      'active_advisors': 'Active Advisors',
      'total_leads': 'Total Leads',
      'total_revenue_generated': 'Total Revenue Generated',
      'total_commission_paid': 'Total Commission Paid',
    };

    final rows = <List<CellValue>>[
      for (final entry in knownLabels.entries)
        <CellValue>[
          TextCellValue(entry.value),
          TextCellValue(item[entry.key]?.toString() ?? '0'),
        ],
      for (final entry in item.entries)
        if (!knownLabels.containsKey(entry.key))
          <CellValue>[
            TextCellValue(entry.key),
            TextCellValue(entry.value?.toString() ?? ''),
          ],
    ];

    return _buildAndShareExcel(
      prefix: prefix,
      headers: const ['Metric', 'Value'],
      rows: rows,
      shareText: 'Business MIS Export',
    );
  }

  static Future<bool> exportAdvisorIncomeToExcel(
    List<dynamic> records, {
    String? advisorCode,
    String prefix = 'Advisor_Income',
  }) async {
    final rows = records.map((raw) {
      final item = Map<String, dynamic>.from(raw as Map);
      return <CellValue>[
        TextCellValue(item['id']?.toString() ?? ''),
        TextCellValue(item['advisor_code']?.toString().trim() ?? ''),
        TextCellValue(item['advisor_name']?.toString().trim() ?? ''),
        TextCellValue(item['project_name']?.toString().trim() ?? ''),
        TextCellValue(item['unit_number']?.toString().trim() ?? ''),
        TextCellValue(item['total_commission']?.toString().trim() ?? ''),
        TextCellValue(item['status']?.toString().trim() ?? ''),
        TextCellValue(item['created_at']?.toString().trim() ?? ''),
      ];
    }).toList();

    final cleanCode = advisorCode?.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '');
    final filePrefix = (cleanCode != null && cleanCode.isNotEmpty)
        ? '${prefix}_$cleanCode'
        : prefix;

    return _buildAndShareExcel(
      prefix: filePrefix,
      headers: const [
        'ID',
        'Advisor Code',
        'Advisor Name',
        'Project Name',
        'Unit Number',
        'Total Commission',
        'Status',
        'Created At',
      ],
      rows: rows,
      shareText: (cleanCode != null && cleanCode.isNotEmpty)
          ? 'Advisor Income Export ($cleanCode)'
          : 'Advisor Income Export',
    );
  }
}
