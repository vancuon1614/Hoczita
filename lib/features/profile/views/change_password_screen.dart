import '../../../core/widgets/app_heading.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/supabase_service.dart';
import 'package:google_fonts/google_fonts.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  static const _checkboxShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(4)),
  );

  final _formKey = GlobalKey<FormState>();
  final _db = SupabaseService.instance;

  final _oldPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscureOld = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  bool _isConfirmedSaved = false;
  bool _isLoading = false;

  // Password generator configuration
  double _genLength = 12.0;
  bool _genUppercase = true;
  bool _genLowercase = true;
  bool _genNumbers = true;
  bool _genSpecial = true;

  @override
  void dispose() {
    _oldPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _generateAndFillPassword() {
    FocusScope.of(context).unfocus();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.textPrimary.withValues(alpha: 0.4),
      constraints: BoxConstraints(
        maxWidth: 480,
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setModalState) {
          final canGenerate =
              _genUppercase || _genLowercase || _genNumbers || _genSpecial;
          return SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                16,
                12,
                16,
                20 + MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      _buildIconBadge(Icons.auto_awesome_rounded, size: 32),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Tạo mật khẩu ngẫu nhiên',
                          style: _titleStyle.copyWith(fontSize: 16),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Đóng',
                        onPressed: () => Navigator.pop(sheetContext),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _buildCard(
                    background: AppColors.background,
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text('Số lượng ký tự', style: _bodyStyle),
                            ),
                            Text(
                              '${_genLength.toInt()} ký tự',
                              style: _bodyStyle.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: _genLength,
                          min: 8,
                          max: 30,
                          divisions: 22,
                          activeColor: AppColors.primary,
                          inactiveColor: AppColors.primaryLight,
                          semanticFormatterCallback: (value) =>
                              '${value.toInt()} ký tự',
                          onChanged: (value) =>
                              setModalState(() => _genLength = value),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildGeneratorOption(
                    'Ký tự hoa (A-Z)',
                    _genUppercase,
                    (value) => setModalState(() => _genUppercase = value),
                  ),
                  const SizedBox(height: 6),
                  _buildGeneratorOption(
                    'Ký tự thường (a-z)',
                    _genLowercase,
                    (value) => setModalState(() => _genLowercase = value),
                  ),
                  const SizedBox(height: 6),
                  _buildGeneratorOption(
                    'Ký tự số (0-9)',
                    _genNumbers,
                    (value) => setModalState(() => _genNumbers = value),
                  ),
                  const SizedBox(height: 6),
                  _buildGeneratorOption(
                    'Ký tự đặc biệt (!@#...)',
                    _genSpecial,
                    (value) => setModalState(() => _genSpecial = value),
                  ),
                  if (!canGenerate)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Chọn ít nhất một loại ký tự.',
                        style: _labelStyle.copyWith(color: AppColors.error),
                      ),
                    ),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.center,
                    child: FilledButton.icon(
                      style: _primaryButtonStyle,
                      onPressed: canGenerate
                          ? () {
                              final password = _doGeneratePassword();
                              _newPasswordController.text = password;
                              _confirmPasswordController.text = password;
                              setState(() => _isConfirmedSaved = false);
                              Navigator.pop(sheetContext);
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Đã điền mật khẩu ngẫu nhiên vào hai ô mật khẩu mới.',
                                  ),
                                ),
                              );
                            }
                          : null,
                      icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                      label: Text(
                        'Tạo & áp dụng mật khẩu',
                        style: _buttonTextStyle,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _doGeneratePassword() {
    const String upperChars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    const String lowerChars = 'abcdefghijklmnopqrstuvwxyz';
    const String numberChars = '0123456789';
    const String specialChars = '!@#\$%^&*()_+-=[]{}|;:,./<>?';

    String allowedChars = '';
    List<String> guaranteed = [];
    final rand = Random.secure();

    if (_genUppercase) {
      allowedChars += upperChars;
      guaranteed.add(upperChars[rand.nextInt(upperChars.length)]);
    }
    if (_genLowercase) {
      allowedChars += lowerChars;
      guaranteed.add(lowerChars[rand.nextInt(lowerChars.length)]);
    }
    if (_genNumbers) {
      allowedChars += numberChars;
      guaranteed.add(numberChars[rand.nextInt(numberChars.length)]);
    }
    if (_genSpecial) {
      allowedChars += specialChars;
      guaranteed.add(specialChars[rand.nextInt(specialChars.length)]);
    }

    if (allowedChars.isEmpty) {
      allowedChars = lowerChars + numberChars;
      guaranteed.add(lowerChars[rand.nextInt(lowerChars.length)]);
      guaranteed.add(numberChars[rand.nextInt(numberChars.length)]);
    }

    final int length = _genLength.toInt();
    final int remainingLength = length - guaranteed.length;
    final List<String> result = [...guaranteed];
    
    for (int i = 0; i < remainingLength; i++) {
      result.add(allowedChars[rand.nextInt(allowedChars.length)]);
    }

    result.shuffle(rand);
    return result.join();
  }

  String? _validateCurrentPassword(String? value) {
    return value == null || value.trim().isEmpty
        ? 'Vui lòng nhập mật khẩu hiện tại'
        : null;
  }

  String? _validateNewPassword(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Vui lòng nhập mật khẩu mới';
    }
    if (value.length < 8) {
      return 'Mật khẩu phải dài ít nhất 8 ký tự';
    }
    return null;
  }

  String? _validateConfirmation(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Vui lòng xác nhận mật khẩu mới';
    }
    if (value != _newPasswordController.text) {
      return 'Mật khẩu xác nhận không trùng khớp';
    }
    return null;
  }

  bool get _canSubmit =>
      !_isLoading &&
      _isConfirmedSaved &&
      _passwordCriteria.values.every((met) => met) &&
      _validateCurrentPassword(_oldPasswordController.text) == null &&
      _validateNewPassword(_newPasswordController.text) == null &&
      _validateConfirmation(_confirmPasswordController.text) == null;

  Future<void> _updatePassword() async {
    if (!_canSubmit) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final success = await _db.updatePassword(
        oldPassword: _oldPasswordController.text,
        newPassword: _newPasswordController.text,
      );

      if (mounted) {
        if (success) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Cập nhật mật khẩu thành công! 🎉'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Xác thực mật khẩu cũ thất bại. Vui lòng kiểm tra lại.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error updating password: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi: ${e.toString().replaceFirst('Exception: ', '')}'),
            backgroundColor: Colors.red,
          ),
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
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.border),
            ),
            icon: const Icon(Icons.arrow_back_rounded, size: 21),
          ),
        ),
        title: AppHeading('Đổi mật khẩu', style: _titleStyle.copyWith(fontSize: 18)),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                semanticsLabel: 'Đang cập nhật mật khẩu',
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
                          _buildCard(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildIconBadge(
                                  Icons.shield_outlined,
                                  size: 36,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Bảo vệ tài khoản của bạn',
                                        style: _titleStyle,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Mật khẩu mới cần có độ bảo mật cao để giữ an toàn khi đăng nhập.',
                                        style: _labelStyle,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          _buildCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildPasswordField(
                                  controller: _oldPasswordController,
                                  label: 'Mật khẩu hiện tại',
                                  hint: 'Nhập mật khẩu hiện tại',
                                  icon: Icons.lock_outline_rounded,
                                  obscure: _obscureOld,
                                  onToggle: () => setState(
                                    () => _obscureOld = !_obscureOld,
                                  ),
                                  validator: _validateCurrentPassword,
                                ),
                                const SizedBox(height: 4),
                                _buildPasswordField(
                                  controller: _newPasswordController,
                                  label: 'Mật khẩu mới',
                                  hint: 'Nhập mật khẩu mới',
                                  icon: Icons.vpn_key_outlined,
                                  obscure: _obscureNew,
                                  onToggle: () => setState(
                                    () => _obscureNew = !_obscureNew,
                                  ),
                                  generator: true,
                                  validator: _validateNewPassword,
                                ),
                                const SizedBox(height: 4),
                                _buildCriteriaMeter(),
                                const SizedBox(height: 6),
                                _buildPasswordField(
                                  controller: _confirmPasswordController,
                                  label: 'Xác nhận mật khẩu mới',
                                  hint: 'Nhập lại mật khẩu mới',
                                  icon: Icons.verified_user_outlined,
                                  obscure: _obscureConfirm,
                                  onToggle: () => setState(
                                    () => _obscureConfirm = !_obscureConfirm,
                                  ),
                                  validator: _validateConfirmation,
                                ),
                                const SizedBox(height: 8),
                                _buildPasswordCriteria(),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Material(
                            color: AppColors.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(22),
                              side: const BorderSide(color: AppColors.border),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: CheckboxListTile(
                              checkboxShape: _checkboxShape,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              controlAffinity: ListTileControlAffinity.leading,
                              activeColor: AppColors.primary,
                              title: Text(
                                'Tôi đã lưu / ghi nhớ mật khẩu mới',
                                style: _bodyStyle.copyWith(
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              subtitle: Text(
                                'Bạn cần mật khẩu này cho lần đăng nhập tiếp theo.',
                                style: _labelStyle,
                              ),
                              value: _isConfirmedSaved,
                              onChanged: (value) => setState(
                                () => _isConfirmedSaved = value ?? false,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          _buildCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    _buildIconBadge(Icons.shield_outlined),
                                    const SizedBox(width: 8),
                                    Text('Lưu ý bảo mật', style: _titleStyle),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '• Tránh dùng lại mật khẩu cũ hoặc ngày sinh cá nhân.\n• Ghi nhớ mật khẩu mới cho lần đăng nhập tiếp theo.',
                                  style: _labelStyle,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          Align(
                            alignment: Alignment.center,
                            child: FilledButton.icon(
                              style: _primaryButtonStyle,
                              onPressed: _canSubmit ? _updatePassword : null,
                              icon: const Icon(Icons.check_rounded, size: 20),
                              label: Text(
                                'Cập nhật mật khẩu',
                                style: _buttonTextStyle,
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

  TextStyle get _titleStyle => GoogleFonts.baloo2(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: AppColors.primary,
  );
  TextStyle get _bodyStyle => GoogleFonts.baloo2(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );
  TextStyle get _labelStyle => GoogleFonts.baloo2(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );
  TextStyle get _buttonTextStyle =>
      GoogleFonts.baloo2(fontSize: 14, fontWeight: FontWeight.w600);
  ButtonStyle get _primaryButtonStyle => FilledButton.styleFrom(
    backgroundColor: AppColors.primary,
    foregroundColor: AppColors.surface,
    minimumSize: const Size(0, 52),
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
    shape: const StadiumBorder(),
  );

  Widget _buildCard({
    required Widget child,
    Color background = AppColors.surface,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }

  Widget _buildIconBadge(IconData icon, {double size = 28}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, color: AppColors.primary, size: size > 28 ? 21 : 18),
    );
  }

  Widget _buildGeneratorOption(
    String label,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: CheckboxListTile(
        checkboxShape: _checkboxShape,
        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
        dense: true,
        controlAffinity: ListTileControlAffinity.leading,
        activeColor: AppColors.primary,
        value: value,
        title: Text(label, style: _bodyStyle.copyWith(fontSize: 13)),
        onChanged: (selected) => onChanged(selected ?? false),
      ),
    );
  }

  Map<String, bool> get _passwordCriteria {
    final password = _newPasswordController.text;
    return {
      'Từ 8 ký tự': password.length >= 8,
      'Chữ hoa & thường':
          RegExp(r'[A-Z]').hasMatch(password) &&
          RegExp(r'[a-z]').hasMatch(password),
      'Có chữ số': RegExp(r'[0-9]').hasMatch(password),
      'Ký tự đặc biệt': RegExp(r'[^a-zA-Z0-9\s]').hasMatch(password),
    };
  }

  Widget _buildCriteriaMeter() {
    final count = _passwordCriteria.values.where((met) => met).length;
    return Semantics(
      label: 'Tiêu chí mật khẩu đã đạt',
      value: '$count trên 4',
      excludeSemantics: true,
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                for (var index = 0; index < 4; index++) ...[
                  if (index > 0) const SizedBox(width: 6),
                  Expanded(
                    child: Container(
                      height: 5,
                      decoration: BoxDecoration(
                        color: index < count
                            ? AppColors.primary
                            : AppColors.border,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$count/4 tiêu chí',
            style: _labelStyle.copyWith(color: AppColors.primary),
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordCriteria() {
    return _buildCard(
      background: AppColors.background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Tiêu chí mật khẩu (bắt buộc)',
            style: _labelStyle.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          LayoutBuilder(
            builder: (context, constraints) {
              return Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final entry in _passwordCriteria.entries)
                    SizedBox(
                      width: (constraints.maxWidth - 8) / 2,
                      child: Semantics(
                        value: entry.value ? 'Đã đạt' : 'Chưa đạt',
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              entry.value
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked,
                              size: 16,
                              color: entry.value
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(entry.key, style: _labelStyle),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required bool obscure,
    required VoidCallback onToggle,
    required FormFieldValidator<String> validator,
    bool generator = false,
  }) {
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
            style: _labelStyle.copyWith(fontWeight: FontWeight.w500),
          ),
        ),
        const SizedBox(height: 2),
        Semantics(
          label: label,
          child: TextFormField(
            controller: controller,
            obscureText: obscure,
            autocorrect: false,
            enableSuggestions: false,
            style: _bodyStyle,
            textInputAction: controller == _confirmPasswordController
                ? TextInputAction.done
                : TextInputAction.next,
            onChanged: (_) => setState(() => _isConfirmedSaved = false),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: _labelStyle.copyWith(fontSize: 13),
              filled: true,
              fillColor: AppColors.surface,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 8,
              ),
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
              prefixIconConstraints: const BoxConstraints(
                minWidth: 42,
                minHeight: 44,
              ),
              prefixIcon: Padding(
                padding: const EdgeInsets.all(6),
                child: _buildIconBadge(icon),
              ),
              suffixIconConstraints: const BoxConstraints(minHeight: 44),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (generator)
                    IconButton(
                      tooltip: 'Tạo mật khẩu ngẫu nhiên',
                      onPressed: _generateAndFillPassword,
                      icon: const Icon(
                        Icons.auto_awesome_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      padding: const EdgeInsets.all(10),
                    ),
                  IconButton(
                    tooltip: obscure
                        ? 'Hiện ${label.toLowerCase()}'
                        : 'Ẩn ${label.toLowerCase()}',
                    onPressed: onToggle,
                    icon: Icon(
                      obscure
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: AppColors.textSecondary,
                      size: 20,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                    padding: const EdgeInsets.all(10),
                  ),
                ],
              ),
            ),
            validator: validator,
          ),
        ),
      ],
    );
  }
}
