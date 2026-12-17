[BAO CAO tu dev1] 2026-12-12

Người dùng trực tiếp giao kiểm thử chatbot, không gọi API Gemini.

- Đã chạy chat_service_and_markdown_test.dart và chat_offline_ui_test.dart, 12/12 PASS.
- Phạm vi gồm Markdown, toán offline, từ vựng và chủ đề, dữ liệu vocab giả, phân tích phản hồi lỗi, giao diện 360x640 và 390x844, bỏ qua input trắng, gửi nhận toán và từ vựng.
- Test UI ép offline demo, test dịch vụ gọi engine cục bộ. Không gọi API Gemini.
- Dart analyze lib/features/chat và hai file test đạt 0 issues.
- Không sửa source hoặc test. Chưa kiểm chứng phản hồi Gemini live.
- Gửi báo cáo qua herdr thất bại với agent_not_found cho lead. Lưu inbox theo PROTOCOL.

[BAO CAO tu dev1] 2026-12-13 — Cải tiến OCR theo chỉ định trực tiếp của người dùng

- Giữ kiến trúc Feature-First, ML Kit và dependency hiện có.
- Thêm màn chọn vùng chữ, xoay 90 độ và tùy chọn tăng tương phản. Xử lý ảnh chạy bằng compute, giới hạn cạnh dài 2400 px, giữ ảnh gốc và xóa ảnh xử lý tạm sau quét.
- Chọn môn ở màn quét, chuyển môn đã chọn sang bước lưu. Nghe đọc và yêu cầu hỗ trợ AI theo môn.
- Flashcard tiếng Anh tách từ có hỗ trợ Unicode. Toán/Khoa học/Tiếng Việt/Khác giữ dòng và ký hiệu, yêu cầu người dùng nhập lời giải/giải thích trước khi lưu, không tự dịch nội dung này qua API dịch tiếng Anh.
- Truyền môn vào màn ôn tập, đọc tiếng Việt khi phù hợp, giới hạn trò xếp chữ cho từ tiếng Anh phù hợp. Thẻ dài cuộn được, các nút tự xuống dòng ở màn hẹp.
- File sửa: lib/features/learn/services/ocr_preprocessor.dart, lib/features/learn/services/custom_flashcard_service.dart, lib/features/learn/views/ocr_study_scanner_screen.dart, lib/features/learn/views/create_flashcards_from_doc_screen.dart, lib/features/learn/views/scanned_document_detail_screen.dart, lib/features/game/views/custom_ocr_game_hub_screen.dart.
- File mới: lib/features/learn/views/ocr_image_options_screen.dart, test/ocr_processing_test.dart, test/ocr_subject_flow_test.dart.
- Đã dùng TDD để tái hiện lỗi mất dấu, giới hạn ảnh và tràn thẻ dài. Kết quả cuối: flutter analyze --no-pub lib test đạt 0 issues, flutter test --no-pub đạt 101/101 PASS, diff --check đạt.
- Log test vẫn có thông báo Supabase chưa khởi tạo và thiếu biến thể font Baloo 2 từ suite cũ; không có test thất bại.
- Chưa đo CER/WER trên bộ ảnh thật hoặc nghiệm thu quét trên Android. Cắt vùng/xoay là thao tác người dùng, chưa có tự chỉnh nghiêng, phát hiện mờ hoặc UI đối chiếu bounding boxes.
- Các thay đổi chưa commit. Phiên hiện tại không có HERDR_ENV, lưu inbox để lead tiếp nhận.

[BAO CAO tu dev1] 2026-12-13 — Chặn tên tài liệu trùng

- Theo yêu cầu trực tiếp của người dùng, hiểu lỗi là tên trùng vẫn được lưu. Chặn trong cùng tài khoản sau khi gộp khoảng trắng, trim và không phân biệt hoa/thường; giữ dấu, không dịch tên giữa các ngôn ngữ.
- Sửa scanned_document_service.dart: kiểm tra cả cache và tài liệu cloud trước upload; tuần tự hóa lưu để tránh hai lần bấm cùng vượt kiểm tra, bảo toàn cache khi lưu đồng thời; không cộng XP cho lần lưu bị chặn.
- Nếu Supabase trả 23505, dọn ảnh vừa upload và báo DuplicateDocumentTitleException, không chuyển sang lưu offline.
- Sửa ocr_study_scanner_screen.dart để hiển thị thông báo yêu cầu đổi tên.
- Thêm migration 20261213_scanned_document_unique_title.sql tạo unique index theo user_id và tên chuẩn hóa. Chưa áp dụng Production; nếu dữ liệu cũ trùng tên, index sẽ từ chối tạo và cần xử lý tên trước, không tự xóa dữ liệu.
- Thêm test/scanned_document_duplicate_test.dart và test/scanned_document_remote_duplicate_test.dart; 9 test mới đạt, nhánh cloud dùng HTTP mock.
- Toàn bộ flutter test --no-pub đạt 113/113 PASS. flutter analyze --no-pub lib test đạt 0 issues, diff --check đạt. Log font/Supabase từ suite hiện có vẫn xuất hiện nhưng không làm thất bại test.
- Chưa commit, chưa deploy migration. Cần lead/người dùng cho triển khai database để ràng buộc chống lưu đồng thời giữa nhiều thiết bị có hiệu lực trên Production.

[BAO CAO tu dev1] 2026-12-13 — Gợi ý ôn tập trên thẻ mục tiêu

- Người dùng phản ánh đã có 60 câu đúng nhưng không thấy gợi ý. Nguyên nhân trong code là danh sách chỉ chứa chủ đề dưới 70% đúng, còn mọi trạng thái rỗng đều hiện thông báo cần làm 3 câu.
- Sửa learning_progress_service.dart: chia sẻ cách đọc/xếp hạng chủ đề đủ 3 lượt, giữ getWeakTopics và ngưỡng 70% hiện tại; thêm getReviewTopics để phục vụ gợi ý củng cố.
- Sửa learning_dashboard_screen.dart: ưu tiên chủ đề yếu, khi đủ dữ liệu nhưng làm tốt thì hiện Ôn tập củng cố; khi thiếu kết quả từng chủ đề vẫn có nút Ôn đếm số và Ôn cộng và trừ. Không suy đoán tỷ lệ đúng từ tổng số câu đúng.
- Mở rộng test/learning_goal_weakness_test.dart cho trường hợp làm tốt, chỉ có tổng tiến độ và tự refresh sau câu trả lời mới. Cập nhật test/learning_module_test.dart để cuộn đến thống kê bên dưới thẻ gợi ý.
- Kết quả cuối: flutter test --no-pub toàn suite đạt 129/129 PASS; analyzer đạt 0 issues; diff --check đạt. Các log font/Supabase trong test hiện có vẫn xuất hiện, không làm test thất bại.
- Chưa commit. Bàn giao qua inbox vì lead đã hết quota và phiên trước không có kết nối Herdr.

[BAO CAO tu dev1] 2026-12-13 — T-28 đến T-31

- T-28 đã commit checkpoint T-27: a36a65c. Giữ chat-tutor/index.ts và supabase/.temp ngoài commit.
- T-29 thêm masteryLevel/reviewCount/nextReviewAt/lastReviewedAt tương thích JSON cũ. SRS được lưu riêng theo userId, phủ lên dữ liệu cloud khi đọc để không mất lịch ôn. Các lượt đánh giá được ghi tuần tự. Cần ôn lại hẹn 4 giờ, Đã thuộc hẹn 1/3/7 ngày. Có nút đánh giá, badge và lọc thẻ cần ôn trong chi tiết tài liệu/menu OCR, Dashboard có số thẻ đến hạn và mở theo tài liệu.
- T-30 thêm mục tiêu 10/15/20/30/50 câu, thống kê lượt đúng/sai theo môn/chủ đề, lọc chủ đề từ 3 câu và dưới 70% đúng. Nối Counting/MathOps, hiển thị và cập nhật mục tiêu/điểm yếu ở LearnTab/Dashboard.
- T-31 thêm StudySchedule, StudyScheduleService, StudyScheduleSheet, banner đến giờ học và tạm ẩn hôm nay. Dữ liệu cô lập userId. Local notification Android dùng flutter_local_notifications 19.5.0 + timezone 0.10.1; thêm desugaring 2.1.4, POST_NOTIFICATIONS, boot receiver. Lập lịch inexact không yêu cầu exact alarm, bỏ qua native trong FLUTTER_TEST. Khi đổi tài khoản, học đủ mục tiêu hoặc tạm ẩn, cập nhật lại lịch. Bắt đầu học chọn Tiếng Anh nếu ưu tiên Anh, các trường hợp còn lại mở Đếm số.
- Theo phê duyệt vá ID ghi tại TASKS của lead, sửa duy nhất phần sinh ID trong scanned_document_service.dart, dùng microseconds + static counter. Test lưu đồng thời đã đạt.
- File sửa: lib/features/learn/models/custom_flashcard.dart; lib/features/learn/services/custom_flashcard_service.dart, learning_progress_service.dart, scanned_document_service.dart; lib/features/learn/views/scanned_document_detail_screen.dart, learning_dashboard_screen.dart, learn_tab.dart, counting_lesson_screen.dart, math_ops_lesson_screen.dart; lib/features/game/views/custom_ocr_game_hub_screen.dart; pubspec.yaml, pubspec.lock; android/app/build.gradle.kts; android/app/src/main/AndroidManifest.xml.
- File mới: lib/features/learn/models/study_schedule.dart; lib/features/learn/services/study_schedule_service.dart; lib/features/learn/views/widgets/study_schedule_sheet.dart; test/flashcard_srs_test.dart, test/learning_goal_weakness_test.dart, test/study_schedule_test.dart.
- flutter pub get thành công; flutter analyze --no-pub lib test cuối đạt 0 issues; flutter test --no-pub toàn suite cuối đạt 123/123 PASS, 0 FAIL. Có test cô lập giữa hai tài khoản, JSON cũ, ghi đồng thời, lịch ôn, giới hạn 70%, lịch đến giờ và widget 360dp.
- Test vẫn có log font Baloo 2 và Supabase chưa khởi tạo từ suite cũ. Chưa build/QA notification thật trên Android. Lịch notification lưu UTC instant từ giờ địa phương; cần mở app/resume để cập nhật khi đổi múi giờ hoặc DST. UI đã thông báo giới hạn này.
- Git diff --check toàn repo còn lỗi trailing whitespace .agent/board.md dòng 4, file lead sở hữu, cần lead xử lý. Phạm vi source/config/test đã sửa sạch whitespace. Không chỉnh board hoặc docs. Chỉ T-28 đã commit; T-29..T-31 đang ở working tree để QA.
- Gửi qua herdr đến wA:p2 bị agent_blocked vì lead đang chờ phê duyệt tương tác. Lưu inbox theo PROTOCOL.
- Cập nhật sau khi nhận lệnh mở rộng Allowed Files: đã gửi thành công báo cáo tổng hợp đến wA:p2; đề nghị lead xử lý whitespace board.md dòng 4 và điều phối QA Android.

[BAO CAO tu dev1] 2026-12-13 — Bổ sung mục tiêu và gợi ý Tiếng Anh

- Người dùng yêu cầu vì thẻ mục tiêu hiện chỉ có Toán. Đã thêm mục tiêu Tiếng Anh mặc định 10 từ đúng/ngày, chỉnh được 5/10/15/20, đặt dưới phần Toán trong LearningGoalsCard.
- LearningProgressService ghi kết quả quiz theo ngày và tài khoản, đếm từ đúng khác nhau theo kết quả mới nhất, không cộng thêm khi lặp lại cùng từ, reset khi sang ngày mới. Kết quả lịch sử không có ngày không tự gán vào hôm nay.
- Gợi ý tiếng Anh nhóm từ đã kiểm tra theo chủ đề, tối thiểu 3 từ, ưu tiên tỷ lệ đúng dưới 70%; nếu làm tốt thì gợi ý ôn củng cố; nếu chưa đủ dữ liệu thì có đường vào học từ vựng. Điều hướng đến đúng category trong RandomFlashcardScreen và cập nhật sau quiz.
- RandomFlashcardScreen truyền category khi lưu kết quả để giữ đúng chủ đề của bài học.
- Sửa nhắc học để xét hoàn thành theo môn được chọn: Toán, Tiếng Anh hoặc cả hai; trước đây mọi môn đều dùng mục tiêu Toán.
- File sửa thêm trong đợt này: learning_progress_service.dart, learning_dashboard_screen.dart, random_flashcard_screen.dart, study_schedule_service.dart, views/widgets/study_schedule_sheet.dart, test/learning_goal_weakness_test.dart, test/study_schedule_test.dart. File mới test/english_learning_goals_test.dart.
- Kết quả cuối: flutter analyze --no-pub lib test 0 issues, flutter test --no-pub 137/137 PASS, diff --check các file trong phạm vi đạt.
- Log font Baloo 2/Supabase hiện có vẫn xuất hiện trong test, không gây thất bại. Chưa QA notification trên Android thật. Dữ liệu mục tiêu/ngày/chủ đề tiếp tục lưu cục bộ theo tài khoản trong SharedPreferences, chưa thêm đồng bộ cloud.
- Các thay đổi chưa commit.

## 2026-12-14 — Thiết kế lại Lộ trình học tập theo yêu cầu trực tiếp của người dùng

- Hợp nhất mục tiêu ngày, các bước học Toán/Tiếng Anh, ôn tập và thống kê vào LearnTab thông qua LearningDashboardScreen(embedded: true). Dashboard độc lập dùng cùng giao diện; nút trên header chuyển sang lịch học để tránh hai trang trùng vai trò.
- Thẻ Hôm nay có CTA ưu tiên môn chưa đạt mục tiêu; lộ trình mở tự do, không tự gán trạng thái hoàn tất. Giữ sửa mục tiêu từng môn, gợi ý chủ đề yếu, tổng vốn từ đã thuộc, ôn thẻ SRS và các đường vào học cơ bản/nâng cao. Thống kê cuối trang thu gọn mặc định ở LearnTab.
- Giữ Cobalt/Baloo 2; bỏ hai thẻ môn cũ và widget nút chỉ phục vụ các thẻ đó. Thống kê thích ứng chiều rộng/cỡ chữ. Dashboard cập nhật khi tiến độ thay đổi và bỏ kết quả tải cũ khi có lượt tải mới.
- File ứng dụng sửa: lib/features/learn/views/learn_tab.dart, lib/features/learn/views/learning_dashboard_screen.dart. Test mới: test/learning_path_design_test.dart (5 trường hợp: 360x640/390x844, cỡ chữ 1/1.3, chuyển CTA sau khi đạt mục tiêu Toán).
- Xác minh: flutter analyze --no-pub lib test 0 issues; flutter test --no-pub 142/142 PASS; git diff --check trong phạm vi đạt. Đã xem ảnh render Flutter test với Baloo 2; ảnh/log/font tạm nằm dưới build/learning-path (không đưa vào git).
- Chưa kiểm tra Android thật, không build APK, không commit/push; các thay đổi có sẵn của nhóm được giữ nguyên. Log cảnh báo font/Supabase có sẵn vẫn xuất hiện trong suite nhưng không làm test thất bại.

### Tinh chỉnh tiêu đề môn học
- Theo yêu cầu người dùng: thêm dải nền ngang AppColors.primary (#0047AB), bo góc 12dp, chữ và icon trắng cho tiêu đề Toán học/Tiếng Anh qua _subjectHeading trong learning_dashboard_screen.dart.
- Dart analyze file sửa: 0 issues; learning_path_design_test.dart: 5/5 PASS (360x640, 390x844, font scale 1/1.3); diff --check đạt. Đã cập nhật ảnh render trong build/learning-path. Không build APK/commit/push.

### Cân chỉnh độ hài hòa của lộ trình
- Dùng UI/UX Pro Max và Impeccable: đổi thẻ Hôm nay sang nền primaryLight, CTA primary; giữ dải tiêu đề Cobalt nhưng giảm chữ xuống 19sp và padding 8dp, mỗi môn nằm trên Material trắng bo 16dp. Thống nhất khoảng cách nhóm 20dp, nội dung 16dp, chữ bước 16sp/mô tả 13sp, mốc số 28dp.
- Chỉ chỉnh learning_dashboard_screen.dart, không thay đổi điều hướng hay logic tiến độ. Analyze file: 0 issues; hai suite learning_path_design_test.dart và learning_goal_weakness_test.dart: 13/13 PASS. Đã xem ảnh render 360dp; test phủ 360/390dp và font scale 1/1.3. Không build/commit/push.

### [BAO CAO tu dev1] Khôi phục vị trí Thống kê học tập
- Theo yêu cầu trực tiếp người dùng: nút biểu đồ trên header LearnTab mở màn Thống kê học tập riêng; bỏ thống kê khỏi cuối lộ trình giản lược. Nút lịch học vẫn ở cạnh tiêu đề Lộ trình.
- File sửa: learn_tab.dart, learning_dashboard_screen.dart, test/learning_path_design_test.dart. Bổ sung test thống kê độc lập ở 360dp, text scale 1.3; kiểm tra lộ trình không còn chứa thống kê.
- Analyze 3 file 0 issues; learning_path_design_test.dart + learning_module_test.dart 16/16 PASS; git diff --check đạt. Không commit/build APK/push.
- Herdr từ chối gửi báo cáo tới wA:p2: agent_blocked, requires interactive input. Lưu báo cáo ở đây theo PROTOCOL để lead ghi nhận.

### [BAO CAO tu dev1] 2026-12-14 — Bám sát đề tài OCR và quản lý học tập
- Theo yêu cầu trực tiếp người dùng, đổi nhãn Lộ trình học tập thành Kế hoạch & Tiến độ học tập. Rà soát lib không còn nhãn Lộ trình.
- LearnTab đưa quét OCR và nút Kho tài liệu & Tạo thẻ lên trước phần kế hoạch; mô tả OCR tập trung vào lưu tài liệu, tạo thẻ và ôn bằng trò chơi.
- LearningDashboardScreen ưu tiên thẻ ôn OCR trước mục tiêu/luyện tập Toán và Tiếng Anh. Khi chưa có thẻ đến hạn, mục ôn mở kho tài liệu để chọn tài liệu và tạo thẻ. Thống kê tiếp tục được mở từ nút biểu đồ ở header.
- Chỉ sửa source learn_tab.dart, learning_dashboard_screen.dart và test/learning_path_design_test.dart trong đợt này; bổ sung kiểm tra thứ tự OCR, mở kho từ LearnTab và mở kho khi chưa có thẻ ôn.
- Flutter analyze --no-pub lib test đạt 0 issues; toàn suite 145/145 PASS. Kiểm tra cuối riêng giao diện bằng font Baloo 2: 8/8 PASS, gồm 360x640 và 390x844, text scale 1.0/1.3. Analyzer 3 file sau chỉnh cuối 0 issues.
- Test toàn suite vẫn có log font/Supabase từ trước, không gây test thất bại. Chưa QA giao diện trên Android thật. Các thay đổi chưa commit.

### [BAO CAO tu dev1] 2026-12-15 — Màn tài liệu Toán riêng
- Theo yêu cầu trực tiếp người dùng, áp dụng Ponytail, UI/UX Pro Max và Frontend Design. Màn MathDocumentScreen trình bày đề OCR nguyên văn, xem ảnh gốc theo đúng tỉ lệ, nhập/lưu bài làm và cảnh báo trước khi bỏ thay đổi chưa lưu. Kế thừa Baloo 2 và AppColors.
- Kho tài liệu thêm bộ lọc Tất cả/Toán học/Tiếng Anh. Tài liệu Toán mở màn bài làm từ kho, sau khi quét/lưu, và cả lối tạo flashcard cũ. Dashboard không nhắc ôn flashcard của tài liệu Toán cũ; dữ liệu cũ vẫn giữ nguyên. Nhãn LearnTab và mô tả ôn tập phù hợp cả hai môn.
- Bài làm dùng SharedPreferences hiện có, tách theo tài khoản + documentId, được dọn khi xoá tài liệu. Chỉ lưu trên thiết bị; chưa đồng bộ bài làm lên cloud. Không cộng XP hoặc tự chấm lời giải khi lưu.
- File source sửa: lib/features/learn/models/scanned_document.dart; services/scanned_document_service.dart; views/math_document_screen.dart (mới), scanned_documents_screen.dart, scanned_document_detail_screen.dart, create_flashcards_from_doc_screen.dart, ocr_study_scanner_screen.dart, learning_dashboard_screen.dart, learn_tab.dart (các đường dẫn rút gọn cùng dưới lib/features/learn/).
- Test: test/math_document_test.dart (mới), test/ocr_subject_flow_test.dart, test/learning_path_design_test.dart. Bao phủ lọc/mở kho, giữ nguyên đề toán, không tạo flashcard, lưu/mở lại và tách theo tài liệu, huỷ thoát/thoát bỏ thay đổi, dọn bài làm khi xoá, bỏ nhắc ôn Toán cũ, cỡ chữ 2.0 với bàn phím ở 360x640/390x844/640x360/768x1024.
- Flutter analyze --no-pub lib test: 0 issues. Phân tích lần cuối 12 file sửa: 0 issues. Flutter test --no-pub toàn suite cuối: 154/154 PASS, log build/math-document-regression.log. Kiểm tra ảnh giao diện với font Baloo 2 thật ở 375x812: build/learning-path/math-document.png. git diff --check đạt.
- Chưa QA Android thật; test vẫn có log font/Supabase đã tồn tại, không làm fail suite. Chưa commit/build APK/push. HERDR_ENV trống nên lưu bàn giao tại inbox theo PROTOCOL, không gửi điều khiển Herdr ngoài môi trường phiên.

### [BAO CAO tu dev1] 2026-12-15 — Đồng bộ tương phản header và hộp xoá
- Theo ảnh người dùng: MathDocumentScreen đặt iconTheme và actionsIconTheme màu trắng trên AppBar Cobalt, khắc phục theme chung đặt icon tối ghi đè foregroundColor. Giữ tooltip và hành vi quay lại/xoá.
- ScannedDocumentDetailScreen đổi nút Xóa trong hộp xoá flashcard từ ElevatedButton đỏ sang TextButton, cùng kiểu Huỷ/Xóa của hộp xoá tài liệu Toán. Giữ bước xác nhận trước khi xoá.
- File sửa: lib/features/learn/views/math_document_screen.dart, lib/features/learn/views/scanned_document_detail_screen.dart, test/math_document_test.dart, test/scanned_document_detail_test.dart.
- Test mới kiểm tra màu icon kế thừa thực tế dưới AppBarTheme icon tối, quay lại, hai nút chữ của dialog, huỷ giữ thẻ và xác nhận xoá thẻ. Dart analyze 4 file: 0 issues; flutter test --no-pub 2 file: 12/12 PASS; git diff --check đạt.
- Chưa QA trực tiếp trên Android; chưa commit/build APK/push. Bàn giao tại inbox do phiên không có HERDR_ENV.

### [BAO CAO tu dev1] 2026-12-15 — Tiêu đề kế hoạch ngoài khung, viền trắng sáng
- Theo yêu cầu trực tiếp người dùng, đưa hàng tiêu đề Kế hoạch & Tiến độ học tập và nút kho tài liệu ra phía trên khung nội dung, cách khung 12dp. Khung giữ góc bo 20dp, thêm viền trắng 2dp và quầng sáng trắng nhẹ; nền trắng 80% để phân biệt với đường viền.
- Chỉ sửa lib/features/learn/views/learning_dashboard_screen.dart và test/learning_path_design_test.dart. Bổ sung kiểm tra tiêu đề nằm ngoài/phía trên khung và viền trắng 2dp; giữ các test thao tác lịch học, mở kho, mục tiêu, mở bài học và bố cục 360x640/390x844 với text scale 1.0/1.3.
- Dart analyze 2 file: 0 issues. Flutter test --no-pub test/learning_path_design_test.dart test/learning_module_test.dart: 19/19 PASS; dùng font Baloo 2 thực tế, đã xem ảnh build/learning-path/360.png. git diff --check đạt.
- Chưa QA trên Android thật; chưa commit/build APK/push. Bàn giao tại inbox theo PROTOCOL.

### [BAO CAO tu dev1] 2026-12-15 — Điều chỉnh kế hoạch theo ảnh mẫu cuối
- Theo ảnh mẫu làm rõ của người dùng: lịch học cá nhân, mục tiêu hôm nay và nút bắt đầu nằm ngoài khung trắng; chỉ hai phần Toán/Tiếng Anh nằm chung khung. Giữ tiêu đề và nút kho ở phía trên, ôn OCR tách phía dưới.
- Khung môn học nền trắng, viền trắng 2dp và bóng viền nhẹ; lịch học và ôn OCR cùng bo góc 20dp/viền xanh nhạt, icon kho đổi xanh Cobalt trên nền trắng. Các nút vẫn giữ vùng chạm phù hợp Android.
- Sửa learning_dashboard_screen.dart và learning_path_design_test.dart. Test khẳng định lịch/nút bắt đầu nằm ngoài và phía trên khung; khung giữ hai thanh tiến độ, viền trắng; giữ hồi quy thao tác lịch/mục tiêu/bài học/kho tài liệu.
- Analyze 2 file 0 issues; kiểm thử learning_path_design_test.dart + learning_module_test.dart 19/19 PASS. Kiểm tra cuối sau chỉnh màu/viền: learning_path_design_test.dart 9/9 PASS với font Baloo 2, 360x640/390x844 và text scale 1.0/1.3; git diff --check đạt. Ảnh xuất ở build/learning-path/360.png và 390.png.
- Chưa QA Android thật; chưa commit/build APK/push. Bàn giao inbox theo PROTOCOL.

### [BAO CAO tu dev1] 2026-12-16 — Icon Google loginwgg
- Theo yêu cầu người dùng, sao chép nguyên ảnh Downloads/loginwgg.png vào ImageFolder/loginwgg.png (44,399 byte, hash trùng). GoogleAuthButton dùng Image.asset thay chữ G và khung tròn giả lập, áp dụng cho cả LoginScreen và RegisterScreen qua widget dùng chung hiện có.
- Icon 24x24dp, BoxFit.contain, cacheWidth 96, ẩn semantics trang trí vì nút đã có nhãn. ImageFolder đã khai báo assets nên không sửa pubspec hay luồng OAuth.
- Analyze widget và 2 màn auth: 0 issues. flutter test --no-pub test/auth_session_restore_test.dart: 2/2 PASS. Xác nhận ảnh có trong build/unit_test_assets/ImageFolder/loginwgg.png. Chưa QA Android trực tiếp; chưa commit/build APK/push.

### [BAO CAO tu dev1] Màu tiêu đề theo thietke.txt
- Theo yêu cầu người dùng: đổi màu chữ Kế hoạch & Tiến độ học tập, Toán học, Tiếng Anh sang light-primary #002D77. Chỉ sửa hai vị trí style trong learning_dashboard_screen.dart (helper dùng chung cho hai môn).
- Analyze 0 issues; learning_path_design_test.dart 9/9 PASS; diff --check đạt. Không commit/build APK/push.
- Chưa gửi được Herdr wA:p2 do agent_blocked/requires interactive input; lưu bàn giao tại inbox theo PROTOCOL.

### [BAO CAO tu dev1] 2026-12-16 — Nhìn hình đoán từ trong Học tập theo mẫu Picture Guess
- Theo yêu cầu trực tiếp người dùng: RandomFlashcardScreen ở chế độ quiz dùng header gradient Cobalt, chỉ số câu/thời gian, khung ảnh trắng và một nút nghe yêu cầu, đáp án A–D dạng lưới 2x2 nền xanh nhạt. Không có Score/Hint. Nút Câu tiếp đổi thành Câu tiếp theo, câu cuối vẫn Hoàn thành.
- Ảnh giữ tỉ lệ và tự co theo chiều cao hữu dụng; nút tiếp ở đáy vùng SafeArea, phần ảnh/đáp án có thể cuộn khi thiếu chỗ. Khi text scale lớn, đáp án đổi thành một cột. Đồng hồ cập nhật riêng qua ValueNotifier, dừng khi hoàn thành, huỷ timer trong dispose.
- Giữ chặn chọn khi ảnh chưa sẵn sàng, trạng thái lựa chọn trung tính, không lộ đúng/sai giữa lượt, chỉ lưu kết quả cuối lượt; giữ luồng học 10 thẻ tiếp và trạng thái từ chưa thuộc.
- Sửa lib/features/learn/views/random_flashcard_screen.dart và test/basic_flashcard_quiz_test.dart. Test hồi quy làm đủ 10 câu, chọn sai không tăng thành thạo, lưu/mở lượt tiếp; thêm kiểm tra lưới 2x2, bốn đáp án và nút tiếp nằm trong viewport 360x640/390x844, không Score/Hint, chỉ một loa, cỡ chữ 1.8 không overflow.
- Dart analyze 2 file: 0 issues; flutter test --no-pub test/basic_flashcard_quiz_test.dart test/learning_goal_weakness_test.dart: 11/11 PASS; git diff --check đạt. Rà ảnh font Baloo 2 thật tại build/learning-path/english-quiz-360.png và english-quiz-390.png (ảnh câu hỏi trong fixture là logo hzt, không đổi dữ liệu ảnh sản phẩm).
- Test vẫn có log font/VocabSync từ hạ tầng test hiện có, không làm fail. Chưa QA Android thật; chưa commit/build APK/push. Bàn giao inbox theo PROTOCOL.

### [BAO CAO tu dev1] 2026-12-16 — Chuẩn nút hộp xác nhận theo mẫu số 2
- Người dùng chốt dùng mẫu 2: nút phụ dạng chữ màu trung tính, nút chính nền Cobalt/chữ trắng/in đậm, bo 12dp, vùng chạm tối thiểu 48dp. Thêm AppTheme.dialogCancelStyle/dialogConfirmStyle để các hộp dùng chung cùng bộ style.
- Áp dụng cho xác nhận thoát/tạm dừng ở Counting, Math Ops, Multiple Choice (các mode), Word Scramble, Math/English Crossword, Memory Match, Multiplication Table, Daily Checkin, Sudoku, Magic Words; cùng xác nhận làm lại Sudoku, cảnh báo hint Magic Words và nút tạm dừng Math Bubbles. Giữ nguyên callback điều hướng/timer/lưu dữ liệu.
- Hộp xoá tài liệu Toán và tài liệu trong kho hỏi “Bạn có chắc muốn xoá file này không?”, nút Huỷ dạng chữ và Xác nhận nền xanh. Xoá flashcard dùng cùng cặp Huỷ/Xác nhận; cảnh báo bỏ bài làm dùng cùng style.
- Source sửa: lib/core/theme/app_theme.dart; lib/features/learn/views/{counting_lesson_screen,math_ops_lesson_screen,math_document_screen,scanned_document_detail_screen}.dart; lib/features/game/views/{multiple_choice_game_screen,word_scramble_game_screen,math_crossword_game_screen,english_crossword_game_screen,memory_match_game_screen,multiplication_table_game_screen,daily_checkin_game_screen,sudoku_game_screen,magic_words_game_screen,math_bubbles_game_screen}.dart.
- Test cập nhật: test/math_document_test.dart, test/scanned_document_detail_test.dart cho một TextButton + một ElevatedButton và nhãn Xác nhận. test/basic_flashcard_quiz_test.dart cuộn tới đáp án cuối trước kiểm tra hiển thị, tránh lỗi đo bố cục khi full suite dùng font fallback Ahem khác font Baloo 2 trong QA ảnh.
- Flutter analyze --no-pub lib test: 0 issues. Flutter test --no-pub toàn suite: 226/226 PASS; log build/dialog-actions-regression.log. git diff --check đạt. Log font/VocabSync/Supabase hiện có không làm fail suite.
- Chưa QA Android thật; chưa commit/build APK/push. Lưu báo cáo inbox theo PROTOCOL.

### [BAO CAO tu dev1] 2026-12-16 — Nút đánh giá flashcard không đổi trạng thái hàng loạt
- Nguyên nhân: ScannedDocumentDetailScreen dùng một bool _isReviewing cho toàn bộ danh sách; lưu một thẻ làm mọi nút Cần ôn lại/Đã thuộc cùng disabled và chạy chuyển màu.
- Đổi sang Set<String> theo card.id. Chỉ khoá nút đánh giá và sửa/xoá của thẻ đang lưu, thẻ khác tiếp tục thao tác được. Thêm ValueKey theo id cho mỗi hàng để giữ đúng trạng thái widget khi danh sách lọc/xoá thay đổi. Giữ hàng đợi ghi SRS có sẵn trong CustomFlashcardService, không đổi service hay schema.
- Sửa lib/features/learn/views/scanned_document_detail_screen.dart và test/scanned_document_detail_test.dart. Ca hồi quy dùng store chậm giữ lần ghi SRS chưa hoàn tất: tái hiện thất bại trước sửa do thẻ thứ hai cũng bị khoá; sau sửa bấm tiếp thẻ thứ hai được, hai kết quả lưu riêng đúng một lần, nút hoạt động lại khi lưu xong.
- Dart analyze 2 file: 0 issues. flutter test --no-pub test/scanned_document_detail_test.dart test/flashcard_srs_test.dart: 6/6 PASS, bao gồm kiểm tra lịch ôn 1/3/7 ngày và ghi đồng thời. git diff --check đạt.
- Chưa QA trên Android thật; chưa commit/build APK/push. Lưu bàn giao tại inbox theo PROTOCOL.

### [BAO CAO tu dev1] 2026-12-16 — GitHub Actions chạy lại và đối chiếu local
- Theo yêu cầu người dùng “cho git action test và báo lỗi lead nếu có”, đã kích hoạt chạy lại job lỗi Flutter CI qua GitHub connector. Run 49239144712, attempt 2, PR #1, nhánh ci/flutter-checks, head 85a20b73f18bd70dc735e13231fcd5bc465e0dc8. Link: https://github.com/vancuon1614/Hoczita/actions/runs/49239144712/attempts/2
- Kết quả GitHub Actions: Set up Flutter PASS; Install dependencies PASS; Analyze PASS; Run tests FAIL, 84 PASS / 1 FAIL. Job 153347435569.
- Ca lỗi: test/gamification_xp_sync_test.dart — ProfileTab reactively displays Level and XP bar from XpService.notifier. Assertion: “Progress bar value, minValue, and maxValue must be valid numbers. value: 0 trên 100 XP”. Đây là mã cũ trên nhánh CI.
- Bản sửa đã có trong commit local 38a3886 (fix T-24). ProfileTab hiện chỉ đưa chi tiết XP vào semanticsLabel, không còn semanticsValue không hợp lệ. Đối chiếu bản local hiện tại: flutter analyze --no-pub lib test 0 issues; flutter test --no-pub toàn suite 227/227 PASS. Log build/lead-ci-local-analyze.log và build/lead-ci-local-tests.log.
- Cần lead ghi nhận: cập nhật nhánh/PR CI bằng mã đã sửa để Actions kiểm tra bản mới. Nhánh local ban-tam-thoi đang ahead origin 16 commit, có nhiều sửa đổi chưa commit; lần Actions này không bao gồm chúng. Không sửa source, không commit/push/build APK trong lượt kiểm tra này.
- Không gửi trực tiếp Herdr vì HERDR_ENV trống, skill Herdr yêu cầu chạy trong pane có HERDR_ENV=1. Lưu inbox dev1 theo mục 4 PROTOCOL để lead tiếp nhận; không tuyên bố đã gửi trực tiếp.

### [BAO CAO tu dev1] 2026-12-17 — Android E2E: tài khoản Supabase bị xóa
- Người dùng đã cho phép chạy debug/build APK bằng yêu cầu “làm luôn”, sau đó yêu cầu tiếp tục. Đã build và cài app-debug.apk lên Pixel_9_Pro_XL, Android 15/API 35, 1344x2992, density 480, font scale 1.0. Build thành công; còn cảnh báo tương thích KGP tương lai của flutter_tts, không chặn build.
- Dùng ba tài khoản tạm riêng có tiền tố qa-deleted-session-, đăng nhập qua UI thật và kiểm tra ID phiên Android trùng tài khoản tạm trước khi xóa bằng Supabase Admin API.
- 3/3 ca PASS: đóng app rồi xóa tài khoản và mở lại; đưa app về nền rồi xóa tài khoản và resume; xóa tài khoản khi app đang mở rồi đợi 33 giây. Cả ba đều hiện Đăng nhập/Đăng ký, không còn nút Back về route cũ và không còn auth-token trong FlutterSharedPreferences. Đăng nhập tài khoản mới sau forced logout cũng về Main thành công.
- Minh chứng: build/deleted-session-result-{reopen,resume,foreground}.json và build/deleted-session-{reopen,resume,foreground}-after.png. Helper kiểm thử tạm nằm trong build/ được ignore. Không sửa thêm source ứng dụng/test dự án; git diff --check phạm vi auth PASS. Kết quả analyze 0 issues và full suite 227/227 trước đó giữ nguyên, không tuyên bố chạy lại toàn suite trong lượt E2E.
- Cleanup xác minh cả ba Auth user trả HTTP 404, public.profiles đều [], mật khẩu tạm trong state file đã được xóa. Đã khôi phục bộ gõ Telex ban đầu của emulator sau khi tạm dùng Gboard English để tránh chuyển đổi chuỗi ss trong email. Chưa kiểm tra trên điện thoại vật lý; không commit hoặc git push.
- HEAD khi kiểm tra: 00183a7; auth_sync_listener.dart/main.dart và test/deleted_account_session_test.dart vẫn là thay đổi chưa commit. Bàn giao để lead/T3 ghi nhận E2E Android emulator PASS, tách biệt với QA thiết bị vật lý.
