# Kế hoạch hoàn thiện HocZiTa đến 31/12/2026

> Lịch này đã được thay thế ngày 06/12/2026 bởi [kế hoạch nộp trước 20/12 và bảo vệ 30/12](KE_HOACH_BAO_CAO_TOT_NGHIEP.md). Nội dung dưới đây chỉ để tra cứu lịch cũ; không dùng mốc 18–31/12 làm hạn hoàn thiện cuốn báo cáo.

Đề tài: **Xây dựng ứng dụng quản lý học tập tích hợp công nghệ OCR và trò chơi hóa**.

## Phạm vi chốt

Luồng bảo vệ: chụp hoặc chọn ảnh tài liệu tiếng Anh in → nhận diện và sửa văn bản → lưu, mở lại tài liệu → tạo flashcard → chơi ghép từ với nghĩa → xem kết quả.

| Tiêu chí | Điều kiện nghiệm thu |
| --- | --- |
| Quản lý học tập | Tài liệu và thẻ được lưu theo tài khoản, mở lại sau khi khởi động ứng dụng. Hai tài khoản trên cùng thiết bị có dữ liệu riêng. |
| OCR | Camera và thư viện ảnh đều hoạt động. Người học sửa được văn bản trước khi lưu. Có thông báo khi ảnh không có chữ. Có số liệu CER, WER và thời gian quét từ ảnh thật. |
| Trò chơi hóa | Thẻ tạo từ tài liệu được dùng ngay trong trò ghép từ với nghĩa. Mỗi lượt hoàn thành tạo đúng một kết quả. |

Dùng Android làm nền tảng nghiệm thu. Dashboard chỉ cần thông tin kết quả ôn tập gần nhất trên màn hình hiện có. Hoãn XP/cấp độ khỏi luồng bảo vệ. Khi lưu thất bại, hiển thị trạng thái rõ ràng để thử lại.

## Mốc công việc

| Thời gian | Việc cần hoàn thành | Bằng chứng hoàn tất |
| --- | --- | --- |
| 04–10/12 | Kiểm tra quyền Internet của bản release, chốt schema và migration, tách cache theo tài khoản, hoàn thiện lưu và mở lại tài liệu. | APK release cài trên điện thoại, đăng nhập được, lưu và mở lại tài liệu; thử với hai tài khoản mẫu. |
| 11–17/12 | Hoàn thiện tạo và sửa nghĩa thẻ, nối trò ghép cặp, lưu kết quả đúng một lần, thay widget test mẫu. | Chạy trọn luồng từ ảnh đến kết quả ôn tập. Chốt tính năng ngày 17/12. |
| 18–24/12 | Đo OCR trên 24 ảnh tiếng Anh in ở ba điều kiện sáng, thiếu sáng và chụp nghiêng. Kiểm thử ảnh rỗng, lỗi mạng, mở lại app, đổi tài khoản. Hoàn thiện báo cáo. | Bảng CER/WER và thời gian, bảng kiểm thử, ảnh màn hình, sơ đồ kiến trúc, ERD và sơ đồ tuần tự khớp với APK. |
| 25–28/12 | Cài lại APK release, diễn tập với tài khoản và ảnh mẫu, chốt Word, slide và video dự phòng. | Bộ nộp và kịch bản demo đã được kiểm tra. |
| 29–31/12 | Dự phòng sửa lỗi ảnh hưởng luồng bảo vệ và chỉnh hồ sơ nộp. | Nộp bản đã chốt trước 31/12. |

## Danh sách kiểm tra cuối

- [ ] APK release kết nối được máy chủ trên điện thoại.
- [ ] Quét ảnh, sửa văn bản, lưu, đóng app và mở lại tài liệu thành công.
- [ ] Dữ liệu của hai tài khoản không lẫn nhau.
- [ ] Tạo thẻ và chơi ghép cặp từ tài liệu vừa quét.
- [ ] Một lượt chơi chỉ lưu một kết quả.
- [ ] Có bộ ảnh thật và bảng CER/WER, thời gian quét.
- [ ] Kiểm thử tự động đạt và có biên bản kiểm thử trên thiết bị.
- [ ] Báo cáo Word, hình chụp và sơ đồ phản ánh đúng bản APK trình diễn.

Các tính năng AI nâng cao, Sudoku trực tuyến, bảng xếp hạng mở rộng, quét CCCD, iOS, OCR chữ viết tay và công thức Toán được để sau mốc bảo vệ. Giữ mã hiện có để tránh phát sinh công dọn dự án trong tháng này.

Giới hạn: đây là kế hoạch dựa trên lần rà soát mã nguồn ngày 04/12/2026. Chưa kiểm chứng bản release và luồng trên điện thoại thật.
