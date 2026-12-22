import 'package:flutter_test/flutter_test.dart';
import 'package:hoczita_app/features/learn/views/widgets/checkin_logic.dart';
void main() {
  final tuesday = DateTime(2026,12,22,9);
  test('seven reminder states use history, completion and generic today wording', () {
    final yesterday = {DateTime(2026,12,21)};
    expect(CheckinLogic.reminder(now:tuesday,checkedDates:yesterday,completed:false).message,contains('sao hôm nay'));
    expect(CheckinLogic.reminder(now:DateTime(2026,12,22,14),checkedDates:yesterday,completed:false).title,'Sao hôm nay đang chờ bạn');
    expect(CheckinLogic.reminder(now:DateTime(2026,12,22,20),checkedDates:yesterday,completed:false).title,'Sắp hết ngày');
    expect(CheckinLogic.reminder(now:DateTime(2026,12,22,23),checkedDates:yesterday,completed:true).title,'Hoàn thành thành công');
    expect(CheckinLogic.reminder(now:tuesday,checkedDates:{DateTime(2026,12,20)},completed:false).title,'Đã bỏ lỡ một ngày');
    expect(CheckinLogic.reminder(now:tuesday,checkedDates:{DateTime(2026,12,19)},completed:false).title,'Quay lại sau nhiều ngày');
    expect(CheckinLogic.reminder(now:tuesday,checkedDates:{},completed:false).title,'Bắt đầu chuỗi mới');
    expect(CheckinLogic.reminder(now:DateTime(2026,12,27),checkedDates:{},completed:true).message,contains('sao hôm nay'));
  });
}
