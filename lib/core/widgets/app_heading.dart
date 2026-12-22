import 'package:flutter/material.dart';

/// Only the selected main headings use the emphasized display style.
class AppHeading extends StatelessWidget {
  const AppHeading(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
    this.semanticsLabel,
  });

  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final normalized = data.toLowerCase();
    final emphasized = const {
      'thống kê hoạt động',
      'hệ thống mini-game',
      'thông tin tài khoản',
      'đổi mật khẩu',
      'hồ sơ của bạn',
      'cập nhật thông tin',
    }.contains(normalized);
    final resolvedStyle = style ?? DefaultTextStyle.of(context).style;
    final weight = resolvedStyle.fontWeight ?? FontWeight.w700;
    return Semantics(
      header: true,
      child: Text(
        emphasized ? data.toUpperCase() : data,
        style: emphasized
            ? resolvedStyle.copyWith(
                color: normalized == 'thống kê hoạt động'
                    ? Colors.white
                    : const Color(0xFF0047AB),
                fontWeight: weight.value < FontWeight.w700.value
                    ? FontWeight.w700
                    : weight,
              )
            : style,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
        softWrap: softWrap,
        semanticsLabel: semanticsLabel,
      ),
    );
  }
}
