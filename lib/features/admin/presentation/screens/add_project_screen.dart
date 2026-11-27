import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../../core/widgets/multi_select_dropdown.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:prarambh_infra/core/utils/image_picker_helper.dart';
import 'package:prarambh_infra/features/admin/presentation/providers/admin_project_provider.dart';
import 'package:provider/provider.dart';
import '../../../../../core/theme/app_colors.dart';
import 'package:prarambh_infra/core/utils/validators.dart';
import 'package:flutter/services.dart';
import '../../data/models/project_model.dart'; // NEW: Import the model

class AddProjectScreen extends StatefulWidget {
  // NEW: Optional parameter. If null, it's "Add". If provided, it's "Edit".
  final ProjectModel? existingProject;

  const AddProjectScreen({super.key, this.existingProject});

  @override
  State<AddProjectScreen> createState() => _AddProjectScreenState();
}

class _AddProjectScreenState extends State<AddProjectScreen> {
  final _formKey = GlobalKey<FormState>();
  int _currentStep = 0;

  // State Variables
  List<String> _selectedProjectTypes = ['Residential'];
  List<String> _selectedPropertyTypes = ['Row House'];
  String _projectStatus = 'Ongoing';
  bool _reraApproved = false;
  bool _tncpApproved = false;

  // Controllers
  final _nameCtrl = TextEditingController();
  final _devCtrl = TextEditingController();
  final _landOwnerCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _reraCtrl = TextEditingController();
  final _tncpCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _mapLinkCtrl = TextEditingController();
  final _marketValueCtrl = TextEditingController();
  RangeValues _budgetRange = const RangeValues(1000000, 100000000);
  final _budgetMinCtrl = TextEditingController(text: '1000000');
  final _budgetMaxCtrl = TextEditingController(text: '100000000');
  final _rateCtrl = TextEditingController();
  final _buildAreaCtrl = TextEditingController();
  final _totalPlotsCtrl = TextEditingController();
  final _amenitiesCtrl = TextEditingController();
  final _specialtiesCtrl = TextEditingController();

  // Media Files (New uploads)
  final List<File> _selectedImages = [];
  File? _selectedVideo;
  File? _selectedBrochure;

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    // NEW: Pre-fill data if we are in "Edit" mode
    if (widget.existingProject != null) {
      final p = widget.existingProject!;
      _nameCtrl.text = p.projectName;
      _devCtrl.text = p.developerName;
      _landOwnerCtrl.text = p.landOwnerName;
      _descCtrl.text = p.description;
      _reraCtrl.text = p.reraNumber;
      _tncpCtrl.text = p.tncpNumber;
      _addressCtrl.text = p.fullAddress;
      _cityCtrl.text = p.city;
      _mapLinkCtrl.text = p.locationMapUrl;
      _marketValueCtrl.text = p.marketValue.toString();
      if (p.budgetRange.isNotEmpty) {
        final parts = p.budgetRange.split('-');
        if (parts.length == 2) {
          final minStr = parts[0].replaceAll(RegExp(r'[^0-9]'), '');
          final maxStr = parts[1].replaceAll(RegExp(r'[^0-9]'), '');
          final min = double.tryParse(minStr) ?? 1000000;
          final max = double.tryParse(maxStr) ?? 100000000;
          if (min >= 1000000 && max <= 100000000 && min <= max) {
            _budgetRange = RangeValues(min, max);
            _budgetMinCtrl.text = min.toInt().toString();
            _budgetMaxCtrl.text = max.toInt().toString();
          }
        }
      }
      _rateCtrl.text = p.ratePerSqft.toString();
      _buildAreaCtrl.text = p.buildArea;
      _totalPlotsCtrl.text = p.totalPlots.toString();
      _amenitiesCtrl.text = p.amenities.join(', ');
      _specialtiesCtrl.text = p.specialties.join(', ');

      _reraApproved = p.reraNumber.isNotEmpty;
      _tncpApproved = p.tncpNumber.isNotEmpty;

      // Safe assignment for dropdowns to prevent crashes if DB has legacy data
      final validTypes = [
        'Residential',
        'Commercial',
        'Industrial',
        'Agriculture',
      ];
      _selectedProjectTypes = p.projectType
          .split(',')
          .map((e) => e.trim())
          .where((e) => validTypes.contains(e))
          .toList();
      if (_selectedProjectTypes.isEmpty) _selectedProjectTypes = ['Residential'];

      final validPropertyTypes = [
        'Row House',
        'Flats',
        'Plots',
        'P+C',
        'Shop',
        'Office',
        'Farming Land',
        'Row Houses',
        'Office/Shop',
        'Under Construction',
        'Ready to Move',
        'Bungalow',
        'Villa',
      ];
      _selectedPropertyTypes = p.constructionStatus.split(',').map((e) {
        String trimmed = e.trim();
        return trimmed == 'Raw House' ? 'Row House' : trimmed;
      }).where((e) => validPropertyTypes.contains(e)).toList();
      if (_selectedPropertyTypes.isEmpty) _selectedPropertyTypes = ['Row House'];

      final validProjStatus = ['Completed', 'Ongoing', 'Upcoming'];
      if (validProjStatus.contains(p.status)) _projectStatus = p.status;
    }
  }

  Future<void> _pickImages() async {
    final List<File> images = await ImagePickerHelper.pickMultipleImages(
      context: context,
      title: 'Upload Project Images',
      subtitle: 'Take a photo with camera or select from storage',
    );
    if (images.isNotEmpty) {
      setState(
        () => _selectedImages.addAll(images),
      );
    }
  }

  Future<void> _pickVideo() async {
    final XFile? video = await _picker.pickVideo(source: ImageSource.gallery);
    if (video != null) setState(() => _selectedVideo = File(video.path));
  }

  Future<void> _pickBrochure() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (result != null) {
      setState(() => _selectedBrochure = File(result.files.single.path!));
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _devCtrl.dispose();
    _landOwnerCtrl.dispose();
    _descCtrl.dispose();
    _reraCtrl.dispose();
    _tncpCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _mapLinkCtrl.dispose();
    _marketValueCtrl.dispose();
    _budgetMinCtrl.dispose();
    _budgetMaxCtrl.dispose();
    _rateCtrl.dispose();
    _buildAreaCtrl.dispose();
    _totalPlotsCtrl.dispose();
    _amenitiesCtrl.dispose();
    _specialtiesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primaryBlue = Theme.of(context).primaryColor;
    final cardColor = Theme.of(context).cardColor;
    final isEditing = widget.existingProject != null;
    final textColor = Theme.of(context).textTheme.bodyLarge?.color;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).cardColor,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: textColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          isEditing ? 'UPDATE PROJECT' : 'ADD PROJECT',
          style: GoogleFonts.montserrat(
            color: textColor,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(40),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Basic Info',
                        style: GoogleFonts.montserrat(
                          color: primaryBlue,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(height: 2, color: primaryBlue),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Media & Config',
                        style: GoogleFonts.montserrat(
                          color: _currentStep == 1 ? primaryBlue : Colors.grey,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        height: 2,
                        color: _currentStep == 1
                            ? primaryBlue
                            : Colors.grey[300],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            border: Border(
              top: BorderSide(color: AppColors.getBorderColor(context)),
            ),
          ),
          child: Consumer<AdminProjectProvider>(
            builder: (context, provider, child) {
              return Row(
                children: [
                  if (_currentStep == 1)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(() => _currentStep = 0),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: AppColors.getBorderColor(context),
                          ),
                          foregroundColor: textColor,
                        ),
                        child: const Text('Back'),
                      ),
                    )
                  else
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(foregroundColor: textColor),
                        child: const Text('Cancel'),
                      ),
                    ),
                  const SizedBox(width: 16),

                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: provider.isSaving
                          ? null
                          : () async {
                              if (_currentStep == 0) {
                                if (_formKey.currentState!.validate()) {
                                  setState(() => _currentStep = 1);
                                }
                              } else {
                                if (!_formKey.currentState!.validate()) return;

                                if (_nameCtrl.text.isEmpty ||
                                    _devCtrl.text.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Please fill required fields.',
                                      ),
                                    ),
                                  );
                                  return;
                                }

                                bool success;
                                if (isEditing) {
                                  // UPDATE EXISTING PROJECT
                                  success = await provider.modifyProject(
                                    id: widget.existingProject!.id.toString(),
                                    projectName: _nameCtrl.text,
                                    developerName: _devCtrl.text,
                                    landOwnerName: _landOwnerCtrl.text,
                                    city: _cityCtrl.text,
                                    fullAddress: _addressCtrl.text,
                                    projectType: _selectedProjectTypes.join(', '),
                                    constructionStatus: _selectedPropertyTypes.join(', '),
                                    marketValue: _marketValueCtrl.text,
                                    totalPlots: _totalPlotsCtrl.text,
                                    buildArea: _buildAreaCtrl.text,
                                    reraNumber: _reraCtrl.text,
                                    tncpNumber: _tncpCtrl.text,
                                    location: _mapLinkCtrl.text,
                                    ratePerSqft: _rateCtrl.text,
                                    budgetRange: '${_budgetMinCtrl.text} - ${_budgetMaxCtrl.text}',
                                    description: _descCtrl.text,
                                    amenities: _amenitiesCtrl.text,
                                    specialties: _specialtiesCtrl.text,
                                    status: _projectStatus,
                                    projectImages: _selectedImages.isNotEmpty
                                        ? _selectedImages
                                        : null,
                                    videoFile: _selectedVideo,
                                    brochureFile: _selectedBrochure,
                                  );
                                } else {
                                  // CREATE NEW PROJECT
                                  success = await provider.createProject(
                                    projectName: _nameCtrl.text,
                                    developerName: _devCtrl.text,
                                    landOwnerName: _landOwnerCtrl.text,
                                    city: _cityCtrl.text,
                                    fullAddress: _addressCtrl.text,
                                    projectType: _selectedProjectTypes.join(', '),
                                    constructionStatus: _selectedPropertyTypes.join(', '),
                                    marketValue: _marketValueCtrl.text,
                                    totalPlots: _totalPlotsCtrl.text,
                                    buildArea: _buildAreaCtrl.text,
                                    reraNumber: _reraCtrl.text,
                                    tncpNumber: _tncpCtrl.text,
                                    location: _mapLinkCtrl.text,
                                    ratePerSqft: _rateCtrl.text,
                                    budgetRange: '${_budgetMinCtrl.text} - ${_budgetMaxCtrl.text}',
                                    description: _descCtrl.text,
                                    amenities: _amenitiesCtrl.text,
                                    specialties: _specialtiesCtrl.text,
                                    projectImages: _selectedImages,
                                    videoFile: _selectedVideo,
                                    brochureFile: _selectedBrochure,
                                  );
                                }

                                if (success && mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        isEditing
                                            ? 'Project Updated Successfully!'
                                            : 'Project Created Successfully!',
                                      ),
                                    ),
                                  );
                                  Navigator.pop(
                                    context,
                                  ); // Pop back to list or details
                                } else if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Failed to save project. Check your connection.',
                                      ),
                                    ),
                                  );
                                }
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: provider.isSaving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              _currentStep == 0
                                  ? 'Next Step →'
                                  : (isEditing
                                        ? 'Save Changes ✓'
                                        : 'Publish Project ✓'),
                              style: GoogleFonts.montserrat(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: _currentStep == 0
              ? _buildStep1(primaryBlue, cardColor)
              : _buildStep2(primaryBlue, cardColor, isEditing),
        ),
      ),
    );
  }

  // --- STEP 1: Basic Info & Location ---
  Widget _buildStep1(Color primaryBlue, Color cardColor) {
    final secondaryTextColor = Theme.of(context).textTheme.bodySmall?.color;

    return Column(
      children: [
        _buildCard(cardColor, primaryBlue, 'BASIC DETAILS', Icons.business, [
          _buildTextField(
            'PROJECT NAME',
            _nameCtrl,
            validator: (v) => Validators.validateRequired(v, 'PROJECT NAME'),
          ),
          const SizedBox(height: 16),
          _buildTextField(
            'DEVELOPER NAME',
            _devCtrl,
            validator: (v) => Validators.validateRequired(v, 'DEVELOPER NAME'),
          ),
          const SizedBox(height: 16),
          _buildTextField('LAND OWNER NAME', _landOwnerCtrl),
          const SizedBox(height: 16),
          _buildTextField(
            'DESCRIPTION',
            _descCtrl,
            maxLines: 3,
            validator: (v) => Validators.validateRequired(v, 'DESCRIPTION'),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: MultiSelectDropdown(
                  label: 'PROJECT TYPE',
                  selectedValues: _selectedProjectTypes,
                  allItems: const ['Residential', 'Commercial', 'Industrial', 'Agriculture'],
                  onChanged: (val) {
                    setState(() => _selectedProjectTypes = val);
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: MultiSelectDropdown(
                  label: 'PROPERTY TYPE',
                  selectedValues: _selectedPropertyTypes,
                  allItems: const [
                    'Row House',
                    'Flats',
                    'Plots',
                    'P+C',
                    'Shop',
                    'Office',
                    'Farming Land',
                    'Bungalow',
                    'Villa',
                  ],
                  onChanged: (val) {
                    setState(() => _selectedPropertyTypes = val);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildDropdown(
            'PROJECT STATUS',
            _projectStatus,
            ['Completed', 'Ongoing', 'Upcoming'],
            (val) {
              if (val != null) setState(() => _projectStatus = val);
            },
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    'RERA APPROVED',
                    style: GoogleFonts.montserrat(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: secondaryTextColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Switch(
                    value: _reraApproved,
                    activeTrackColor: primaryBlue.withOpacity(0.5),
                    activeThumbColor: primaryBlue,
                    onChanged: (v) => setState(() => _reraApproved = v),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    'TNCP APPROVED',
                    style: GoogleFonts.montserrat(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: secondaryTextColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Switch(
                    value: _tncpApproved,
                    activeTrackColor: primaryBlue.withOpacity(0.5),
                    activeThumbColor: primaryBlue,
                    onChanged: (v) => setState(() => _tncpApproved = v),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_reraApproved) _buildTextField('RERA NO.', _reraCtrl),
          if (_reraApproved && _tncpApproved) const SizedBox(height: 16),
          if (_tncpApproved) _buildTextField('TNCP NO.', _tncpCtrl),
        ]),
        const SizedBox(height: 24),
        _buildCard(cardColor, primaryBlue, 'LOCATION', Icons.location_on, [
          _buildTextField(
            'FULL ADDRESS',
            _addressCtrl,
            maxLines: 2,
            validator: (v) => Validators.validateRequired(v, 'FULL ADDRESS'),
          ),
          const SizedBox(height: 16),
          _buildTextField(
            'CITY',
            _cityCtrl,
            validator: (v) => Validators.validateRequired(v, 'CITY'),
          ),
          const SizedBox(height: 16),
          _buildTextField('GOOGLE MAPS LINK', _mapLinkCtrl),
        ]),
      ],
    );
  }

  // --- STEP 2: Media, Config & Pricing ---
  Widget _buildStep2(Color primaryBlue, Color cardColor, bool isEditing) {
    return Column(
      children: [
        _buildCard(
          cardColor,
          primaryBlue,
          'CONFIGURATION & PRICING',
          Icons.tune,
          [
            Row(
              children: [
                Expanded(
                  child: _buildTextField(
                    'TOTAL UNITS/PLOTS',
                    _totalPlotsCtrl,
                    isNumber: true,
                    validator: (v) =>
                        Validators.validateInteger(v, 'Total Units/Plots'),
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildTextField(
                    'BUILD UP AREA/ sq.feet',
                    _buildAreaCtrl,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildTextField(
              'PRICE/SQFT',
              _rateCtrl,
              isNumber: true,
              validator: (v) => Validators.validateInteger(v, 'PRICE/SQFT'),
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            ),
            const SizedBox(height: 16),
            Text(
              'BUDGET RANGE',
              style: GoogleFonts.montserrat(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _budgetMinCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: 'Min Value',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                      isDense: true,
                    ),
                    onChanged: (val) {
                      final min = double.tryParse(val) ?? 1000000;
                      setState(() {
                        _budgetRange = RangeValues(
                          min.clamp(1000000, _budgetRange.end),
                          _budgetRange.end,
                        );
                      });
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _budgetMaxCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: 'Max Value',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                      isDense: true,
                    ),
                    onChanged: (val) {
                      final max = double.tryParse(val) ?? 100000000;
                      setState(() {
                        _budgetRange = RangeValues(
                          _budgetRange.start,
                          max.clamp(_budgetRange.start, 100000000),
                        );
                      });
                    },
                  ),
                ),
              ],
            ),
            RangeSlider(
              values: _budgetRange,
              min: 1000000,
              max: 100000000,
              divisions: 990,
              labels: RangeLabels(
                _budgetRange.start.toInt().toString(),
                _budgetRange.end.toInt().toString(),
              ),
              onChanged: (RangeValues values) {
                setState(() {
                  _budgetRange = values;
                  _budgetMinCtrl.text = values.start.toInt().toString();
                  _budgetMaxCtrl.text = values.end.toInt().toString();
                });
              },
            ),
            const SizedBox(height: 16),
            _buildTextField('AMENITIES (COMMA SEPARATED)', _amenitiesCtrl),
            const SizedBox(height: 16),
            _buildTextField('SPECIALTIES (COMMA SEPARATED)', _specialtiesCtrl),
          ],
        ),
        const SizedBox(height: 24),

        _buildCard(cardColor, primaryBlue, 'MEDIA UPLOADS', Icons.cloud_upload, [
          if (isEditing)
            Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: Text(
                'Note: Uploading new media will add to or replace existing files depending on backend logic.',
                style: GoogleFonts.montserrat(
                  fontSize: 10,
                  color: Colors.orange,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          GestureDetector(
            onTap: _pickImages,
            child: DottedBorder(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: primaryBlue.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Icon(Icons.image, color: primaryBlue),
                    const SizedBox(height: 8),
                    Text(
                      'Select Gallery Images',
                      style: GoogleFonts.montserrat(
                        color: primaryBlue,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_selectedImages.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Wrap(
                spacing: 8,
                children: _selectedImages
                    .map(
                      (img) => Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.file(
                              img,
                              width: 60,
                              height: 60,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            right: 0,
                            child: GestureDetector(
                              onTap: () =>
                                  setState(() => _selectedImages.remove(img)),
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: const BoxDecoration(
                                  color: Colors.white70,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.cancel,
                                  color: Colors.red,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                    .toList(),
              ),
            ),
          const SizedBox(height: 20),

          _buildMediaListTile(
            context,
            onTap: _pickVideo,
            icon: Icons.videocam,
            iconColor: _selectedVideo != null ? Colors.green : Colors.grey,
            title: _selectedVideo != null
                ? 'New Video Selected'
                : (isEditing && widget.existingProject!.videoUrl.isNotEmpty
                      ? 'Replace Existing Video'
                      : 'Select Preview Video'),
            onClear: _selectedVideo != null
                ? () => setState(() => _selectedVideo = null)
                : null,
          ),
          const SizedBox(height: 12),

          _buildMediaListTile(
            context,
            onTap: _pickBrochure,
            icon: Icons.picture_as_pdf,
            iconColor: _selectedBrochure != null
                ? Colors.redAccent
                : Colors.grey,
            title: _selectedBrochure != null
                ? 'New Brochure Selected'
                : (isEditing && widget.existingProject!.brochureUrl.isNotEmpty
                      ? 'Replace Existing Brochure'
                      : 'Select Brochure PDF'),
            onClear: _selectedBrochure != null
                ? () => setState(() => _selectedBrochure = null)
                : null,
          ),
        ]),
      ],
    );
  }

  Widget _buildMediaListTile(
    BuildContext context, {
    required VoidCallback onTap,
    required IconData icon,
    required Color iconColor,
    required String title,
    VoidCallback? onClear,
  }) {
    return ListTile(
      onTap: onTap,
      tileColor: Theme.of(context).dividerColor.withOpacity(0.05),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: AppColors.getBorderColor(context)),
      ),
      leading: Icon(icon, color: iconColor),
      title: Text(
        title,
        style: GoogleFonts.montserrat(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Theme.of(context).textTheme.bodyLarge?.color,
        ),
      ),
      trailing: onClear != null
          ? IconButton(
              icon: const Icon(Icons.clear, color: Colors.red),
              onPressed: onClear,
            )
          : null,
    );
  }

  // --- UI Helpers ---
  Widget _buildCard(
    Color cardColor,
    Color primaryBlue,
    String title,
    IconData icon,
    List<Widget> children,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.getBorderColor(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: primaryBlue, size: 20),
              const SizedBox(width: 8),
              Text(
                title,
                style: GoogleFonts.montserrat(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).textTheme.bodyLarge?.color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ...children,
        ],
      ),
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller, {
    bool isNumber = false,
    int maxLines = 1,
    String? Function(String?)? validator,
    List<TextInputFormatter>? inputFormatters,
  }) {
    final secondaryTextColor = Theme.of(context).textTheme.bodySmall?.color;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.montserrat(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: secondaryTextColor,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          validator: validator,
          inputFormatters: inputFormatters,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          style: GoogleFonts.montserrat(
            fontSize: 13,
            color: Theme.of(context).textTheme.bodyLarge?.color,
          ),
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            filled: true,
            fillColor: Theme.of(context).dividerColor.withOpacity(0.05),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: AppColors.getBorderColor(context)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: AppColors.getBorderColor(context)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Theme.of(context).primaryColor),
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
    final secondaryTextColor = Theme.of(context).textTheme.bodySmall?.color;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.montserrat(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: secondaryTextColor,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Theme.of(context).dividerColor.withOpacity(0.05),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.getBorderColor(context)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              dropdownColor: Theme.of(context).cardColor,
              icon: const Icon(Icons.keyboard_arrow_down, color: Colors.grey),
              style: GoogleFonts.montserrat(
                fontSize: 13,
                color: Theme.of(context).textTheme.bodyLarge?.color,
              ),
              items: items.map((String item) {
                return DropdownMenuItem<String>(value: item, child: Text(item));
              }).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}
