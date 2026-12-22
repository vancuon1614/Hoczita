import '../../../core/widgets/app_heading.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/vietnam_location_service.dart';
import '../../../core/services/supabase_service.dart';
import '../../auth/providers/auth_provider.dart';
import 'package:google_fonts/google_fonts.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _genderController = TextEditingController();
  final _dobController = TextEditingController();
  final _pobController = TextEditingController();
  final _addressController = TextEditingController();
  final _streetController = TextEditingController();
  final _wardController = TextEditingController();
  final _districtController = TextEditingController();
  final _provinceController = TextEditingController();

  bool _isLoading = true;

  // Geography API variables
  List<Map<String, dynamic>> _provinceList = [];
  List<Map<String, dynamic>> _districtList = [];
  String? _selectedProvinceId;

  @override
  void initState() {
    super.initState();
    _loadProfileData();
    _loadProvinces();
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _genderController.dispose();
    _dobController.dispose();
    _pobController.dispose();
    _addressController.dispose();
    _streetController.dispose();
    _wardController.dispose();
    _districtController.dispose();
    _provinceController.dispose();
    super.dispose();
  }

  Future<void> _loadProfileData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final email = ref.read(authProvider).email?.trim().toLowerCase() ?? '';

      // Đồng bộ từ Supabase nếu có kết nối
      try {
        final profile = await SupabaseService.instance.getProfile();
        if (profile != null && email.isNotEmpty) {
          await prefs.setString('profile_fullName_$email', profile['username']?.toString() ?? '');
          await prefs.setString('profile_gender_$email', profile['gender']?.toString() ?? '');
          await prefs.setString('profile_dob_$email', profile['dob']?.toString() ?? '');
          await prefs.setString('profile_pob_$email', profile['pob']?.toString() ?? '');
          await prefs.setString('profile_address_$email', profile['address']?.toString() ?? '');
          await prefs.setString('profile_district_$email', profile['district']?.toString() ?? '');
          await prefs.setString('profile_province_$email', profile['province']?.toString() ?? '');
          if (profile['phone'] != null) {
            await prefs.setString('profile_phone_$email', profile['phone'].toString());
          }
        }
      } catch (e) {
        debugPrint('Failed to sync profile from Supabase: $e');
      }

      final defaultUsername = ref.read(authProvider).username ?? '';

      setState(() {
        _fullNameController.text = prefs.getString('profile_fullName_$email') 
            ?? prefs.getString('profile_fullName') 
            ?? defaultUsername;
            
        _emailController.text = email.isNotEmpty ? email : (prefs.getString('profile_email') ?? '');
        
        _phoneController.text = prefs.getString('profile_phone_$email') 
            ?? prefs.getString('profile_phone') 
            ?? '';
            
        _genderController.text = prefs.getString('profile_gender_$email') 
            ?? prefs.getString('profile_gender') 
            ?? '';
            
        _dobController.text = prefs.getString('profile_dob_$email') 
            ?? prefs.getString('profile_dob') 
            ?? '';
            
        _pobController.text = prefs.getString('profile_pob_$email') 
            ?? prefs.getString('profile_pob') 
            ?? '';
            
        final String savedAddress = prefs.getString('profile_address_$email') ?? prefs.getString('profile_address') ?? '';
        final String savedStreet = prefs.getString('profile_street_$email') ?? prefs.getString('profile_street') ?? '';
        final String savedWard = prefs.getString('profile_ward_$email') ?? prefs.getString('profile_ward') ?? '';
        
        List<String> addrParts = [];
        if (savedAddress.isNotEmpty) addrParts.add(savedAddress);
        if (savedStreet.isNotEmpty && !savedAddress.contains(savedStreet)) addrParts.add(savedStreet);
        if (savedWard.isNotEmpty && !savedAddress.contains(savedWard)) addrParts.add(savedWard);
        
        _addressController.text = addrParts.join(', ');
        _streetController.text = '';
        _wardController.text = '';
            
        _districtController.text = prefs.getString('profile_district_$email') 
            ?? prefs.getString('profile_district') 
            ?? '';
            
        _provinceController.text = prefs.getString('profile_province_$email') 
            ?? prefs.getString('profile_province') 
            ?? '';
        
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading profile data: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadProvinces() async {
    try {
      final list = await VietnamLocationService.instance.getProvinces();
      setState(() {
        _provinceList = list;
      });
      
      // Khôi phục lại ID của tỉnh hiện tại để lấy tiếp quận/huyện
      final currentProvince = _provinceController.text.trim();
      if (currentProvince.isNotEmpty) {
        final match = _provinceList.firstWhere(
          (p) => p['title'].toString().toLowerCase() == currentProvince.toLowerCase(),
          orElse: () => <String, dynamic>{},
        );
        if (match.isNotEmpty) {
          _selectedProvinceId = match['id'].toString();
          await _loadDistricts(match['id'].toString());
        }
      }
    } catch (e) {
      debugPrint('Error loading provinces: $e');
    }
  }

  Future<void> _loadDistricts(String provinceId) async {
    try {
      final list = await VietnamLocationService.instance.getAdministratives(provinceId: provinceId);
      setState(() {
        _districtList = list;
      });
    } catch (e) {
      debugPrint('Error loading districts: $e');
    }
  }



  void _showSelectionBottomSheet({
    required String title,
    required List<Map<String, dynamic>> items,
    required Function(Map<String, dynamic>) onSelected,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        List<Map<String, dynamic>> filteredItems = List.from(items);
        return StatefulBuilder(
          builder: (context, setModalState) {
            return DraggableScrollableSheet(
              initialChildSize: 0.7,
              minChildSize: 0.5,
              maxChildSize: 0.9,
              expand: false,
              builder: (context, scrollController) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                  child: Column(
                    children: [
                      Container(
                        width: 40,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      SizedBox(height: 16),
                      Text(
                        title,
                        style: GoogleFonts.baloo2(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      SizedBox(height: 16),
                      TextField(
                        decoration: InputDecoration(
                          hintText: 'Tìm kiếm...',
                          prefixIcon: Icon(Icons.search_rounded, color: AppColors.textSecondary),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.grey.shade300),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.grey.shade300),
                          ),
                        ),
                        onChanged: (query) {
                          setModalState(() {
                            filteredItems = items.where((item) {
                              final titleText = item['title'].toString().toLowerCase();
                              return titleText.contains(query.toLowerCase());
                            }).toList();
                          });
                        },
                      ),
                      SizedBox(height: 16),
                      Expanded(
                        child: filteredItems.isEmpty
                            ? Center(
                                child: Text('Không tìm thấy kết quả nào'),
                              )
                            : ListView.builder(
                                controller: scrollController,
                                itemCount: filteredItems.length,
                                itemBuilder: (context, index) {
                                  final item = filteredItems[index];
                                  return ListTile(
                                    title: Text(
                                      item['title'].toString(),
                                      style: GoogleFonts.baloo2(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    onTap: () {
                                      onSelected(item);
                                      Navigator.pop(context);
                                    },
                                    trailing: Icon(
                                      Icons.arrow_forward_ios_rounded,
                                      size: 14,
                                      color: AppColors.textSecondary,
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _saveProfileData() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });
      
      try {
        final prefs = await SharedPreferences.getInstance();
        final email = ref.read(authProvider).email?.trim().toLowerCase() ?? '';
        // 1. Save to local cache (SharedPreferences)
        // User-scoped keys
        await prefs.setString('profile_fullName_$email', _fullNameController.text.trim());
        await prefs.setString('profile_phone_$email', _phoneController.text.trim());
        await prefs.setString('profile_gender_$email', _genderController.text.trim());
        await prefs.setString('profile_dob_$email', _dobController.text.trim());
        await prefs.setString('profile_pob_$email', _pobController.text.trim());
        await prefs.setString('profile_address_$email', _addressController.text.trim());
        await prefs.setString('profile_street_$email', '');
        await prefs.setString('profile_ward_$email', '');
        await prefs.setString('profile_district_$email', _districtController.text.trim());
        await prefs.setString('profile_province_$email', _provinceController.text.trim());
        
        // Cache name for ProfileTab to update instantly
        await prefs.setString('cached_user_name_$email', _fullNameController.text.trim());
        
        // 2. Sync to Supabase profiles table
        final supabaseService = SupabaseService.instance;
        if (supabaseService.hasSession) {
          await supabaseService.updateProfile(
            fullName: _fullNameController.text.trim(),
            phone: _phoneController.text.trim(),
            gender: _genderController.text.trim(),
            dob: _dobController.text.trim(),
            pob: _pobController.text.trim(),
            address: _addressController.text.trim(),
            district: _districtController.text.trim(),
            province: _provinceController.text.trim(),
          );
        }

        // Global keys as fallback
        await prefs.setString('profile_fullName', _fullNameController.text.trim());
        await prefs.setString('profile_email', _emailController.text.trim());
        await prefs.setString('profile_phone', _phoneController.text.trim());
        await prefs.setString('profile_gender', _genderController.text.trim());
        await prefs.setString('profile_dob', _dobController.text.trim());
        await prefs.setString('profile_pob', _pobController.text.trim());
        await prefs.setString('profile_address', _addressController.text.trim());
        await prefs.setString('profile_street', '');
        await prefs.setString('profile_ward', '');
        await prefs.setString('profile_district', _districtController.text.trim());
        await prefs.setString('profile_province', _provinceController.text.trim());
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Cập nhật hồ sơ thành công! 🎉')),
          );
          Navigator.pop(context, true); // Return true to trigger refresh
        }
      } catch (e) {
        debugPrint('Error saving profile data: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Có lỗi xảy ra khi lưu thông tin: $e')),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        toolbarHeight: 64,
        leadingWidth: 64,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16, top: 10, bottom: 10),
          child: IconButton.outlined(
            tooltip: 'Quay lại',
            onPressed: () => Navigator.pop(context),
            style: IconButton.styleFrom(
              foregroundColor: AppColors.primary,
              backgroundColor: AppColors.surface,
              side: const BorderSide(color: AppColors.border),
            ),
            icon: const Icon(Icons.arrow_back_rounded, size: 21),
          ),
        ),
        title: AppHeading(
          'Cập nhật thông tin',
          style: GoogleFonts.baloo2(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                semanticsLabel: 'Đang tải hồ sơ',
              ),
            )
          : SafeArea(
              top: false,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildSection('THÔNG TIN CÁ NHÂN', [
                            _buildTextField(
                              _fullNameController,
                              'Họ tên',
                              'Nhập họ và tên',
                              icon: Icons.person_outline_rounded,
                              compact: true,
                            ),
                            _buildTextField(
                              _emailController,
                              'Email',
                              'Chưa cập nhật email',
                              icon: Icons.mail_outline_rounded,
                              compact: true,
                              keyboardType: TextInputType.emailAddress,
                              readOnly: true,
                              suffixIcon: const Icon(
                                Icons.lock_outline_rounded,
                                size: 18,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            _buildTextField(
                              _phoneController,
                              'Số điện thoại',
                              'Nhập số điện thoại',
                              icon: Icons.phone_outlined,
                              compact: true,
                              keyboardType: TextInputType.phone,
                            ),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _buildTextField(
                                    _genderController,
                                    'Giới tính',
                                    'Chọn',
                                    icon: Icons.people_outline_rounded,
                                    compact: true,
                                    readOnly: true,
                                    onTap: () => _showSelectionBottomSheet(
                                      title: 'Chọn giới tính',
                                      items: const [
                                        {'title': 'Nam'},
                                        {'title': 'Nữ'},
                                        {'title': 'Khác'},
                                      ],
                                      onSelected: (item) => setState(
                                        () => _genderController.text =
                                            item['title'].toString(),
                                      ),
                                    ),
                                    suffixIcon: const Icon(
                                      Icons.expand_more_rounded,
                                      size: 20,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _buildTextField(
                                    _dobController,
                                    'Ngày sinh',
                                    'dd/mm/yyyy',
                                    icon: Icons.cake_outlined,
                                    compact: true,
                                    centeredLabel: true,
                                    muted: true,
                                    onTap: () =>
                                        _selectDate(context, _dobController),
                                  ),
                                ),
                              ],
                            ),
                            _buildTextField(
                              _pobController,
                              'Quê quán',
                              'Chọn quê quán',
                              icon: Icons.home_outlined,
                              compact: true,
                              readOnly: true,
                              onTap: () => _showSelectionBottomSheet(
                                title: 'Chọn quê quán',
                                items: _provinceList,
                                onSelected: (item) => setState(
                                  () => _pobController.text = item['title']
                                      .toString(),
                                ),
                              ),
                              suffixIcon: const Icon(
                                Icons.expand_more_rounded,
                                size: 22,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ], fieldSpacing: 4),
                          const SizedBox(height: 20),
                          _buildSection('ĐỊA CHỈ CƯ TRÚ', [
                            _buildTextField(
                              _addressController,
                              'Địa chỉ chi tiết',
                              'Số nhà, tên đường',
                              icon: Icons.location_on_outlined,
                            ),
                            _buildTextField(
                              _districtController,
                              'Phường / Xã',
                              _selectedProvinceId == null
                                  ? 'Chọn tỉnh / thành phố trước'
                                  : 'Chọn phường / xã',
                              icon: Icons.apartment_rounded,
                              readOnly: true,
                              onTap: _selectedProvinceId == null
                                  ? null
                                  : () => _showSelectionBottomSheet(
                                      title: 'Chọn phường / xã',
                                      items: _districtList,
                                      onSelected: (item) => setState(
                                        () => _districtController.text =
                                            item['title'].toString(),
                                      ),
                                    ),
                              suffixIcon: const Icon(
                                Icons.expand_more_rounded,
                                size: 22,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            _buildTextField(
                              _provinceController,
                              'Tỉnh / Thành phố',
                              'Chọn tỉnh / thành phố',
                              icon: Icons.map_outlined,
                              readOnly: true,
                              onTap: () => _showSelectionBottomSheet(
                                title: 'Chọn tỉnh / thành phố',
                                items: _provinceList,
                                onSelected: (item) async {
                                  setState(() {
                                    _provinceController.text = item['title']
                                        .toString();
                                    _selectedProvinceId = item['id'].toString();
                                    _districtController.clear();
                                    _districtList = [];
                                  });
                                  await _loadDistricts(item['id'].toString());
                                },
                              ),
                              suffixIcon: const Icon(
                                Icons.expand_more_rounded,
                                size: 22,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ], primary: true, fieldSpacing: 10),
                          const SizedBox(height: 24),
                          Align(
                            alignment: Alignment.center,
                            child: FilledButton.icon(
                              onPressed: _saveProfileData,
                              icon: const Icon(Icons.check_rounded, size: 20),
                              label: Text(
                                'Lưu thay đổi',
                                style: GoogleFonts.baloo2(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.surface,
                                minimumSize: const Size(0, 52),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 12,
                                ),
                                shape: const StadiumBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildSection(
    String title,
    List<Widget> fields, {
    bool primary = false,
    double fieldSpacing = 8,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            title,
            style: GoogleFonts.baloo2(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: primary ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: AppColors.textPrimary.withValues(alpha: 0.03),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: fieldSpacing,
            children: fields,
          ),
        ),
      ],
    );
  }

  Future<void> _selectDate(BuildContext context, TextEditingController controller) async {
    DateTime initialDate = DateTime.now();
    final text = controller.text.trim();
    if (text.isNotEmpty) {
      try {
        if (text.contains('/')) {
          final parts = text.split('/');
          if (parts.length == 3) {
            initialDate = DateTime(
              int.parse(parts[2]),
              int.parse(parts[1]),
              int.parse(parts[0]),
            );
          }
        } else if (text.contains('-')) {
          final parts = text.split('-');
          if (parts.length == 3) {
            initialDate = DateTime(
              int.parse(parts[0]),
              int.parse(parts[1]),
              int.parse(parts[2]),
            );
          }
        }
      } catch (e) {
        debugPrint('Error parsing date: $e');
      }
    }

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: AppColors.textPrimary,
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
              ),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        controller.text = '${picked.day}/${picked.month}/${picked.year}';
      });
    }
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    String hint, {
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool readOnly = false,
    bool isRequired = false,
    bool centeredLabel = false,
    bool muted = false,
    bool compact = false,
    VoidCallback? onTap,
    Widget? suffixIcon,
  }) {
    final isFieldReadOnly = readOnly || onTap != null;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.border),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            textAlign: centeredLabel ? TextAlign.center : TextAlign.start,
            style: GoogleFonts.baloo2(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        SizedBox(height: compact ? 2 : 3),
        Semantics(
          label: label,
          child: TextFormField(
            controller: controller,
            keyboardType: keyboardType,
            readOnly: isFieldReadOnly,
            onTap: onTap,
            textAlign: centeredLabel ? TextAlign.center : TextAlign.start,
            style: GoogleFonts.baloo2(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: isFieldReadOnly && onTap == null
                  ? AppColors.textSecondary
                  : AppColors.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: GoogleFonts.baloo2(
                fontSize: 13,
                fontWeight: FontWeight.w400,
                color: AppColors.textSecondary,
              ),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 10,
                vertical: compact ? 8 : 12,
              ),
              isDense: true,
              filled: true,
              fillColor: muted || (isFieldReadOnly && onTap == null)
                  ? AppColors.background
                  : AppColors.surface,
              border: border,
              enabledBorder: border,
              focusedBorder: border.copyWith(
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.5,
                ),
              ),
              errorBorder: border.copyWith(
                borderSide: const BorderSide(color: AppColors.error),
              ),
              prefixIconConstraints: BoxConstraints(
                minWidth: 42,
                minHeight: compact ? 44 : 48,
              ),
              prefixIcon: Padding(
                padding: EdgeInsets.all(compact ? 6 : 7),
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: AppColors.primary, size: 18),
                ),
              ),
              suffixIconConstraints: BoxConstraints(
                minWidth: 28,
                minHeight: compact ? 44 : 48,
              ),
              suffixIcon: suffixIcon,
            ),
            validator: (value) {
              if (isRequired && (value == null || value.trim().isEmpty)) {
                return 'Trường này không được để trống';
              }
              return null;
            },
          ),
        ),
      ],
    );
  }
}
