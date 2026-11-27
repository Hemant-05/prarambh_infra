import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:file_picker/file_picker.dart';
import 'package:prarambh_infra/core/utils/image_picker_helper.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/admin_project_provider.dart';
import 'package:prarambh_infra/core/utils/validators.dart';
import 'package:flutter/services.dart';

class AddUnitScreen extends StatefulWidget {
  final int projectId;
  const AddUnitScreen({super.key, required this.projectId});

  @override
  State<AddUnitScreen> createState() => _AddUnitScreenState();
}

class _AddUnitScreenState extends State<AddUnitScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _formKey = GlobalKey<FormState>();

  // Form Controllers for Single Unit
  final _towerCtrl = TextEditingController();
  final _floorCtrl = TextEditingController();
  final _unitCtrl = TextEditingController();
  final _areaCtrl = TextEditingController();
  final _buildupAreaCtrl = TextEditingController();
  final _rateCtrl = TextEditingController();
  final _plotDimCtrl = TextEditingController();

  // Dropdown States
  String _config = '1 BHK';
  String _type = 'FLAT';
  String _saleCategory = 'New Sale';
  String _facing = 'East';
  String _status = 'Available';
  String _location = 'GARDEN FACING';

  // Bulk Upload State
  File? _selectedCsvFile;

  // Unit Images State
  final List<File> _selectedUnitImages = [];

  Future<void> _pickImages() async {
    final List<File> images = await ImagePickerHelper.pickMultipleImages(
      context: context,
      title: 'Upload Unit Images',
      subtitle: 'Take a photo with camera or select from storage',
    );
    if (images.isNotEmpty) {
      setState(() {
        _selectedUnitImages.addAll(images);
      });
    }
  }

  void _removeImage(int index) {
    setState(() {
      _selectedUnitImages.removeAt(index);
    });
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _towerCtrl.dispose();
    _floorCtrl.dispose();
    _unitCtrl.dispose();
    _areaCtrl.dispose();
    _buildupAreaCtrl.dispose();
    _rateCtrl.dispose();
    _plotDimCtrl.dispose();
    super.dispose();
  }

  // THE FIX: Use FileType.any to bypass the Android/iOS CSV grey-out bug,
  // then manually validate that the user picked a .csv file.
  Future<void> _pickCSV() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      withData: true,
    );

    if (result != null && result.files.single.path != null) {
      String filePath = result.files.single.path!;
      String fileName = result.files.single.name;

      if (filePath.toLowerCase().endsWith('.csv') ||
          fileName.toLowerCase().endsWith('.csv')) {
        setState(() {
          _selectedCsvFile = File(filePath);
        });
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Invalid file type! Please select a .csv file.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryBlue = AppColors.getPrimaryBlue(context);
    final cardColor = AppColors.getCardColor(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Add Inventory',
          style: GoogleFonts.montserrat(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: primaryBlue,
          unselectedLabelColor: Colors.grey,
          indicatorColor: primaryBlue,
          tabs: const [
            Tab(text: 'Single Unit'),
            Tab(text: 'Bulk Upload (CSV)'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildSingleUnitForm(primaryBlue, cardColor),
          _buildBulkUploadForm(primaryBlue, cardColor),
        ],
      ),
    );
  }

  // ======================================================================
  // 1. SINGLE UNIT FORM
  // ======================================================================
  Widget _buildSingleUnitForm(Color primaryBlue, Color cardColor) {
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      'UNIT NUMBER',
                      _unitCtrl,
                      validator: (v) =>
                          Validators.validateRequired(v, 'UNIT NUMBER'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildTextField(
                      'FLOOR NUMBER',
                      _floorCtrl,
                      isNumber: true,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _buildTextField('BLOCK NAME', _towerCtrl)),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildDropdown('PROPERTY TYPE', _type, [
                      'FLAT',
                      'LAND FARMING',
                      'ROW HOUSE',
                      'BANGLOW',
                      'VILLA',
                      'PLOT',
                      'SHOP',
                      'OFFICE',
                      'P+C',
                    ], (v) => setState(() => _type = v!)),
                  ),

                ],
              ),
              const SizedBox(height: 16),

              // Unconditional Fields
              
              Row(
                children: [
                  Expanded(
                    child: _buildDropdown('CONFIGURATION', _config, [
                      '1 BHK',
                      '2 BHK',
                      '3 BHK',
                      '4 BHK',
                      'G + 1',
                      'G + 2',
                      'GROUND',
                      'NA',
                    ], (v) => setState(() => _config = v!)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildDropdown('FACING', _facing, [
                      'East',
                      'West',
                      'North',
                      'South',
                      'NA',
                    ], (v) => setState(() => _facing = v!)),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildDropdown('LOCATION', _location, [
                      'GARDEN FACING',
                      'CORNER',
                      'CORNER + GARDEN',
                      'NA',
                    ], (v) => setState(() => _location = v!)),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      'PLOT AREA(SQFT)',
                      _areaCtrl,
                      isNumber: true,
                      validator: (v) => Validators.validateInteger(
                        v,
                        'PLOT AREA(SQFT)',
                      ),
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(child: _buildTextField('DIMENSION', _plotDimCtrl)),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      'BUILD UP AREA(SQFT)',
                      _buildupAreaCtrl,
                      isNumber: true,
                      validator: (v) => Validators.validateInteger(
                        v,
                        'BUILD UP AREA(SQFT)',
                      ),
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildTextField(
                      'PRICE/SQFT',
                      _rateCtrl,
                      isNumber: true,
                      validator: (v) =>
                          Validators.validateInteger(v, 'PRICE/SQFT'),
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildDropdown('STATUS', _status, [
                      'Available',
                      'Booked',
                      'Sold',
                    ], (v) => setState(() => _status = v!)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildDropdown(
                      'SALE CATEGORY',
                      _saleCategory,
                      ['New Sale', 'Resale', 'Rent'],
                      (v) => setState(() => _saleCategory = v!),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // --- Unit Images Section ---
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Unit Images',
                    style: GoogleFonts.montserrat(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _pickImages,
                    icon: const Icon(Icons.add_photo_alternate, size: 18),
                    label: Text(
                      'Add Images',
                      style: GoogleFonts.montserrat(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    style: TextButton.styleFrom(foregroundColor: primaryBlue),
                  ),
                ],
              ),
              if (_selectedUnitImages.isNotEmpty) ...[
                const SizedBox(height: 12),
                SizedBox(
                  height: 100,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _selectedUnitImages.length,
                    itemBuilder: (context, index) {
                      return Stack(
                        children: [
                          Container(
                            margin: const EdgeInsets.only(right: 12),
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              image: DecorationImage(
                                image: FileImage(_selectedUnitImages[index]),
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          Positioned(
                            top: 4,
                            right: 16,
                            child: GestureDetector(
                              onTap: () => _removeImage(index),
                              child: CircleAvatar(
                                radius: 12,
                                backgroundColor: Colors.red.withOpacity(0.8),
                                child: const Icon(
                                  Icons.close,
                                  size: 14,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 24),

              Consumer<AdminProjectProvider>(
                builder: (context, provider, child) {
                  return SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: provider.isSaving
                          ? null
                          : () async {
                              if (!_formKey.currentState!.validate()) return;

                              final data = {
                                "project_id": widget.projectId,
                                "tower_name": _towerCtrl.text,
                                "floor_number": _floorCtrl.text,
                                "unit_number": _unitCtrl.text,
                                "configuration": _config,
                                "property_type": _type,
                                "sale_category": _saleCategory,
                                "facing": _facing,
                                "Location": _location,
                                "plot_number": _unitCtrl.text,
                                "plot_dimensions": _plotDimCtrl.text,
                                "area_sqft":
                                    double.tryParse(_areaCtrl.text) ?? 0,
                                "buildup_area":
                                    double.tryParse(_buildupAreaCtrl.text) ?? 0,
                                "rate_per_sqft":
                                    double.tryParse(_rateCtrl.text) ?? 0,
                                "availability_status": _status,
                              };
                              final success = await provider.createUnit(
                                data,
                                widget.projectId.toString(),
                                unitImages: _selectedUnitImages.isNotEmpty
                                    ? _selectedUnitImages
                                    : null,
                              );
                              if (success && mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Unit Added Successfully!'),
                                  ),
                                );
                                Navigator.pop(context);
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryBlue,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: provider.isSaving
                          ? const CircularProgressIndicator(color: Colors.white)
                          : Text(
                              'Add Unit',
                              style: GoogleFonts.montserrat(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ======================================================================
  // 2. BULK UPLOAD FORM (CSV)
  // ======================================================================
  Widget _buildBulkUploadForm(Color primaryBlue, Color cardColor) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.blue[50],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blue.withOpacity(0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.info_outline, color: primaryBlue),
                    const SizedBox(width: 8),
                    Text(
                      'CSV Template Guide',
                      style: GoogleFonts.montserrat(
                        fontWeight: FontWeight.bold,
                        color: primaryBlue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Please ensure your Excel file is Saved As a .CSV format before uploading.\n\nRequired Columns:\nTower | Floor | Unit | Config | Type | Sale | Facing | Location | Plot No | Dimensions | Area | Rate | Size | Status',
                  style: GoogleFonts.montserrat(
                    fontSize: 12,
                    color: Colors.black87,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          GestureDetector(
            onTap: _pickCSV,
            child: DottedBorder(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 40),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Icon(
                      _selectedCsvFile != null
                          ? Icons.check_circle
                          : Icons.upload_file,
                      size: 40,
                      color: _selectedCsvFile != null
                          ? Colors.green
                          : primaryBlue,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _selectedCsvFile != null
                          ? _selectedCsvFile!.path.split('/').last
                          : 'Tap to Select CSV File',
                      style: GoogleFonts.montserrat(
                        fontWeight: FontWeight.bold,
                        color: _selectedCsvFile != null
                            ? Colors.green
                            : primaryBlue,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),

          if (_selectedCsvFile != null)
            Consumer<AdminProjectProvider>(
              builder: (context, provider, child) {
                return SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: provider.isSaving
                        ? null
                        : () async {
                            final success = await provider.bulkUploadUnits(
                              widget.projectId.toString(),
                              _selectedCsvFile!,
                            );
                            if (success && mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Bulk Units Uploaded Successfully!',
                                  ),
                                  backgroundColor: Colors.green,
                                ),
                              );
                              Navigator.pop(context);
                            } else if (!success && mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Upload Failed. Check your CSV format.',
                                  ),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: provider.isSaving
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text(
                            'Upload CSV to Server',
                            style: GoogleFonts.montserrat(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  // --- UI Helpers ---
  Widget _buildTextField(
    String label,
    TextEditingController controller, {
    bool isNumber = false,
    String? Function(String?)? validator,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.montserrat(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: Colors.grey[600],
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          validator: validator,
          inputFormatters: inputFormatters,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          style: GoogleFonts.montserrat(fontSize: 13),
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            errorStyle: GoogleFonts.montserrat(fontSize: 10, height: 0.8),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown(
    String label,
    String value,
    List<String> items,
    ValueChanged<String?> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.montserrat(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: Colors.grey[600],
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              icon: const Icon(Icons.keyboard_arrow_down, color: Colors.grey),
              style: GoogleFonts.montserrat(
                fontSize: 13,
                color: Colors.black87,
              ),
              items: items
                  .map(
                    (item) => DropdownMenuItem(value: item, child: Text(item)),
                  )
                  .toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}
