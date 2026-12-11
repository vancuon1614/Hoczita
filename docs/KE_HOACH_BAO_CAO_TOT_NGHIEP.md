# Kế hoạch hoàn thiện và bàn giao HocZiTa

Cập nhật 06/12/2026. Đề tài: **Xây dựng ứng dụng quản lý học tập tích hợp công nghệ OCR và trò chơi hóa**. Nộp cuốn **trước 20/12/2026**, bảo vệ **30/12/2026**. Kế hoạch này thay lịch bốn tuần và hạn 31/12 trước đây; hoàn tất nộp nội bộ ngày 19/12.

## Phạm vi nghiệm thu

Android; ảnh tiếng Anh in → OCR ML Kit → sửa văn bản → lưu/mở lại tài liệu theo tài khoản → tạo thẻ từ/nghĩa → chơi ghép cặp từ bộ thẻ → xem kết quả. Dữ liệu phải riêng giữa hai tài khoản; lỗi lưu phải được báo đúng.

Quản lý học tập ở đây là quản lý học liệu cá nhân và quá trình ôn tập, chưa phải quản lý lớp học/giáo viên/giao bài. Tích hợp OCR là sử dụng bộ nhận dạng có sẵn, không tuyên bố tự huấn luyện mô hình. Trò chơi hóa phải liên kết mục tiêu học, phản hồi đúng/sai, điểm/thành tích và kết quả ôn tập; không chỉ liệt kê mini-game.

XP và dashboard đã có mã nhưng chưa nghiệm thu. Chỉ dùng làm kết quả chính sau khi sửa quyền và tính đúng dữ liệu. Không thêm game mới, OCR viết tay/công thức, iOS hoặc tách backend trước hạn. CCCD, đặt lịch và AI nâng cao nằm ngoài luồng nghiệm thu chính.

## Phân công bốn panel theo hình

Tên model trong hình là bố trí tham khảo, không phải xác nhận đã khởi chạy các model đó. Ngày 06/12 công việc được chia một tác vụ triển khai và ba tác vụ kiểm tra song song trong cùng chat.

| Panel | Thư mục | Trách nhiệm và đầu ra | Quyền sở hữu tệp |
| --- | --- | --- | --- |
| 1 Development | C:/Personal/HocZiTa | Sửa lỗi theo audit; test tái hiện trước sửa; diff nhỏ; test/build và APK | Mã lib/, migration, test hồi quy; giữ diff UI sẵn có |
| 2 Architecture & Review | C:/Personal/HocZiTa | Kiến trúc, schema/RLS, review caller và diff; báo cáo lỗi có tình huống cụ thể | Đọc mã, ghi audit/review; đề xuất sửa qua Panel 1 |
| 3 UI/UX & Testing | C:/Personal/HocZiTa | Test/analyze; Android màn hình thấp/cỡ chữ lớn; hai tài khoản, mất mạng, mở lại; bộ ảnh OCR | Ca thử và minh chứng; phối hợp Panel 1 trước sửa cùng test |
| 4 Documentation | Thư mục báo cáo hiện tại | Word chính, sơ đồ, bảng kiểm thử, nguồn trích dẫn, slide, demo | Chủ sở hữu Word; nhận log/ảnh/mã đã kiểm chứng từ panel khác |

Một tệp chỉ một panel sửa tại một thời điểm. Bàn giao gồm mã việc, tệp, tình huống tái hiện, lệnh/kết quả, phiên bản và giới hạn. Audit/review không tự sửa mã. Không tự chạy migration trên backend thật hoặc ghi đè 13 tệp UI đang sửa.

## Việc ưu tiên

| Mã | Việc / điều kiện hoàn tất | Chủ trì / kiểm tra | Trạng thái 06/12 |
| --- | --- | --- | --- |
| P0-01 | Giữ phiên Supabase không cần token NKS; không có phiên vẫn đăng xuất | 1 / 2,3 | Đã sửa; 2 test đạt; chưa chạy mở lại Android |
| P0-02 | Cache theo tài khoản: A lưu → B đăng nhập khi lỗi mạng không thấy dữ liệu A; demo riêng | 1 / 2,3 | Chưa sửa |
| P0-03 | Lưu OCR/thẻ lỗi mạng: giữ nội dung để thử lại, không báo đã lưu rồi mất khi online | 1 / 2,3 | Chưa sửa; chưa cam kết offline-first |
| P0-04 | RPC XP chặn phiên rỗng và A tác động B; quyền thực thi đúng; kiểm chứng RLS | 1,2 / 3 | Lỗi SQL nguồn; backend thật chưa xác minh |
| P0-05 | Một lượt 10 điểm chỉ tăng 10; hôm qua 10/hôm nay 1 hiển thị hôm nay 1; dashboard đúng schema | 1 / 2,3 | Chưa sửa; chưa dùng dashboard làm chứng cứ đạt |
| P1-01 | Thay test counter bằng hành vi thật; làm rõ Sudoku dao động; suite đạt | 1,3 / 2 | Lần cuối 21 đạt/1 lỗi counter; Sudoku từng thất bại rồi đạt |
| P1-02 | Hộp kết quả đọc/nhấn được trên 360×640 và cỡ chữ lớn | 3 / 2 | Chưa chạy Android |
| P1-03 | 24 ảnh thật: 8 rõ, 8 thiếu sáng, 8 nghiêng; giữ bản chép chuẩn/OCR thô/thời gian/thiết bị | 3 / 4 | Chưa có bộ đo; ví dụ hardcoded không phải thực nghiệm |
| DOC-01 | Mỗi yêu cầu có mã, ca thử và hình/log; sơ đồ khớp APK; mọi thiếu sót gắn nhãn | 4 / 2 | Word bốn chương, thiếu minh chứng |

## Lịch chốt

| Thời gian | Đầu ra |
| --- | --- |
| 06–09/12 | Khóa phạm vi; audit/review; sửa P0; chốt schema và hành vi lưu; viết đặc tả/luồng lỗi |
| 10–13/12 | Kiểm thử Android toàn luồng và hai tài khoản; đo OCR, thu ảnh/log; xử lý lỗi |
| 14/12 | Khóa tính năng và APK ứng viên; chỉ sửa lỗi nghiệm thu |
| 15–16/12 | Hoàn thiện chương 3–4, kết luận, nguồn và sơ đồ; gửi GVHD bản đọc |
| 17–18/12 | Kết xuất Word/PDF; soát từng trang, mục lục, hình/bảng, nguồn, hồ sơ ký; in và kiểm tra |
| 19/12 | Hoàn tất nộp cuốn trước 20/12; lưu bộ Word/PDF/APK/log tương ứng |
| 20–24/12 | Slide, demo 5–7 phút, video dự phòng; câu trả lời về OCR, quyền dữ liệu và trò chơi hóa |
| 25–27/12 | Diễn tập; sửa lỗi chặn demo; ghi rõ khác biệt với cuốn đã nộp |
| 28–29/12 | Cố định APK, thiết bị, tài khoản và ảnh mẫu; diễn tập cuối |
| 30/12 | Bảo vệ |

## Nguồn và quy tắc minh chứng

Word chính: `C:/Personal/Bản báo cáo/2. BAO CAO TOT NGHIEP/File nộp/BaoCaoTN_NguyenVanCuong.docx`. Không lấy BanTam hoặc backup làm bản chính.

- [Audit kiến trúc](AUDIT_2026-12-06.md).
- [Review thay đổi](REVIEW_2026-12-06.md).
- [Đối chiếu từng chương và ma trận yêu cầu](DOI_CHIEU_BAO_CAO_2026-12-06.md).
- Mốc bắt đầu: HEAD `9d42341` cộng 13 tệp UI chưa commit; bản sau sửa gồm thêm diff auth/test. Không coi HEAD là toàn bộ phiên bản làm việc.
- Chỉ ghi Đạt khi có kết quả thực của đúng ca. Unit test không thay cho Android/OCR/RLS thật.
- Giữ nhãn ngay tại nội dung thiếu: `[THIẾU MINH CHỨNG: log Android ca ...]`, `[THIẾU TÀI LIỆU THAM KHẢO: nguồn phương pháp ...]`.

## Nội dung giao cho từng terminal

**Panel 1:** Đọc kế hoạch/audit. Chọn một P0 chưa hoàn tất, tìm caller, viết test thất bại, sửa tối thiểu, chạy kiểm tra. Không ghi đè diff UI sẵn có. Bàn giao diff, lệnh và giới hạn.

**Panel 2:** Review diff cùng caller/schema theo ponytail-review full. Mỗi lỗi có tình huống, đường dẫn/dòng và sửa nhỏ nhất. Xác minh quyền theo tài khoản và tính bền vững dữ liệu. Không sửa tệp Panel 1 đang sở hữu.

**Panel 3:** Chạy test và luồng Android OCR→tài liệu→thẻ→ghép cặp. Ưu tiên đổi tài khoản, mất mạng, mở lại, nhấn hoàn tất hai lần, màn hình thấp. Ghi kỳ vọng/thực tế riêng và dùng dữ liệu mẫu cho ảnh/log.

**Panel 4:** Tiếp tục Word chính theo bốn chương hiện có. Đối chiếu nhận định với mã và chứng cứ; làm rõ ba trụ cột. Không dùng số liệu OCR giả hay checklist cũ thay nghiệm thu. Khóa nội dung 16/12, kiểm tra bản kết xuất trước in.
