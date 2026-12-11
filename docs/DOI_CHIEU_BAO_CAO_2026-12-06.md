# Đối chiếu báo cáo tốt nghiệp HocZiTa — 06/12/2026

**Đề tài:** Xây dựng ứng dụng quản lý học tập tích hợp công nghệ OCR và trò chơi hóa.

**Mốc người dùng yêu cầu:** nộp cuốn trước ngày 20/12/2026; bảo vệ ngày 30/12/2026. Đây là ghi nhận hiện trạng và danh sách minh chứng cần hoàn thiện, không phải biên bản nghiệm thu.

## 1. Bản nguồn và giới hạn đối chiếu

- Tiếp tục bản chính: `C:/Personal/Bản báo cáo/2. BAO CAO TOT NGHIEP/File nộp/BaoCaoTN_NguyenVanCuong.docx`, thời gian sửa tệp quan sát được 05/12/2026. Đọc XML thấy khoảng 4.499 từ, 3 bảng và 7 tệp media; đã có bốn chương, bốn chú thích sơ đồ, bảy ca kiểm thử Android.
- Bản `BaoCaoTN_NguyenVanCuong_BanTam.docx` sửa 04/12/2026 có khoảng 2.827 từ, nhiều mục còn trống và giả định chưa xác nhận. Không dùng bản này để ghi đè bản chính.
- Kho mã đối chiếu: `C:/Personal/HocZiTa`; HEAD quan sát ngày 06/12 là `9d42341`, có thay đổi chưa commit. Bản Word đang mô tả commit nền `74301e8` và bản làm việc ngày 04/12. Khi nghiệm thu phải ghi lại commit, thay đổi chưa commit nếu còn, SDK, thiết bị và APK thực sự chạy.
- Lần kiểm kê này đọc nội dung Word và vị trí mã liên quan; chưa render trang, chưa xác minh hình sơ đồ bên trong, nguồn trích dẫn trực tuyến, Supabase đang triển khai hoặc Android thật. Không suy ra kết quả chạy từ việc có mã nguồn.

## 2. Phạm vi bám ba thành phần của đề tài

Luồng trung tâm: ảnh tài liệu tiếng Anh in → OCR → người học hiệu đính → lưu và mở lại tài liệu → chọn từ, nhập nghĩa → tạo flashcard → ôn tập bằng ghép từ với nghĩa → xem phản hồi/kết quả.

| Thành phần | Ý nghĩa trong đề tài | Bằng chứng cần có |
| --- | --- | --- |
| Quản lý học tập | Tổ chức học liệu cá nhân và xem lại hoạt động/kết quả; không chỉ là màn hình hồ sơ | Lưu, mở lại, xóa tài liệu; thẻ liên kết tài liệu; dữ liệu riêng theo tài khoản; kết quả ôn tập đúng phiên |
| OCR | Chuyển ảnh học liệu thành văn bản có thể kiểm tra và tái sử dụng | Ảnh gốc, văn bản OCR thô, bản chép chuẩn, nội dung sửa; CER/WER và thời gian trên thiết bị |
| Trò chơi hóa | Mục tiêu học, thử thách, phản hồi và phần thưởng gắn với học liệu | Bộ từ từ tài liệu được đưa vào trò chơi; phản hồi đúng/sai; một lần hoàn thành được ghi nhận đúng một lần |

Android là nền tảng nghiệm thu đề xuất theo kế hoạch hiện có. AI/TTS là chức năng hỗ trợ. CCCD, đặt lịch/email, iOS, thi đấu trực tuyến, chữ viết tay và công thức Toán không cần mở rộng để chứng minh luồng trung tâm. Không kết luận ứng dụng cải thiện kết quả học tập hoặc động lực khi chưa có nghiên cứu tương ứng.

## 3. Khoảng trống theo chương

| Phần | Nội dung đã có trong Word chính | Phần cần làm rõ/hoàn thành |
| --- | --- | --- |
| Phần đầu | Bìa đúng đề tài, cam đoan, cảm ơn, tóm tắt, mục lục, danh mục bảng/hình | Xóa lời nhắc `[Có thể thêm 1 câu về hỗ trợ cụ thể của GVHD]`; kiểm tra tuyên bố đã có người dùng khảo sát; ghép biểu mẫu/chữ ký đúng hồ sơ |
| Chương 1 | Mục tiêu, phạm vi Android/Latin/tiếng Anh, phương pháp và ý nghĩa | Chốt nhóm người học: README nói học sinh lớp 1, Word nói học sinh và người tự học. Khảo sát nhu cầu thiếu bảng hỏi/dữ liệu; nếu chưa thực hiện thì mô tả phân tích tác vụ, không gọi là kết quả khảo sát |
| Chương 2 | Flutter/Riverpod, ML Kit, RLS, TTS/AI/gamification | Thêm cơ sở quản lý học liệu, nguồn học thuật về trò chơi hóa; định nghĩa CER/WER, quy tắc chuẩn hóa, giới hạn OCR. Phân biệt trò chơi với cơ chế trò chơi hóa |
| Chương 3 | YC-01–05; use case, hoạt động, tuần tự, ERD; bảng lưu trữ | Đặc tả đầu vào/đầu ra, tiền điều kiện, lỗi, mất mạng, đổi tài khoản và tiêu chí chấp nhận. Đối chiếu ERD với migration cuối; xác nhận chính sách bằng hai tài khoản |
| Chương 4 | Mô tả luồng, bảy ca Android, kết quả test Windows ngày 04/12 | Bảy ca Android đều chưa chạy. Thiếu log build, thông tin SDK/thiết bị, ảnh màn hình, tập ảnh và CER/WER/thời gian. Thay số test cũ bằng lần chạy mới có log |
| Kết luận | Đã phân biệt đọc mã và hiệu quả chưa đo | Cập nhật theo APK nghiệm thu; bỏ lỗi đã sửa khỏi hướng phát triển; không suy diễn hiệu quả học tập |
| Tài liệu tham khảo | Bốn liên kết Flutter, Riverpod, ML Kit, Supabase và nguồn mã | Xác minh từng nguồn, bổ sung gamification và phép đo OCR, thống nhất định dạng trích dẫn theo mẫu |

Nhãn cần giữ cho tới khi có dữ liệu: `[THIẾU MINH CHỨNG: log build APK và thông tin thiết bị]`, `[THIẾU MINH CHỨNG: kết quả Android KT-01 đến KT-07]`, `[THIẾU MINH CHỨNG: tập ảnh, bản chép chuẩn, CER/WER và thời gian OCR]`, `[THIẾU MINH CHỨNG: migration và kiểm tra quyền bằng hai tài khoản]`, `[THIẾU TÀI LIỆU THAM KHẢO: nguồn học thuật về trò chơi hóa]`.

## 4. Ma trận yêu cầu → mã → ca thử → minh chứng

Đường dẫn dưới đây tính từ gốc kho HocZiTa. Trạng thái “chưa chạy” là trạng thái trong báo cáo được kiểm kê, không phủ nhận một lần chạy mới do panel khác thực hiện; chỉ cập nhật khi có log tương ứng.

| Yêu cầu | Mã nguồn đối chiếu | Ca thử và tiêu chí | Minh chứng cần thu | Trạng thái |
| --- | --- | --- | --- | --- |
| YC-01: quét và hiệu đính | `lib/features/learn/views/ocr_study_scanner_screen.dart` | KT-01: camera/thư viện, chữ in rõ, sửa một từ và giữ nội dung sửa khi lưu; KT-02: ảnh không chữ, không lưu văn bản rỗng | Ảnh đầu vào, OCR thô, ảnh trước/sau sửa, log thiết bị | Có mã; Android chưa chạy trong Word |
| YC-02: quản lý tài liệu | `lib/features/learn/services/scanned_document_service.dart`; `lib/features/learn/views/scanned_documents_screen.dart`; `lib/features/learn/views/scanned_document_detail_screen.dart` | KT-03: lưu, đóng/mở lại; bổ sung KT-08: lỗi mạng rồi kết nối lại; KT-09: xóa và tải lại | Bản ghi trước/sau, ảnh kho và chi tiết, thông báo lỗi; tài liệu cục bộ không mất khi tải từ xa | KT-03 chưa chạy; KT-08/09 đề xuất |
| YC-02: quyền sở hữu | `supabase/migrations/20261202_ocr_docs_flashcards_xp.sql`; `scanned_document_service.dart`; `custom_flashcard_service.dart` | KT-06: A lưu tài liệu/ảnh/thẻ; đổi sang B; B không thấy hoặc sửa được dữ liệu A, kể cả khi mất mạng | Log hai tài khoản mẫu đã che định danh, kết quả truy cập hàng/ảnh, cache sau đổi tài khoản | Chưa xác nhận migration/RLS thật |
| YC-03: tạo học liệu | `lib/features/learn/views/create_flashcards_from_doc_screen.dart`; `lib/features/learn/services/custom_flashcard_service.dart` | KT-04: tài liệu có apple/book; chọn hai từ, nhập nghĩa, lưu, mở đúng hai cặp; bổ sung từ trùng/rỗng | Ảnh tài liệu nguồn, thẻ đã tạo, dữ liệu mở lại | Có mã; Android chưa chạy trong Word |
| YC-03/04: ôn tập và phản hồi | `lib/features/game/views/custom_ocr_game_hub_screen.dart` | KT-05: hoàn thành ghép cặp từ bộ vừa tạo; bổ sung KT-10: thao tác nhanh/lặp khi kết thúc, không ghi kết quả/thưởng hai lần | Video/ảnh lượt chơi và kết thúc, log ghi nhận trước/sau | Có mã; cần kiểm tra chống ghi trùng |
| YC-04: XP và tiến độ | `lib/core/services/xp_service.dart`; `lib/features/learn/views/learning_dashboard_screen.dart`; `lib/features/learn/views/learn_tab.dart` | Kiểm tra điểm thưởng, đường mở thống kê; nếu dùng streak phải thử các ngày liên tiếp và ngày bị ngắt | Ảnh UI truy cập được, dữ liệu dùng tính chỉ số, test logic và log Android | Word mô tả thưởng 15/10/20; phạm vi XP chưa thống nhất với kế hoạch cũ |
| YC-05: hỗ trợ nội dung | `lib/features/learn/views/ocr_study_scanner_screen.dart` và dịch vụ TTS/Chat được gọi từ màn hình | KT-07: mất mạng, giọng TTS đã cài; thử lỗi dịch vụ AI, ứng dụng phản hồi rõ | Thiết bị/giọng đọc, video hoặc log nghe; ảnh thông báo lỗi mạng | Chưa chạy trong Word |
| Đánh giá OCR | `scripts/evaluate_ocr_cer_wer.py` | Cùng tập ảnh và văn bản chuẩn; ghi quy tắc chữ hoa/dấu câu/khoảng trắng; tính CER/WER/thời gian theo điều kiện ảnh | Ảnh mẫu, bản chép chuẩn, kết quả thô, bảng tổng hợp có thể tính lại | Script chỉ có hai ví dụ hardcoded; chưa phải thực nghiệm |

KT-08 đến KT-10 là mã đề xuất mới, chưa có kết quả. Nếu chỉ nghiệm thu luồng tối thiểu, thống kê/XP được mô tả đúng mức đã kiểm chứng; không coi có lớp màn hình là người dùng đã truy cập được.

## 5. Những điểm lệch cần xử lý trước khi chốt Word

1. **Lịch cũ không đáp ứng hạn nộp cuốn.** `docs/Ke_hoach_HocZiTa_den_31-12-2026.md` đặt đo OCR/hoàn thiện báo cáo 18–24/12, chốt Word 25–28/12 và nộp trước 31/12. Lịch điều hành mới phải dùng hạn trước 20/12 và bảo vệ 30/12, theo yêu cầu hiện tại.
2. **XP chưa thống nhất.** Kế hoạch đến 31/12 hoãn XP/cấp độ khỏi demo, Word mô tả thưởng 15 XP khi lưu, 10 XP khi tạo thẻ và 20 XP khi hoàn thành game. Mã hiện quan sát cũng có các lời gọi này; quyết định phạm vi nghiệm thu phải đi trước việc chỉnh kết luận.
3. **Dashboard và streak chưa được xác minh lại.** Word nói màn hình thống kê chưa có tuyến mở và streak đếm số hàng, tối đa 30. Kiểm tra phiên bản cuối trước khi lặp lại nhận định hoặc ghi đã sửa.
4. **Kết quả test cũ không đại diện bản mới.** Word ghi lần chạy 04/12 có 19 ca đạt, một `Counter increments smoke test` lỗi `No ProviderScope found`. Thay bằng log chạy mới và ghi đầy đủ các ca còn lỗi.
5. **Mẫu OCR không phải dữ liệu đo.** Không đưa đầu ra hai chuỗi mẫu của script vào bảng kết quả thực nghiệm. Không khẳng định tiền xử lý cải thiện OCR khi luồng thử chưa dùng tiền xử lý và chưa có đối chứng.
6. **Checklist cũ không phải bằng chứng chạy.** `docs/task.md` đánh dấu nhiều mục hoàn thành, gồm CCCD/đặt lịch/email; không dùng dấu tick để kết luận luồng đề tài đã nghiệm thu.

## 6. Bàn giao giữa các panel

| Panel | Bàn giao cho phần báo cáo |
| --- | --- |
| 1 — Phát triển | Commit/bản thay đổi cuối, hành vi trước/sau sửa, schema/migration cần dùng, lệnh build và APK |
| 2 — Kiến trúc và review | Kiến trúc thực tế, dữ liệu cục bộ/từ xa, giới hạn ngoại tuyến, quyền dữ liệu, danh sách lỗi đã xác minh và trạng thái sửa |
| 3 — UI/UX và kiểm thử | Ca thử có dữ liệu/bước/kỳ vọng/thực tế, SDK/thiết bị, log tự động, ảnh/video Android, dữ liệu đo OCR |
| 4 — Tài liệu | Chuyển bằng chứng thành chương 3–4, cập nhật hình/bảng/tham chiếu, giữ nhãn thiếu, kiểm tra Word/PDF trước in |

Lịch và phân công điều hành nằm tại `docs/KE_HOACH_BAO_CAO_TOT_NGHIEP.md`. Tài liệu này không thay thế kế hoạch và không tự xác nhận công việc đã hoàn thành.

## 7. Cổng hoàn tất báo cáo

- Nội dung ba thành phần của đề tài được nối thành một luồng có thể chạy.
- Mọi số liệu có nguồn dữ liệu và phiên bản; mọi ca “Đạt/Không đạt” có quan sát thật.
- Hình chụp, sơ đồ, mô tả schema và APK cùng phiên bản.
- Không còn placeholder biên soạn hoặc khẳng định hiệu quả chưa đo; giới hạn còn lại được nêu rõ.
- Mục lục, danh mục hình/bảng, số trang, chữ ký và bản kết xuất từng trang đã được kiểm tra trước in.

Chưa thực hiện trong lần kiểm kê này: chỉnh Word, đo OCR, chạy Android, kiểm tra Supabase thật hoặc xác minh nguồn học thuật. Các mục này còn mở cho panel phụ trách.
