import '../../../core/widgets/app_heading.dart';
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

  Future<void> _signOut() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      await ref.read(authProvider.notifier).signOut();
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chưa thể đăng xuất. Vui lòng thử lại.')),
      );
    }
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
      if (next.status == AuthStatus.authenticated &&
          previous?.email != next.email) {
        setState(() => _isLoading = true);
        _loadProfileDetails();
      }
    });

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
          child: _buildHeaderButton(
            icon: Icons.arrow_back_rounded,
            tooltip: 'Quay lại',
            onPressed: () => Navigator.pop(context),
          ),
        ),
        title: AppHeading(
          'Thông tin tài khoản',
          style: GoogleFonts.baloo2(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: _buildHeaderButton(
              icon: Icons.edit_square,
              tooltip: 'Chỉnh sửa hồ sơ',
              onPressed: _isLoading ? null : _navigateToEditProfile,
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              top: false,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildProfileCard(),
                        const SizedBox(height: 16),
                        _buildCard(
                          child: Column(
                            children: [
                              _buildDetailItem(
                                'Họ và tên',
                                _fullName,
                                Icons.person_outline_rounded,
                              ),
                              _buildDetailItem(
                                'Email',
                                _email,
                                Icons.mail_outline_rounded,
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                child: IntrinsicHeight(
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Expanded(
                                        child: _buildCompactDetail(
                                          'Giới tính',
                                          _gender,
                                          Icons.people_outline_rounded,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _buildCompactDetail(
                                          'Ngày sinh',
                                          _dob,
                                          Icons.cake_outlined,
                                          centered: true,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const Divider(height: 1, color: AppColors.border),
                              _buildDetailItem(
                                'Quê quán',
                                _pob,
                                Icons.home_outlined,
                              ),
                              _buildDetailItem(
                                'Địa chỉ',
                                _address,
                                Icons.location_on_outlined,
                              ),
                              _buildDetailItem(
                                'Địa chỉ tạm trú',
                                _tempAddress,
                                Icons.apartment_rounded,
                                isLast: true,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        Padding(
                          padding: const EdgeInsets.only(left: 4, bottom: 8),
                          child: Text(
                            'BẢO MẬT & TÀI KHOẢN',
                            style: _labelStyle,
                          ),
                        ),
                        _buildSecurityCard(),
                        const SizedBox(height: 12),
                        Center(
                          child: TextButton(
                            onPressed: _signOut,
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFF93000A),
                              backgroundColor: const Color(0xB3FFDAD6),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18.5,
                                vertical: 8,
                              ),
                              minimumSize: const Size(0, 32),
                              tapTargetSize: MaterialTapTargetSize.padded,
                              shape: const StadiumBorder(),
                              textStyle: _labelStyle.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.logout_rounded, size: 15),
                                SizedBox(width: 6),
                                Text('Đăng xuất'),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  TextStyle get _labelStyle => GoogleFonts.baloo2(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.textSecondary,
  );

  TextStyle get _valueStyle => GoogleFonts.baloo2(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );

  Widget _buildHeaderButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback? onPressed,
  }) {
    return IconButton.outlined(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon, size: 21),
      style: IconButton.styleFrom(
        minimumSize: const Size(44, 44),
        foregroundColor: AppColors.primary,
        backgroundColor: AppColors.surface,
        side: const BorderSide(color: AppColors.border),
      ),
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      width: double.infinity,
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
      child: child,
    );
  }

  Widget _buildProfileCard() {
    final avatar = resolveAvatarImage(_avatarPath);
    return _buildCard(
      child: Column(
        children: [
          Tooltip(
            message: 'Thay đổi ảnh đại diện',
            child: Semantics(
              button: true,
              label: 'Thay đổi ảnh đại diện',
              child: InkWell(
                onTap: _selectAndCropAvatar,
                borderRadius: BorderRadius.circular(48),
                child: SizedBox(
                  width: 88,
                  height: 88,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primaryLight,
                          border: Border.all(
                            color: AppColors.primary,
                            width: 2,
                          ),
                        ),
                        child: CircleAvatar(
                          radius: 35,
                          backgroundColor: AppColors.primaryLight,
                          backgroundImage: avatar,
                          child: avatar == null
                              ? const Icon(
                                  Icons.person_rounded,
                                  color: AppColors.primary,
                                  size: 38,
                                )
                              : null,
                        ),
                      ),
                      Positioned(
                        bottom: 2,
                        right: 2,
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.border),
                          ),
                          child: const Icon(
                            Icons.camera_alt_outlined,
                            size: 15,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                _fullName,
                key: const Key('profile-detail-name'),
                maxLines: 1,
                softWrap: false,
                textAlign: TextAlign.center,
                style: _valueStyle.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _buildStat('Mã học sinh', _code)),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildStat(
                    'Điểm tích lũy',
                    '$_totalScore điểm',
                    highlighted: true,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStat(String label, String value, {bool highlighted = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: highlighted
            ? AppColors.primaryLight
            : Color.lerp(AppColors.surface, AppColors.primaryLight, 0.92),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.secondary.withValues(
            alpha: highlighted ? 0.18 : 0.18 * 0.92,
          ),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, textAlign: TextAlign.center, style: _labelStyle),
          const SizedBox(height: 2),
          Text(
            value,
            textAlign: TextAlign.center,
            style: _valueStyle.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoIcon(IconData icon) {
    return Container(
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Icon(icon, size: 18, color: AppColors.primary),
    );
  }

  Widget _buildDetailItem(
    String label,
    String value,
    IconData icon, {
    bool isLast = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoIcon(icon),
          const SizedBox(width: 8),
          Expanded(
            flex: 4,
            child: Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Text(label, style: _labelStyle),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 6,
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: _valueStyle,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactDetail(
    String label,
    String value,
    IconData icon, {
    bool centered = false,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: centered ? 8 : 0, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: centered
          ? Column(
              children: [
                Row(
                  children: [
                    _buildInfoIcon(icon),
                    Expanded(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: _labelStyle,
                      ),
                    ),
                    const SizedBox(width: 30),
                  ],
                ),
                const SizedBox(height: 2),
                Text(value, textAlign: TextAlign.center, style: _valueStyle),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildInfoIcon(icon),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: _labelStyle),
                      const SizedBox(height: 2),
                      Text(value, style: _valueStyle),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildSecurityCard() {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _navigateToChangePassword,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.lock_reset_rounded,
                  color: AppColors.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Đổi mật khẩu',
                      style: _valueStyle.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Cập nhật mật khẩu bảo mật tài khoản',
                      style: _labelStyle,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                size: 22,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
