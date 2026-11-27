// lib/features/advisor/presentation/screens/installment_calculator_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/pip_helper.dart';
import '../../../../core/widgets/back_button.dart';

class InstallmentCalculatorScreen extends StatefulWidget {
  const InstallmentCalculatorScreen({super.key});

  @override
  State<InstallmentCalculatorScreen> createState() =>
      _InstallmentCalculatorScreenState();
}

class _InstallmentCalculatorScreenState
    extends State<InstallmentCalculatorScreen> {
  final TextEditingController _areaController = TextEditingController();
  final TextEditingController _rateController = TextEditingController();

  Map<String, dynamic>? _selectedPlan;
  double _totalPrice = 0.0;
  List<double> _installments = [];

  final List<Map<String, dynamic>> _plans = [
    {
      'name': '25% - 75%',
      'percentages': [25, 75],
      'parts': 2,
    },
    {
      'name': '50% - 50%',
      'percentages': [50, 50],
      'parts': 2,
    },
    {
      'name': '33% - 33% - 34%',
      'percentages': [33, 33, 34],
      'parts': 3,
    },
    {
      'name': '25% - 25% - 50%',
      'percentages': [25, 25, 50],
      'parts': 3,
    },
    {
      'name': '25% - 25% - 25% - 25%',
      'percentages': [25, 25, 25, 25],
      'parts': 4,
    },
    {
      'name': '20% - 20% - 20% - 20% - 20%',
      'percentages': [20, 20, 20, 20, 20],
      'parts': 5,
    },
  ];

  // Quick select plot areas in sq. ft.
  final List<double> _quickAreas = [600, 800, 1000, 1200, 1500, 2000];

  @override
  void initState() {
    super.initState();
    _selectedPlan = _plans[0];
  }

  void _calculateInstallments() {
    final areaText = _areaController.text.trim().replaceAll(',', '');
    final rateText = _rateController.text.trim().replaceAll(',', '');

    final double area = double.tryParse(areaText) ?? 0.0;
    final double rate = double.tryParse(rateText) ?? 0.0;

    final double total = (area > 0 && rate > 0) ? (area * rate) : 0.0;

    setState(() {
      _totalPrice = total;
      if (total <= 0 || _selectedPlan == null) {
        _installments = [];
      } else {
        final List<int> percentages =
            List<int>.from(_selectedPlan!['percentages']);
        _installments = percentages.map((p) => (total * p) / 100).toList();
      }
    });
  }

  void _resetFields() {
    _areaController.clear();
    _rateController.clear();
    setState(() {
      _totalPrice = 0.0;
      _installments = [];
    });
  }

  String _formatCurrency(double amount) {
    if (amount <= 0) return '₹ 0';
    final hasDecimal = amount != amount.truncateToDouble();
    return NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹ ',
      decimalDigits: hasDecimal ? 2 : 0,
    ).format(amount);
  }

  String _formatNumber(double number) {
    if (number <= 0) return '0';
    final hasDecimal = number != number.truncateToDouble();
    return NumberFormat.decimalPattern(
      'en_IN',
    ).format(hasDecimal ? number : number.toInt());
  }

  @override
  void dispose() {
    _areaController.dispose();
    _rateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primaryBlue = AppColors.getPrimaryBlue(context);
    final scaffoldBg = AppColors.getScaffoldColor(context);
    final cardColor = AppColors.getCardColor(context);
    final textColor = AppColors.getTextColor(context);
    final secondaryTextColor = AppColors.getSecondaryTextColor(context);
    final borderColor = AppColors.getBorderColor(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final double currentArea =
        double.tryParse(_areaController.text.trim().replaceAll(',', '')) ?? 0.0;
    final double currentRate =
        double.tryParse(_rateController.text.trim().replaceAll(',', '')) ?? 0.0;

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        backgroundColor: isDark ? Theme.of(context).cardColor : primaryBlue,
        elevation: 0,
        centerTitle: true,
        leading: backButton(isDark: !isDark),
        title: Text(
          'Installment Calculator',
          style: GoogleFonts.montserrat(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: Colors.white,
          ),
        ),
        actions: [
          if (currentArea > 0 || currentRate > 0)
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.white),
              tooltip: 'Reset Fields',
              onPressed: _resetFields,
            ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            // Hero Display: Total Property Amount
            _buildTotalAmountHeader(
              primaryBlue: primaryBlue,
              area: currentArea,
              rate: currentRate,
              isDark: isDark,
            ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Section 1: Inputs (Area & Rate)
                  _buildInputSection(
                    cardColor: cardColor,
                    borderColor: borderColor,
                    textColor: textColor,
                    secondaryTextColor: secondaryTextColor,
                    primaryBlue: primaryBlue,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 24),

                  // Section 2: Plan Selector
                  _buildSectionTitle('Select Installment Plan', textColor),
                  const SizedBox(height: 12),
                  _buildPlanSelector(
                    primaryBlue: primaryBlue,
                    cardColor: cardColor,
                    borderColor: borderColor,
                    textColor: textColor,
                    secondaryTextColor: secondaryTextColor,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 28),

                  // Section 3: Payment Breakdown
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildSectionTitle('Installment Breakdown', textColor),
                      if (_installments.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: primaryBlue.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${_installments.length} Payments',
                            style: GoogleFonts.montserrat(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: primaryBlue,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  _installments.isEmpty
                      ? _buildEmptyState(
                          cardColor: cardColor,
                          borderColor: borderColor,
                          secondaryTextColor: secondaryTextColor,
                          textColor: textColor,
                        )
                      : Column(
                          children: [
                            _buildResultList(
                              primaryBlue: primaryBlue,
                              cardColor: cardColor,
                              borderColor: borderColor,
                              textColor: textColor,
                              secondaryTextColor: secondaryTextColor,
                              isDark: isDark,
                            ),
                            const SizedBox(height: 12),
                            // Summary footer
                            _buildSummaryFooter(
                              cardColor: cardColor,
                              borderColor: borderColor,
                              textColor: textColor,
                              secondaryTextColor: secondaryTextColor,
                            ),
                          ],
                        ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Hero Card showing the computed Total Property Amount
  Widget _buildTotalAmountHeader({
    required Color primaryBlue,
    required double area,
    required double rate,
    required bool isDark,
  }) {
    final bool hasValidCalculation = area > 0 && rate > 0 && _totalPrice > 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : primaryBlue,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.real_estate_agent,
                  color: Colors.white,
                  size: 16,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'TOTAL PROPERTY AMOUNT',
                style: GoogleFonts.montserrat(
                  color: Colors.white.withOpacity(0.85),
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Total Price Large Display
          Text(
            hasValidCalculation ? _formatCurrency(_totalPrice) : '₹ 0',
            style: GoogleFonts.montserrat(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 10),

          // Calculation formula indicator
          if (hasValidCalculation)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.18),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.25)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.calculate_outlined,
                    color: Colors.white,
                    size: 14,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${_formatNumber(area)} sq. ft.  ×  ₹${_formatNumber(rate)}/sq. ft.',
                    style: GoogleFonts.montserrat(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            )
          else
            Text(
              'Enter property area & rate per sq. ft. below to calculate',
              style: GoogleFonts.montserrat(
                color: Colors.white.withOpacity(0.7),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
        ],
      ),
    );
  }

  // Section 1: Inputs for Area and Rate per sq. ft.
  Widget _buildInputSection({
    required Color cardColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
    required Color primaryBlue,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.edit_note, size: 20, color: primaryBlue),
              const SizedBox(width: 8),
              Text(
                'Property Calculation Inputs',
                style: GoogleFonts.montserrat(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Input 1: Area in Square Feet
          Text(
            'Area in Square Feet (sq. ft.)',
            style: GoogleFonts.montserrat(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _areaController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: GoogleFonts.montserrat(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
            ],
            onChanged: (_) => _calculateInstallments(),
            decoration: InputDecoration(
              prefixIcon: Icon(
                Icons.square_foot,
                color: primaryBlue,
                size: 22,
              ),
              suffixText: 'sq. ft.',
              suffixStyle: GoogleFonts.montserrat(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: secondaryTextColor,
              ),
              hintText: 'e.g. 1000',
              hintStyle: GoogleFonts.montserrat(
                fontSize: 14,
                color: secondaryTextColor.withOpacity(0.6),
              ),
              filled: true,
              fillColor: isDark
                  ? const Color(0xFF1E1E1E)
                  : const Color(0xFFF8FAFC),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: borderColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: borderColor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: primaryBlue, width: 2),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Quick selection chips for common area sizes
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: _quickAreas.map((areaValue) {
                final areaStr = areaValue.toInt().toString();
                final isSelected = _areaController.text == areaStr;

                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    onTap: () {
                      _areaController.text = areaStr;
                      _calculateInstallments();
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? primaryBlue.withOpacity(0.15)
                            : (isDark
                                ? const Color(0xFF262626)
                                : const Color(0xFFF1F5F9)),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSelected
                              ? primaryBlue
                              : borderColor.withOpacity(0.5),
                        ),
                      ),
                      child: Text(
                        '${_formatNumber(areaValue)} sq. ft.',
                        style: GoogleFonts.montserrat(
                          fontSize: 11,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.w500,
                          color: isSelected ? primaryBlue : secondaryTextColor,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 18),

          // Input 2: Rate per Square Foot
          Text(
            'Rate per Square Foot (₹)',
            style: GoogleFonts.montserrat(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _rateController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: GoogleFonts.montserrat(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
            ],
            onChanged: (_) => _calculateInstallments(),
            decoration: InputDecoration(
              prefixIcon: Icon(
                Icons.currency_rupee,
                color: primaryBlue,
                size: 20,
              ),
              suffixText: '₹ / sq. ft.',
              suffixStyle: GoogleFonts.montserrat(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: secondaryTextColor,
              ),
              hintText: 'e.g. 2500',
              hintStyle: GoogleFonts.montserrat(
                fontSize: 14,
                color: secondaryTextColor.withOpacity(0.6),
              ),
              filled: true,
              fillColor: isDark
                  ? const Color(0xFF1E1E1E)
                  : const Color(0xFFF8FAFC),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: borderColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: borderColor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: primaryBlue, width: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Section 2: Installment Plan Selector Chips
  Widget _buildPlanSelector({
    required Color primaryBlue,
    required Color cardColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
  }) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: _plans.map((plan) {
        final bool isSelected = _selectedPlan == plan;
        final int parts = plan['parts'] as int;

        return InkWell(
          onTap: () {
            setState(() => _selectedPlan = plan);
            _calculateInstallments();
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? primaryBlue : cardColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? primaryBlue : borderColor,
                width: isSelected ? 1.5 : 1,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: primaryBlue.withOpacity(0.28),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : [],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  plan['name'],
                  style: GoogleFonts.montserrat(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? Colors.white : textColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$parts installments',
                  style: GoogleFonts.montserrat(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: isSelected
                        ? Colors.white.withOpacity(0.8)
                        : secondaryTextColor,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  // Section 3: List of calculated installments
  Widget _buildResultList({
    required Color primaryBlue,
    required Color cardColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
  }) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _installments.length,
      itemBuilder: (context, index) {
        final percentage = _selectedPlan!['percentages'][index];
        final amount = _installments[index];
        final isBooking = index == 0;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.2 : 0.02),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              // Installment Number Badge
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isBooking
                      ? primaryBlue.withOpacity(0.12)
                      : (isDark
                          ? const Color(0xFF262626)
                          : const Color(0xFFF1F5F9)),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isBooking
                        ? primaryBlue.withOpacity(0.4)
                        : Colors.transparent,
                  ),
                ),
                child: Center(
                  child: Text(
                    '${index + 1}',
                    style: GoogleFonts.montserrat(
                      color: isBooking ? primaryBlue : textColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),

              // Title and Payment Share
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isBooking
                          ? 'Installment 1 (Down Payment)'
                          : 'Installment ${index + 1}',
                      style: GoogleFonts.montserrat(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Payment share: $percentage%',
                      style: GoogleFonts.montserrat(
                        fontSize: 11,
                        color: secondaryTextColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              // Formatted Installment Amount
              Text(
                PipHelper.formatPip(amount),
                style: GoogleFonts.montserrat(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF16A34A), // Vibrant Green
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Summary footer confirming the 100% total
  Widget _buildSummaryFooter({
    required Color cardColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryTextColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF16A34A).withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF16A34A).withOpacity(0.3)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const Icon(
                Icons.check_circle,
                color: Color(0xFF16A34A),
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                'Total (100% Plan)',
                style: GoogleFonts.montserrat(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
            ],
          ),
          Text(
            _formatCurrency(_totalPrice),
            style: GoogleFonts.montserrat(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF16A34A),
            ),
          ),
        ],
      ),
    );
  }

  // Empty state when inputs are missing
  Widget _buildEmptyState({
    required Color cardColor,
    required Color borderColor,
    required Color secondaryTextColor,
    required Color textColor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          Icon(
            Icons.calculate_outlined,
            size: 54,
            color: secondaryTextColor.withOpacity(0.35),
          ),
          const SizedBox(height: 14),
          Text(
            'Enter Area & Rate per sq. ft.',
            style: GoogleFonts.montserrat(
              color: textColor,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'The total property price and payment installments will be computed automatically.',
            textAlign: TextAlign.center,
            style: GoogleFonts.montserrat(
              color: secondaryTextColor,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, Color textColor) {
    return Text(
      title,
      style: GoogleFonts.montserrat(
        fontSize: 15,
        fontWeight: FontWeight.bold,
        color: textColor,
      ),
    );
  }
}
