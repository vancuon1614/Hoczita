import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../core/utils/avatar_utils.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_theme.dart';
import 'package:http/http.dart' as http;
import '../../../core/services/supabase_service.dart';
import '../../../core/services/api_service.dart';

import '../../../core/constants/supabase_constants.dart';
import '../../auth/providers/auth_provider.dart';
import 'edit_profile_screen.dart';
import 'crop_avatar_screen.dart';
import 'change_password_screen.dart';
import 'package:google_fonts/google_fonts.dart';

class ProfileDetailScreen extends ConsumerStatefulWidget {
  const ProfileDetailScreen({super.key});

  @override
  ConsumerState<ProfileDetailScreen> createState() => _ProfileDetailScreenState();
}

class _ProfileDetailScreenState extends ConsumerState<ProfileDetailScreen> {
  final SupabaseService _db = SupabaseService.instance;
  
  String _code = 'HZT-GUEST';
  String _fullName = 'Chưa cập nhật';
  String _email = 'Chưa cập nhật';
  String _gender = 'Chưa cập nhật';
  String _dob = 'Chưa cập nhật';
  String _pob = 'Chưa cập nhật';
  String _idCard = 'Chưa cập nhật';
  String _idCardDate = '';
  String _idCardPlace = '';
  String _address = 'Chưa cập nhật';
  String _tempAddress = 'Chưa cập nhật';
  
  String? _avatarPath;
  int _totalScore = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProfileDetails();
  }

  Future<void> _loadProfileDetails() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final email = ref.read(authProvider).email?.trim().toLowerCase() ?? '';

      // Đồng bộ từ Supabase nếu có kết nối
      try {
        final profile = await _db.getProfile();
        if (profile != null && email.isNotEmpty) {
          await prefs.setString('profile_fullName_$email', profile['username']?.toString() ?? '');
          await prefs.setString('profile_studentCode_$email', profile['student_code']?.toString() ?? '');
          await prefs.setString('profile_gender_$email', profile['gender']?.toString() ?? '');
          await prefs.setString('profile_dob_$email', profile['dob']?.toString() ?? '');
          await prefs.setString('profile_pob_$email', profile['pob']?.toString() ?? '');
          await prefs.setString('profile_idCard_$email', profile['id_number']?.toString() ?? '');
          await prefs.setString('profile_idCardDate_$email', profile['id_card_date']?.toString() ?? '');
          await prefs.setString('profile_idCardPlace_$email', profile['id_card_place']?.toString() ?? '');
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

      final score = await _db.getTotalScore();
      final defaultUsername = ref.read(authProvider).username ?? '';
      
      // Load user-scoped values first, fallback to legacy/global values, fallback to empty/defaults
      final String fullName = prefs.getString('profile_fullName_$email') 
          ?? prefs.getString('profile_fullName') 
          ?? defaultUsername;
          
      final String gender = prefs.getString('profile_gender_$email') 
          ?? prefs.getString('profile_gender') 
          ?? '';
          
      final String dob = prefs.getString('profile_dob_$email') 
          ?? prefs.getString('profile_dob') 
          ?? '';
          
      final String pob = prefs.getString('profile_pob_$email') 
          ?? prefs.getString('profile_pob') 
          ?? '';
          
      final String idCard = prefs.getString('profile_idCard_$email') 
          ?? prefs.getString('profile_idCard') 
          ?? '';
          
      final String idCardDate = prefs.getString('profile_idCardDate_$email') 
          ?? prefs.getString('profile_idCardDate') 
          ?? '';
          
      final String idCardPlace = prefs.getString('profile_idCardPlace_$email') 
          ?? prefs.getString('profile_idCardPlace') 
          ?? '';
          
      final String studentCode = prefs.getString('profile_studentCode_$email') 
          ?? prefs.getString('profile_studentCode') 
          ?? '';
          
      String? avatarPath;
      if (email.isNotEmpty) {
        avatarPath = prefs.getString('cached_user_avatar_$email');
      }
      
      // Fallback: lấy avatar_url từ Supabase profiles nếu local chưa có
      if (avatarPath == null || avatarPath.isEmpty) {
        try {
          final supabaseService = SupabaseService.instance;
          if (supabaseService.hasSession) {
            final userId = supabaseService.client.auth.currentUser?.id;
            if (userId != null) {
              final row = await supabaseService.client
                  .from(SupabaseConstants.tableProfiles)
                  .select('avatar_url')
                  .eq('id', userId)
                  .maybeSingle();
              final url = row?['avatar_url']?.toString();
              if (url != null && url.isNotEmpty) {
                avatarPath = url;
                // Cache lại vào SharedPreferences cho lần sau
                if (email.isNotEmpty) {
                  await prefs.setString('profile_avatar_path_$email', url);
                }
              }
            }
          }
        } catch (e) {
          debugPrint('Error fetching avatar from Supabase: $e');
        }
      }
      
      final String street = prefs.getString('profile_street_$email') ?? prefs.getString('profile_street') ?? '';
      final String ward = prefs.getString('profile_ward_$email') ?? prefs.getString('profile_ward') ?? '';
      final String district = prefs.getString('profile_district_$email') ?? prefs.getString('profile_district') ?? '';
      final String province = prefs.getString('profile_province_$email') ?? prefs.getString('profile_province') ?? '';
      final String numHouse = prefs.getString('profile_address_$email') ?? prefs.getString('profile_address') ?? '';
      
      List<String> addressParts = [];
      if (numHouse.isNotEmpty) addressParts.add(numHouse);
      if (street.isNotEmpty && !numHouse.contains(street)) addressParts.add(street);
      if (ward.isNotEmpty) addressParts.add(ward);
      if (district.isNotEmpty) addressParts.add(district);
      if (province.isNotEmpty) addressParts.add(province);
      
      String formattedAddr = addressParts.isNotEmpty ? addressParts.join(', ') : '';

      String code = studentCode;
      if (code.isEmpty) {
        code = 'HZT-GUEST';
        final supabaseService = SupabaseService.instance;
        if (supabaseService.hasSession) {
          final userId = supabaseService.client.auth.currentUser?.id;
          if (userId != null && userId.length >= 6) {
            code = 'HZT-${userId.substring(0, 6).toUpperCase()}';
          }
        }
      }

      setState(() {
        _email = email.isNotEmpty ? email : 'guest@hoczita.edu.vn';
        _fullName = fullName.isNotEmpty ? fullName : 'Chưa cập nhật';
        _gender = gender.isNotEmpty ? gender : 'Chưa cập nhật';
        _dob = dob.isNotEmpty ? dob : 'Chưa cập nhật';
        _pob = pob.isNotEmpty ? pob : 'Chưa cập nhật';
        _idCard = idCard.isNotEmpty ? idCard : 'Chưa cập nhật';
        _idCardDate = idCardDate;
        _idCardPlace = idCardPlace;
        _address = formattedAddr.isNotEmpty ? formattedAddr : 'Chưa cập nhật';
        _tempAddress = formattedAddr.isNotEmpty ? formattedAddr : 'Chưa cập nhật';
        _totalScore = score;
        _avatarPath = avatarPath;
        _code = code;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading profile details: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _navigateToEditProfile() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const EditProfileScreen()),
    );
    if (result == true) {
      setState(() {
        _isLoading = true;
      });
      _loadProfileDetails();
    }
  }

  void _navigateToChangePassword() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ChangePasswordScreen()),
    );
  }

  Future<void> _selectAndCropAvatar() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.camera_alt_rounded, color: AppColors.primary),
                title: Text('Chụp ảnh mới', style: GoogleFonts.baloo2(fontWeight: FontWeight.bold)),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: Icon(Icons.photo_library_rounded, color: AppColors.primary),
                title: Text('Chọn từ thư viện', style: GoogleFonts.baloo2(fontWeight: FontWeight.bold)),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(source: source);
      if (pickedFile == null) return;

      if (mounted) {
        final String? croppedPath = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CropAvatarScreen(imagePath: pickedFile.path),
          ),
        );

        if (croppedPath != null) {
          setState(() {
            _isLoading = true;
          });

          // 1. Chuyển ảnh thành chuỗi Base64
          String finalPath = croppedPath;
          
          try {
            String base64Image = '';
            
            if (croppedPath.startsWith('data:image/')) {
              // Dùng nguyên chuỗi từ web cropper
              base64Image = croppedPath;
            } else if (croppedPath.startsWith('blob:')) {
              final response = await http.get(Uri.parse(croppedPath));
              final contentType = response.headers['content-type'] ?? 'image/jpeg';
              base64Image = 'data:$contentType;base64,${base64Encode(response.bodyBytes)}';
            } else {
              final bytes = await File(croppedPath).readAsBytes();
              final isPng = croppedPath.toLowerCase().endsWith('.png');
              base64Image = 'data:image/${isPng ? 'png' : 'jpeg'};base64,${base64Encode(bytes)}';
            }
            
            debugPrint('Base64 Payload Size: ${(base64Image.length / 1024).toStringAsFixed(2)} KB');
            
            // 2. Mặc định dùng base64 để lưu vào Supabase và Local Cache
            finalPath = base64Image;

            // Đồng bộ phụ NKS nếu có token
            if (ApiService.instance.hasToken) {
              try {
                await ApiService.instance.updateAvatar(base64Image: base64Image);
                final nksAvatar = ApiService.instance.cachedUserInfo?['avatar'];
                if (nksAvatar != null && nksAvatar.toString().isNotEmpty) {
                  finalPath = nksAvatar.toString();
                }
              } catch (nksErr) {
                debugPrint('Lỗi phụ khi đồng bộ avatar NKS: $nksErr');
              }
            }
          } catch (ne) {
            debugPrint('Lỗi xử lý Base64 avatar: $ne');
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi cập nhật ảnh: $ne')));
            }
          }

          // 3. Save locally to SharedPreferences (email-scoped only)
          final prefs = await SharedPreferences.getInstance();
          final email = ref.read(authProvider).email?.trim().toLowerCase();
          if (email != null && email.isNotEmpty) {
            // Update the single source of truth for avatar in cache
            await prefs.setString('cached_user_avatar_$email', finalPath);
          }

          // 4. Tự động đồng bộ link ảnh đại diện lên Supabase profiles
          try {
            final supabase = SupabaseService.instance;
            if (supabase.hasSession) {
              final uid = supabase.client.auth.currentUser?.id;
              if (uid != null && finalPath.isNotEmpty) {
                await supabase.client
                    .from(SupabaseConstants.tableProfiles)
                    .update({
                      'avatar_url': finalPath,
                      'updated_at': DateTime.now().toIso8601String(),
                    })
                    .eq('id', uid);
                debugPrint('ProfileDetailScreen: Đã lưu avatar lên Supabase: $finalPath');
              }
            }
          } catch (e) {
            debugPrint('ProfileDetailScreen: Lỗi lưu avatar lên Supabase: $e');
          }

          setState(() {
            _avatarPath = finalPath;
            _isLoading = false;
          });

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Cập nhật ảnh đại diện thành công! 🎉')),
            );
          }
        }
      }
    } catch (e) {
      debugPrint('Error updating avatar: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể cập nhật ảnh đại diện: $e')),
        );
      }
    }
  }



  @override
  Widget build(BuildContext context) {
    ref.listen(authProvider, (previous, next) {
      if (previous?.email != next.email) {
        setState(() { _isLoading = true; });
        _loadProfileDetails();
      }
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.edit_square, color: AppColors.textPrimary),
            onPressed: _navigateToEditProfile,
            tooltip: 'Chỉnh sửa hồ sơ',
          ),
        ],
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : SafeArea(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    SizedBox(height: 10),
                    
                    // Avatar stack section
                    Center(
                      child: GestureDetector(
                        onTap: _selectAndCropAvatar,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.primary, width: 2.5),
                              ),
                              child: CircleAvatar(
                                radius: 54,
                                backgroundColor: AppColors.primaryLight,
                                backgroundImage: _avatarPath != null && _avatarPath!.isNotEmpty
                                    ? resolveAvatarImage(_avatarPath!)
                                    : null,
                                child: _avatarPath != null && _avatarPath!.isNotEmpty
                                    ? null
                                    : Icon(
                                        Icons.person_rounded,
                                        size: 72,
                                        color: AppColors.primary,
                                      ),
                              ),
                            ),
                            // Small black star on bottom right overlap
                            Positioned(
                              bottom: 2,
                              right: 0,
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.star_rounded,
                                  color: Colors.black,
                                  size: 28,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: 16),
                    
                    // Score
                    Text(
                      '$_totalScore điểm',
                      style: GoogleFonts.baloo2(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 24),
                    
                    // Stacked profile boxes
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.02),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Column(
                            children: [
                              _buildDetailItem('Code', _code),
                              _buildDetailItem('Họ và tên', _fullName),
                              _buildDetailItem('Email', _email),
                              _buildDetailItem('Giới tính', _gender),
                              _buildDetailItem('Ngày sinh', _dob),
                              _buildDetailItem('Quê quán', _pob),
                              _buildDetailItemWithEdit(
                                'CCCD',
                                _idCard,
                                subtext: (_idCardDate.isEmpty && _idCardPlace.isEmpty)
                                    ? 'Chưa cập nhật'
                                    : 'Cấp ngày $_idCardDate tại $_idCardPlace',
                                onEdit: _navigateToEditProfile,
                              ),
                              _buildDetailItem('Địa chỉ', _address),
                              _buildDetailItem('Địa chỉ tạm trú', _tempAddress, isLast: true),
                            ],
                          ),
                        ),
                      ),
                    ),
                    
                    SizedBox(height: 24),
                    
                    // Security section
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'BẢO MẬT & TÀI KHOẢN',
                          style: GoogleFonts.baloo2(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textSecondary,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                    ),
                    
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.02),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: _navigateToChangePassword,
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
                              child: Row(
                                children: [
                                  Icon(Icons.lock_reset_rounded, color: AppColors.primary, size: 28),
                                  SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Đổi mật khẩu',
                                          style: GoogleFonts.baloo2(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        SizedBox(height: 2),
                                        Text(
                                          'Cập nhật mật khẩu bảo mật tài khoản',
                                          style: GoogleFonts.baloo2(
                                            fontSize: 10,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(Icons.arrow_forward_ios_rounded, color: AppColors.textSecondary, size: 16),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildDetailItem(String label, String value, {bool isLast = false}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: isLast
            ? null
            : const Border(
                bottom: BorderSide(color: AppColors.border, width: 1),
              ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.baloo2(
              fontSize: 10,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.baloo2(
              fontSize: 13,
              color: AppColors.textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailItemWithEdit(
    String label,
    String value, {
    required String subtext,
    required VoidCallback onEdit,
    bool isLast = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: isLast
            ? null
            : const Border(
                bottom: BorderSide(color: AppColors.border, width: 1),
              ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.baloo2(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  value,
                  style: GoogleFonts.baloo2(
                    fontSize: 13,
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (subtext.isNotEmpty) ...[
                  SizedBox(height: 2),
                  Text(
                    subtext,
                    style: GoogleFonts.baloo2(
                      fontSize: 9,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.edit_square, color: AppColors.textSecondary, size: 20),
            onPressed: onEdit,
          ),
        ],
      ),
    );
  }
}
