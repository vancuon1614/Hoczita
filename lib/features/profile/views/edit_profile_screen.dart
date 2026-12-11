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
      appBar: AppBar(
        title: Text(
          'Cập nhật thông tin',
          style: GoogleFonts.baloo2(fontWeight: FontWeight.bold, color: AppColors.textPrimary),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildTextField(_fullNameController, 'Họ tên', 'Nhập họ và tên'),
                      SizedBox(height: 16),
                      _buildTextField(_emailController, 'Email', 'Nhập email address', keyboardType: TextInputType.emailAddress, readOnly: true),
                      SizedBox(height: 16),
                      _buildTextField(_phoneController, 'Phone', 'Nhập số điện thoại', keyboardType: TextInputType.phone),
                      SizedBox(height: 16),
                      _buildTextField(_genderController, 'Gender (Giới tính)', 'NAM / NỮ'),
                      SizedBox(height: 16),
                      _buildTextField(
                        _dobController,
                        'Date Of Birth (Ngày sinh)',
                        'Chọn ngày sinh',
                        onTap: () => _selectDate(context, _dobController),
                        suffixIcon: IconButton(
                          icon: Icon(Icons.calendar_month_rounded, color: AppColors.primary),
                          onPressed: () => _selectDate(context, _dobController),
                        ),
                      ),
                      SizedBox(height: 16),
                      _buildTextField(
                        _pobController, 
                        'Place Of Origin (Quê quán)', 
                        'Chọn Quê quán',
                        readOnly: true,
                        onTap: () {
                          _showSelectionBottomSheet(
                            title: 'Chọn Quê quán',
                            items: _provinceList,
                            onSelected: (item) {
                              setState(() {
                                _pobController.text = item['title'].toString();
                              });
                            },
                          );
                        },
                        suffixIcon: Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textSecondary),
                      ),
                      SizedBox(height: 16),
                      
                      const Divider(height: 32),
                      Text(
                        'Địa chỉ cư trú',
                        style: GoogleFonts.baloo2(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 14),
                      ),
                      SizedBox(height: 12),
                      _buildTextField(_addressController, 'Số nhà, tên đường (Địa chỉ chi tiết)', 'Nhập số nhà, tên đường'),
                      SizedBox(height: 16),
                      _buildTextField(
                        _districtController, 
                        'Phường / Xã (Ward)', 
                        _selectedProvinceId == null ? 'Vui lòng chọn Tỉnh / Thành trước' : 'Chọn Phường / Xã',
                        readOnly: true,
                        onTap: _selectedProvinceId == null
                            ? null
                            : () {
                                _showSelectionBottomSheet(
                                  title: 'Chọn Phường / Xã',
                                  items: _districtList,
                                  onSelected: (item) {
                                    setState(() {
                                      _districtController.text = item['title'].toString();
                                    });
                                  },
                                );
                              },
                        suffixIcon: Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textSecondary),
                      ),
                      SizedBox(height: 16),
                      _buildTextField(
                        _provinceController, 
                        'Tỉnh / Thành phố (Province)', 
                        'Chọn Tỉnh / Thành phố',
                        readOnly: true,
                        onTap: () {
                          _showSelectionBottomSheet(
                            title: 'Chọn Tỉnh / Thành phố',
                            items: _provinceList,
                            onSelected: (item) async {
                              setState(() {
                                _provinceController.text = item['title'].toString();
                                _selectedProvinceId = item['id'].toString();
                                _districtController.clear();
                                _districtList = [];
                              });
                              await _loadDistricts(item['id'].toString());
                            },
                          );
                        },
                        suffixIcon: Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textSecondary),
                      ),
                      
                      SizedBox(height: 32),
                      SizedBox(
                        height: 50,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: _saveProfileData,
                          child: Text(
                            'Lưu thay đổi',
                            style: GoogleFonts.baloo2(fontSize: 14, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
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
    TextInputType keyboardType = TextInputType.text,
    bool readOnly = false,
    bool isRequired = false,
    VoidCallback? onTap,
    Widget? suffixIcon,
  }) {
    final bool isFieldReadOnly = readOnly || onTap != null;
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      readOnly: isFieldReadOnly,
      onTap: onTap,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        filled: isFieldReadOnly,
        fillColor: isFieldReadOnly ? Colors.grey.shade100 : null,
        suffixIcon: suffixIcon,
      ),
      validator: (value) {
        if (isRequired && (value == null || value.trim().isEmpty)) {
          return 'Trường này không được để trống';
        }
        return null;
      },
    );
  }
}
