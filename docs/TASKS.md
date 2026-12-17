# DANH SÁCH NHIỆM VỤ KỸ THUẬT (`TASKS.md`)

> **Quản lý bởi:** Technical Lead & Code Reviewer  
> **Cập nhật lần cuối:** 2026-12-07  
> **Quy ước mức độ:** `Critical` → `High` → `Medium` → `Low`  
> **Trạng thái:** `TODO` | `IN_PROGRESS` | `IN_REVIEW` | `DONE`

---

## TÓM TẮT TRẠNG THÁI BACKLOG (Cập nhật theo Git `873bb02` & `ponytail-review` 2026-12-11)

| Mã | Nhiệm vụ | Mức độ | Owner | Trạng thái | Ghi chú thực tế (đối chiếu Git) |
| :--- | :--- | :---: | :---: | :---: | :--- |
| **T-01** | Sửa crash `RandomFlashcardScreen` (`BUG-L01`) | `Critical` | `Dev T1` | `DONE` | Commit `86578cc` + `flashcard_regression_test.dart`. |
| **T-02** | Gắn nút mở `LearningDashboardScreen` (`BUG-L02`) | `Critical` | `Dev T1` | `DONE` | Đã gắn trên header `LearnTab` (`>= 48dp`). |
| **T-03** | Vá bảo mật JWT `chat-tutor` & sửa schema `chat_history` (Mục 1, 2) | `Critical` | `T3` | `DONE` | Đã vá JWT `Authorization`/`getUser`, sửa insert `chat_history`, thêm quota 30/ngày (`20261211_chat_quota_limit.sql`); `uiux` xác nhận PASS. |
| **T-04** | Dọn dấu vết công ty & tài liệu lạc đề (Mục 3, 8) | `Critical` | `T3` + `dev1` | `DONE` | Đã đổi `vn.childstudy.app`, xóa `KIEN_TRUC_HE_THONG.md`, viết lại `README.md`, xóa `vanncuong`/`nks.`/`driver` & `NKS SCRMAI API`. |
| **T-05** | Cô lập cache `SharedPreferences` theo `userId` | `High` | `Dev T1` | `DONE` | Đã tách key theo `userId`/`demo`/`guest`; test pass. |
| **T-06** | Reset tiến độ Toán theo ngày & refresh `LearnTab` | `High` | `Dev T1` | `DONE` | Đã thêm `computeDailyCorrectCount` & `progressVersion`. |
| **T-07** | Bộ lọc `AdvancedFlashcardScreen` (`BUG-L05`) | `High` | `Dev T1` | `DONE` | Commit `86578cc` (cache `v2`, suy luận CEFR, `jumpToPage(0)`). |
| **T-08** | UUID `document_id` + nối `OcrPreprocessor` + vá OCR dialogs | `High` | `Dev T5` | `DONE` | Commit `ff5f340` & `873bb02` (`OcrPreprocessor`, 3 dialog `StatefulWidget`, sửa overflow 42px). |
| **T-09** | Hợp nhất Gamification Phương án A (`ADR-06`) | `High` | `dev2` | `DONE` | Cộng EXP từ `GameScoreSyncService` (`1⭐=10,2⭐=15,3⭐=25`) & bài học Toán (`+10 XP`) + `Lv.X`/XP trên `ProfileTab` + `gamification_xp_sync_test.dart` pass. |
| **T-10** | Đồng bộ màu sắc cụm OCR & Dashboard | `High` | `Dev T5` | `DONE` | Đã sửa tương phản chữ, AppBar nền xanh & WCAG AA (`2c94384`). |
| **T-11** | Sửa UX/memory leak luồng OCR → Flashcard | `Medium` | `Dev T1` | `DONE` | Đã sửa hầu hết + thêm quản lý sửa/xóa/ảnh/ghi chú thẻ. |
| **T-12** | Xóa 5 file dead code + `video_player` + `m03/m04` (Mục 6, 7) & OCR game (Mục 9, 10) | `Medium` | `dev1` + `T1` | `DONE` | Đã xóa 5 file dead code, gỡ `video_player`, sửa alias `M02/M03/M04`, bỏ `Random(42)` + khóa `_isCompleting` ở OCR game (`custom_ocr_game_hub_test.dart` 2/2 pass). |
| **T-13** | Đưa `Sudoku` qua `GameScoreSyncService` + nút âm thanh | `Medium` | `Dev T5` | `DONE` | Commit `a7b3e24` & `4d62de6` (`Sudoku` qua `saveScoreParallel`, sửa overflow 37px & nút loa 44dp). |
| **T-14** | Sửa lỗi thiết kế & UX `Picture Guess` và `Word Scramble` | `High` | `Dev T5` | `DONE` | Commit `06b9d1e`, `d9b45ff` + widget tests. |
| **T-15** | Timer đếm xuôi, Thang điểm chống lạm phát & Auto-end 10p (`ADR-08`) | `High` | `Dev T5` | `DONE` | Commit `06b9d1e`, `719e576` + `game_rating_logic_test.dart`. |
| **T-16** | Tự động thoát ứng dụng khi treo không tương tác `>= 15 phút` (`ADR-09`) | `Medium` | `dev2` | `DONE` | Đã tạo `app_inactivity_guard.dart` bọc tại `lib/main.dart` (Android-only `SystemNavigator.pop()`) + `app_inactivity_guard_test.dart` pass. |
| **T-17** | Sửa độ tương phản màu sắc (WCAG 2.1 AA) màn hình chọn Mode | `High` | `Dev T5` | `DONE` | Commit `2c94384` (đã sửa 5 mini-games). |
| **T-18** | Kiểm thử toàn bộ hệ thống chức năng (Static + Unit/Widget + Android E2E) | `High` | `dev2` + `uiux` | `DONE (Auto) / E2E NOT RUN` | `pubspec.lock` sạch `video_player`, `flutter analyze lib test` **0 issues**, `flutter test` **78/78 PASSED**; chỉ còn bước kiểm thử tay E2E trên máy Android thật. |
| **T-19** | Polish Accessibility từ review T3 (`profile_tab` & `app_inactivity_guard`) | `Low` | `dev1` | `DONE` | Thêm `semanticsLabel`/`semanticsValue` + chữ `12px` cho thẻ XP; bổ sung reset idle theo bàn phím/focus/accessibility + 3 test case mới (`7/7` pass, `0` analyze issues). |
| **T-20** | Căn giữa ô nhập và ô đáp án trong `Word Scramble` | `Medium` | `dev1` | `DONE` | Đã căn giữa cả 2 hàng ô (`YOUR ANSWER` & `AVAILABLE LETTERS`) + thêm widget test trong `word_scramble_design_test.dart`. |
| **T-21** | Test `Word Scramble` toàn bộ 12 chủ đề / từ dài (kiểm tra đẩy nút, che khuất, overflow) | `Medium` | `uiux` | `DONE (Phát hiện lỗi)` | `0/360` overflow, căn giữa `T-20` đạt 100%; **NHƯNG** 12 từ 9–10 chữ bị wrap 4 hàng và cụm nút `Hint/Reset/Submit` bị đẩy khuất đáy ở `360×640` (`120/120`), `360×740` (`30/120`), `390×844` (`18/120`) do `_buildHintCard` khóa sàn `330dp`. |
| **T-22** | Thu gọn box từ dài `Word Scramble`, hết khuất nút & trả về thứ tự chuẩn | `Medium` | `dev1` | `DONE` | Đã thu gọn ô từ `>= 9` chữ về 1 hàng, co giãn `_buildHintCard` để `Hint/Reset/Submit` luôn trong viewport (`360×640` → `390×844`), và gỡ cờ thử nghiệm tạm `debugLongestFirstTrial` trả về `GameContent.getWordScrambleWords()`. |
| **T-23** | Commit cục bộ toàn bộ thay đổi & Deploy Supabase (`db push` + `chat-tutor`) | `Critical` | `dev1` | `DONE` | Đã commit `7ac751e` + `e17d621` và push lên `origin/main`; áp dụng `20261211_chat_quota_limit.sql`, deploy `chat-tutor` thành công và kiểm chứng live trả **HTTP `401`** khi thiếu JWT. |
| **T-24** | Cập nhật giao diện Hồ sơ / Sửa hồ sơ / Đổi mật khẩu theo mẫu HTML (commit `71fc210`, `38a3886`) | `Medium` | `dev1` + `uiux` | `DONE` | `uiux` nghiệm thu **100% PASSED** (`0` analyze issues, **85/85 PASSED**); `dev1` đã commit cục bộ `38a3886`, working tree sạch (chỉ còn `supabase/.temp/*`). |
| **T-25** | Cập nhật file Word `.docx` Báo cáo tốt nghiệp theo tiến độ đến `38a3886` | `High` | `docs` (T4) | `DONE` | Đã tạo `BaoCaoTN_NguyenVanCuong_Full_2026-12-12.docx` (từ bản `2026-12-08`): `14.349` từ, `28` bảng, `7` media, `0` từ khóa công ty; giữ `23` `[THIẾU MINH CHỨNG]` & `12` `[CHỜ ĐO]`; không sửa file trong repo. |
| **T-26** | Kiểm thử hồi quy toàn bộ hệ thống hiện tại (bao gồm `chat_offline_ui_test.dart` & `chat-tutor`) | `High` | `dev1` (T1) | `DONE` | `flutter analyze lib test` **0 issues**, `flutter test` **88/88 PASS**; diff `chat-tutor/index.ts` giữ nguyên JWT/quota/history (lưu ý `503` nếu tắt Gemini mà thiếu `OPENAI_API_KEY`); chưa có thiết bị Android kết nối. |
| **T-27** | Nâng cấp luồng OCR: chọn môn sau OCR, `CustomOcrGameHubScreen` Toán (4 chế độ), chống trùng tiêu đề | `High` | `dev1` (T1) + `uiux` (T3 QA) | `DONE` | `uiux` nghiệm thu **PASS**: `flutter analyze lib test` **0 issues**, `flutter test` **113/113 PASS**; UI/UX `360–390dp` & WCAG AA (>8.5:1) ĐẠT; 3 lưu ý `Low` không chặn; migration `20261213_scanned_document_unique_title.sql` an toàn (cần check trùng trước khi apply Production). Chưa commit cục bộ. |
| **T-28** | Chốt nền trước đợt mới: commit cục bộ `T-27` (giữ `chat-tutor/index.ts` & `supabase/.temp/*` ngoài commit) | `High` | `dev1` (T1) | `DONE` | Đã tạo checkpoint commit cục bộ `a36a65c` sạch sẽ cho cụm `T-27`. |
| **T-29** | **[Điểm 2]** Trạng thái *Đã thuộc / Cần ôn* & Ôn tập ngắt quãng nhẹ (Leitner SRS) cho Flashcard OCR | `High` | `dev1` (T1) + `uiux` (T3 QA) | `DONE` | `uiux` QA **PASS** (`0` analyze issues, **123/123 PASS**); tương thích JSON cũ, cô lập `userId`, overlay cloud, +4h / +1/+3/+7 ngày, UI `360–390dp` & WCAG AA ĐẠT. Chưa commit cục bộ. |
| **T-30** | **[Điểm 3]** Mục tiêu học trong ngày tùy chỉnh & Phân tích điểm yếu theo chủ đề | `High` | `dev1` (T1) + `uiux` (T3 QA) | `DONE` | `uiux` QA **PASS** (`123/123 PASS`): mục tiêu 10–50 câu, điểm yếu `< 70%` từ 3 câu, cô lập `userId`, vá offline ID `doc_<micros>_<counter>` ở `scanned_document_service.dart`. Chưa commit cục bộ. |
| **T-31** | **[Điểm 1]** Lịch học cá nhân & Local Notification Android (**Phương án 2**: `flutter_local_notifications` + `timezone`) | `High` | `dev1` (T1) + `uiux` (T3 QA) | `DONE` | `uiux` QA **PASS** (`123/123 PASS`): cấu hình Android đầy đủ (`desugaring 2.1.4`, `POST_NOTIFICATIONS`, boot receiver, `inexactAllowWhileIdle`, hủy ID `4501..4507`, no-op test); UI `360–390dp` ĐẠT. Chưa commit cục bộ & cần test notification Android thật. |
| **T-32** | Nâng cấp Flashcard Cơ Bản Tiếng Anh: lượt 10 thẻ → trắc nghiệm nhìn hình đoán từ + lưu *Chưa thuộc* | `Medium` | `dev1` (T1) + `uiux` (T3 QA) | `DONE` | `uiux` QA **PASS** (`0` analyze issues, **126/126 PASS**, `360×640` & `390×844`): đạt 7/7 tiêu chí (lượt 10 thẻ, khóa quiz/đáp án khi ảnh chưa sẵn sàng, `ADR-07`, lưu *Chưa thuộc* theo `userId` & loại khỏi tiến độ đã học, WCAG AA). Chưa commit cục bộ. |
| **T-33** | Bổ sung mục tiêu Tiếng Anh (`5/10/15/20` từ/ngày), gợi ý chủ đề yếu & nhắc học theo môn | `High` | `dev1` (T1) + `uiux` (T3 QA) | `DONE` | `uiux` QA **PASS 100%**: `0` analyze issues, toàn bộ test `T-33` PASS (mục tiêu `5/10/15/20` theo `userId`, gợi ý chủ đề yếu `>= 3` từ & `< 70%`, điều hướng `selectedCategory`, `isGoalCompleted` theo Toán/Anh/Cả hai). Chưa commit cục bộ. |
| **T-34** | Hợp nhất & polish UI/UX Lộ trình học tập vào `LearnTab` qua `LearningDashboardScreen(embedded: true)` | `High` | `dev1` (T1) + `uiux` (T3 QA) | `DONE` | `uiux` re-test **PASS 100%**: `flutter analyze --no-pub lib test` **0 issues**, `flutter test --no-pub` **142/142 PASS, 0 FAIL** (đã hết overflow `12px` ở `360×640` text scale `1.3`). Chưa commit cục bộ. |
| **T-35** | Bản giản lược Lộ trình học tập (`ExpansionTile` Bài học Toán/Anh, bỏ tagline/số liệu lặp thẻ Hôm nay) | `Medium` | `dev1` (T1) + `uiux` (T3 QA) | `DONE` | `uiux` QA **PASS 100%**: `flutter analyze --no-pub lib test` **0 issues**, `flutter test --no-pub` **143/143 PASS, 0 FAIL** (`360×640` & `390×844` text scale `1.0/1.3`, đóng/mở `ExpansionTile`, WCAG 2.1 AA đạt). Chưa commit cục bộ. |
| **T-36** | Cập nhật Phiếu theo dõi tiến độ sang bản đúng `BM 05` khớp toàn bộ hệ thống & báo cáo | `High` | `docs` (T4) | `DONE` | Đã tạo `C:\Users\nguye\Downloads\BM 05 - Theo doi tien do - 08-07 den 20-12-2026.docx` (kiểm chứng XML PASS 100%: giữ mã `BM05` & định dạng gốc `<w:br/>` `11pt`, sửa đủ 15 dòng `2026 đến`, cập nhật chuẩn 7 tuần `4, 7–10, 12–13`, không sửa file trong repo). |
| **T-37** | Cập nhật cuốn Báo cáo tốt nghiệp Word `.docx` lên tiến độ `T-27`..`T-36` (`143/143 PASS`) | `High` | `docs` (T4) | `DONE` | Đã tạo `BaoCaoTN_NguyenVanCuong_Full_2026-12-15.docx` (từ bản `2026-12-12`): `14.900` từ, `28` bảng, `7` media, `0` từ khóa công ty, giữ `23` `[THIẾU MINH CHỨNG]` & `12` `[CHỜ ĐO]`; không sửa file trong repo. |
| **T-38** | Gợi ý đáp án tự động OCR Toán 1 dòng + Thiết kế lại *Kế hoạch & Tiến độ học tập* vào 1 khung thống nhất | `High` | `dev1` (T1) + `uiux` (T3 QA) | `DONE` | `uiux` QA **PASS 100%**: `flutter analyze --no-pub lib test` **0 issues**, `flutter test --no-pub` **206/206 PASS, 0 FAIL**; `_IntegerMathParser` (`BigInt`, ưu tiên phép tính/ngoặc, chia 0/dư trả `null`), `math_document_screen.dart` không tự lưu/không ghi đè, và 1 khung `study-plan-card` (WCAG AA `>= 4.5:1`, không overflow `360/390dp` scale `1/1.3`) đều ĐẠT. Chưa commit cục bộ. |
| **T-39** | Áp dụng mẫu `thietke.txt` vào khung *Kế hoạch & Tiến độ* + CTA mở menu chọn môn + fix overflow `TopicSelectionSheet` | `Medium` | `dev1` (T1) + `uiux` (T3 QA) | `DONE` | `uiux` QA **PASS 100%**: `0` analyze issues, **210/210 PASS**; CTA `journey-continue` mở 4 lựa chọn, nút edit mục tiêu `48×48dp` trong `_subjectHeading`, WCAG AA `> 8.5:1`, dữ liệu thực, `TopicSelectionSheet` hết overflow `360/390dp` scale `1.0/1.3`. Chưa commit cục bộ. |
| **T-40** | Fix luồng đăng ký trùng email vẫn gửi email xác nhận (RPC `check_email_exists`) | `High` | `dev2` (T5) + `uiux` (T3 QA) | `DONE` | `uiux` QA **PASS 100%**: `210/210 PASS`; RPC `check_email_exists` (`SECURITY DEFINER`, `search_path` cố định, validate `<= 254`, chỉ trả boolean) chặn trước cả email đã/chưa confirm + fallback `identities.isEmpty` + thông báo thân thiện. Chưa commit cục bộ. |
| **T-41** | Kiểm thử hồi quy toàn bộ hệ thống sau đợt dọn `ios/`, cập nhật `app_theme`, `auth_sync_listener` & 11 màn mini-game | `High` | `uiux` (T3) | `DONE` | `uiux` QA **PASS 100%**: `flutter analyze --no-pub lib test` **0 issues**, `flutter test --no-pub` **227/227 PASS, 0 FAIL**; dọn `ios/` + `flutter_ci.yml`, `app_theme` + 11 mini-game (`48dp`, WCAG AA), `auth_sync_listener` + `deleted_account_session_test.dart` đều ĐẠT. Chưa có máy Android kết nối (`E2E: NOT RUN`). |
| **T-42** | Xử lý phiên đăng nhập khi tài khoản Supabase bị xóa (`getUser` mở app/resume/30s foreground) | `High` | `dev1` (T1) + `uiux` (T3 QA) | `DONE` | `dev1` sửa `auth_provider.dart`, `login_screen.dart` (đã vào `00183a7`), `auth_sync_listener.dart`, `main.dart` & thêm `test/deleted_account_session_test.dart` (13 ca mới): giữ phiên khi offline/503, refresh JWT hết hạn, chặn stale response, reset stack về Login & đăng nhập lại về Main; `0` analyze issues, **227/227 PASS** (đã qua QA `T-41`). Chưa commit phần listener/main/test. |
| **T-43** | Android E2E luồng tài khoản bị xóa trên `Pixel_9_Pro_XL` (Android 15/API 35) | `High` | `dev1` (T1) | `DONE` | **3/3 PASS** trên `Pixel_9_Pro_XL` (`1344×2992`, density `480`, font `1.0`): cold restart, background→resume, foreground đợi `33s` đều về Login/Register, không Back route cũ, xóa `auth-token` local, đăng nhập lại về Main PASS; đã dọn 3 tài khoản tạm (`Auth 404` / `profiles []`). Minh chứng: `build/deleted-session-result-*.json` & `*-after.png`. Chưa QA điện thoại vật lý. |
| **T-44** | Chụp bộ ảnh màn hình Hình 4.1–4.5+ & E2E giao diện chính trên `Pixel_9_Pro_XL` (Android 15) | `High` | `uiux` (T3) | `DONE` | Đã chụp đủ **8 ảnh thật** `1344×2992` tại `build/report-screenshots/` (`hinh_4_1_login.png` → `hinh_4_6b_schedule.png`); E2E Android 15 **PASS** (`logcat 0 FlutterError / 0 overflow / 0 crash`). |
| **T-45** | Đo thực nghiệm OCR `CER/WER` trên 24 ảnh mẫu (3 điều kiện, trước & sau `OcrPreprocessor`) qua ML Kit trên `Pixel_9_Pro_XL` | `High` | `dev1` (T1) | `DONE` | **144 lượt ML Kit Latin `16.0.1` thật** trên Android 15 `Pixel_9_Pro_XL` (24 ảnh tổng hợp × 3 trials/mode, audit 144 điểm PASS): Macro CER `17.07% → 16.35%`, WER `37.50% → 36.67%`, Time `114.13 → 228.76ms`; Micro CER `8.99%`; minh chứng tại `build/ocr-benchmark/ocr_cer_wer_summary.md` & `ocr_cer_wer_results.json`. Đã khôi phục APK & giải phóng ADB. |
| **T-46** | Cập nhật trực tiếp `BaoCaoTN_NguyenVanCuong_BanTam.docx` với `T-38`..`T-45` (`227/227 PASS`, 8 ảnh Android 15 & bảng OCR CER/WER) | `High` | `docs` (T4) | `DONE` | Đã ghi trực tiếp vào 1 file duy nhất `BaoCaoTN_NguyenVanCuong_BanTam.docx`: `16.218` từ, `26` bảng (gồm Bảng 4.6 & 4.7 OCR CER/WER), `15` media (gồm 8 ảnh Android 15 thật Hình 4.1–4.6), `4/4` tóm tắt chương, `0` từ khóa công ty, **`0` `[CHỜ ĐO]`**, **`0` `CHÈN ẢNH`** (còn `12` `[THIẾU MINH CHỨNG]` máy vật lý/khảo sát & `1` `[THIẾU TÀI LIỆU]`). Không tạo file mới, không sửa repo. |
| **T-47** | Kiểm thử toàn bộ hệ thống khớp `.github/workflows/flutter_ci.yml` & soát cấu hình GitHub Actions | `High` | `uiux` (T3) | `DONE` | `uiux` QA **PASS 100%**: `flutter_ci.yml` ĐẠT (Flutter `3.47.5`, `pull_request [main]` + `workflow_dispatch`, `contents:read`); chạy sạch font Ahem mặc định: `0` analyze issues, **227/227 PASS**, `git diff --check` exit 0. |
| **T-48** | Commit đợt `T-29`..`T-42` + `flutter_ci.yml` & Push lên `origin/main` kích hoạt GitHub Actions | `High` | `dev1` (T1) | `DONE` | Đã commit `91db688` và push sạch lên `origin/main` & `origin/ban-tam-thoi` (không force, giữ `chat-tutor/index.ts` & `supabase/.temp/*` ngoài commit). **GitHub Actions CI (`runs/49991128007`): `SUCCESS`, `227/227 PASS`, `0` analyze issues** (khớp 100% local & `T-47`). Từ nay áp dụng quy trình Tiền kiểm qua PR. |
| **T-49** | Tạo bộ Slide PowerPoint bảo vệ đồ án `.pptx` từ sản phẩm thực tế hiện tại | `High` | `docs` (T4) | `DONE` | Đã tạo `Slide_BaoVe_HocZiTa_NguyenVanCuong.pptx` (`2,75 MB`): kiểm chứng `python-pptx` PASS 100% (`13` slide `16:9`, Cobalt `#0047AB`/`#F8FAFC`, nhúng đủ 8 ảnh Android 15 thật đúng tỉ lệ `1344×2992`, `13/13` slide có Speaker Notes `0:00–10:00`, `0` từ khóa công ty, không sửa repo/`.docx`). |
| **T-50** | Thiết lập ràng buộc phạm vi tuyệt đối Chatbot HocDi (chỉ Toán cấp 1 & Tiếng Anh sơ cấp 1 theo `ADR-12`) | `High` | `dev1` (T1) + `uiux` (T3 QA) | `DONE` | `uiux` QA **PASS 100%**: `0` analyze issues, **365/365 PASS**, `git diff --check` exit 0; đủ 3 lớp `ADR-12` (đúng 2 câu mẫu, chặn trước offline & trước quota/LLM, `temperature: 0.3`, chống bypass Unicode/CJK/XML/INST, giữ `GEMINI_ENABLED`). Chờ lệnh push nhánh phụ/PR & deploy `chat-tutor`. |
| **T-51** | Push nhánh phụ `feat/chat-scope-guard` mở PR vào `main` (tiền kiểm CI) & Deploy lại `chat-tutor` lên Supabase Production | `High` | `dev1` (T1) | `IN_PROGRESS` | Đã có xác nhận người dùng: tách nhánh phụ `feat/chat-scope-guard` (KHÔNG push thẳng `main`), commit `T-50` + `ADR-12`, push nhánh phụ mở PR vào `main` chờ `Flutter CI / Analyze and test` xanh, và deploy `chat-tutor` kèm kiểm chứng live HTTP `401`. |

---

## GIAI ĐOẠN 1: LỖI CRITICAL (BẮT BUỘC XỬ LÝ TRƯỚC)

### [T-01] Sửa crash runtime khi mở `RandomFlashcardScreen` (`BUG-L01`)
- **Mức độ:** `Critical` | **Trạng thái:** `TODO`
- **File liên quan:** `lib/features/learn/views/random_flashcard_screen.dart` (L61–L87)
- **Yêu cầu:** Không gọi `precacheImage(..., context)` bên trong `initState()` thông qua `_generateMoreCards(10)`. Chỉ gọi precache trong `addPostFrameCallback` / sau khi widget đã hoàn tất `initState`.
- **Tiêu chí nghiệm thu (AC):**
  - Mở Flashcard Cơ Bản từ `LearnTab` → chọn bất kỳ chủ đề nào → không ném exception `dependOnInheritedWidgetOfExactType`.
  - Lật thẻ, chuyển trang, tải thêm thẻ hoạt động mượt mà; có widget test bao phủ khởi tạo màn hình.

### [T-02] Gắn điều hướng cho `LearningDashboardScreen` & lối vào nhanh Kho tài liệu OCR (`CRIT-02` / `BUG-L02`)
- **Mức độ:** `Critical` | **Trạng thái:** `TODO`
- **File liên quan:** `lib/features/learn/views/learn_tab.dart`, `lib/features/learn/views/learning_dashboard_screen.dart`, `lib/features/learn/views/scanned_documents_screen.dart`
- **Yêu cầu:** Thêm nút/card truy cập trực tiếp **Dashboard Tiến Độ Học** và **Kho Tài Liệu OCR** trên `LearnTab` (và tùy chọn trên `ProfileTab`).
- **Tiêu chí nghiệm thu (AC):**
  - Từ `LearnTab` chạm 1 bước mở được `LearningDashboardScreen` và `ScannedDocumentsScreen`.
  - `LearningDashboardScreen` hiển thị đúng số tài liệu, flashcard, streak, XP/Level và biểu đồ 7 ngày.

### [T-03] Vá bảo mật Edge Function `chat-tutor` & sửa schema `chat_history` (`CRIT-03`)
- **Mức độ:** `Critical` | **Trạng thái:** `TODO`
- **File liên quan:** `supabase/functions/chat-tutor/index.ts`, `supabase/schema.sql` (hoặc migration mới), `lib/features/chat/services/chat_service.dart`
- **Yêu cầu:**
  - Xác thực JWT từ header `Authorization` bằng `getUser(jwt)`, không tin `userId` từ body.
  - Sửa tên cột insert `chat_history` cho khớp schema thực tế (`profile_id`, `user_message`, `ai_reply`, `screen_context`).
  - Áp dụng giới hạn quota thực tế trong RPC `request_chat_quota`.
- **Tiêu chí nghiệm thu (AC):**
  - Gọi `chat-tutor` không có JWT hợp lệ trả HTTP `401`.
  - Gọi hợp lệ lưu thành công bản ghi vào bảng `chat_history` trên Supabase.
  - Vượt quota ngày trả HTTP `429` (`quota_exceeded`).

### [T-04] Gỡ bỏ dấu vết công ty (NKS) & dọn tài liệu lạc đề ở root (`CRIT-01`, `CRIT-04`, `MED-01`)
- **Mức độ:** `Critical` | **Trạng thái:** `TODO`
- **File liên quan:** `android/app/build.gradle.kts`, `android/app/src/main/kotlin/.../MainActivity.kt`, `android/app/src/main/AndroidManifest.xml`, `ios/Runner.xcodeproj/project.pbxproj`, `lib/core/services/supabase_service.dart`, `lib/core/constants/game_code_registry.dart`, `lib/core/services/game_score_sync_service.dart`, `lib/features/game/views/multiplication_table_game_screen.dart`, `KIEN_TRUC_HE_THONG.md`, `README.md`
- **Yêu cầu:**
  - Đổi `applicationId`, `namespace`, iOS Bundle ID sang định danh đã được chủ dự án duyệt (đề xuất `vn.hoczita.app`); đổi `android:label` thành `"HocZiTa"`.
  - Xóa comment `NKS SCRMAI API`, filter `nks.`/`driver`, email cá nhân hardcode trong `supabase_service.dart`.
  - Xóa/di chuyển `KIEN_TRUC_HE_THONG.md` (nhầm đề tài Phân số Java); cập nhật `README.md` đúng đề tài OCR + Gamification + Supabase.
- **Tiêu chí nghiệm thu (AC):**
  - Tìm kiếm toàn `lib/`, `android/`, `ios/`, `README.md` không còn `com.nks`, `NKS`, `SCRMAI`, `driver`, email cá nhân.
  - `flutter analyze` đạt 0 errors.

---

## GIAI ĐOẠN 2: LỖI HIGH (NGHIỆP VỤ DỮ LIỆU, TIẾN ĐỘ, GAMIFICATION & UI)

### [T-05] Cô lập cache `SharedPreferences` theo `userId` (`BUG-L04`)
- **Mức độ:** `High` | **Trạng thái:** `TODO`
- **File liên quan:** `lib/core/services/xp_service.dart`, `lib/features/learn/services/learning_progress_service.dart`, `lib/features/learn/services/scanned_document_service.dart`, `lib/features/learn/services/custom_flashcard_service.dart`, `lib/features/auth/providers/auth_provider.dart`
- **Yêu cầu:** Gắn `userId` vào các key cache cục bộ (hoặc xóa sạch cache học tập khi `signOut()`). Sửa `XpService.loadXp()` để đồng bộ đúng theo tài khoản hiện tại thay vì chỉ ghi đè khi `remoteXp >= localXp`.
- **Tiêu chí nghiệm thu (AC):**
  - Tài khoản A (có XP, tài liệu OCR, flashcard) đăng xuất → Tài khoản B (mới) đăng nhập → Tài khoản B thấy `0 XP`, `0 tài liệu`, `0 flashcard`, `0% tiến độ`.

### [T-06] Sửa công thức "Tiến độ Toán hôm nay" & cơ chế refresh `LearnTab` (`BUG-L03`, `BUG-L07`)
- **Mức độ:** `High` | **Trạng thái:** `TODO`
- **File liên quan:** `lib/features/learn/services/learning_progress_service.dart`, `lib/features/learn/views/learn_tab.dart`, `supabase/migrations/`
- **Yêu cầu:**
  - Tách bộ đếm đúng theo ngày (reset khi sang ngày mới) thay vì lấy `correct_count` tích lũy.
  - Sửa `LearnTab` không tạo `Future` mới trực tiếp trong `build()`, và tự động refresh tiến độ sau khi quay lại từ các bài học Toán/Anh.
- **Tiêu chí nghiệm thu (AC):**
  - Sang ngày mới làm đúng 1 câu Toán → tiến độ hiển thị `1/20 (5%)`, không nhảy `100%`.
  - Học xong bấm Back về `LearnTab` → thanh tiến độ cập nhật ngay lập tức.

### [T-07] Sửa bộ lọc `AdvancedFlashcardScreen` & `vocab_config.json` (`BUG-L05`)
- **Mức độ:** `High` | **Trạng thái:** `TODO`
- **File liên quan:** `assets/data/vocab_config.json`, `lib/features/learn/services/advanced_vocab_api_service.dart`, `lib/features/learn/views/advanced_flashcard_screen.dart`
- **Yêu cầu:** Gắn phân cấp `level` thực tế trong `vocab_config.json` (hoặc chuyển bộ lọc sang chủ đề `category`), không im lặng fallback về toàn bộ danh sách khi lọc rỗng, và gọi `_pageController.jumpToPage(0)` khi đổi bộ lọc.
- **Tiêu chí nghiệm thu (AC):**
  - Chọn từng chip lọc hiển thị đúng tập từ tương ứng và cuộn về thẻ đầu tiên (chỉ số 0).

### [T-08] Xử lý đồng bộ Flashcard cho tài liệu OCR tạo offline & nối `OcrPreprocessor` (`BUG-L06`, `HIGH-04`)
- **Mức độ:** `High` | **Trạng thái:** `TODO`
- **File liên quan:** `lib/features/learn/services/custom_flashcard_service.dart`, `lib/features/learn/services/scanned_document_service.dart`, `lib/features/learn/views/ocr_study_scanner_screen.dart`, `lib/features/learn/services/ocr_preprocessor.dart`
- **Yêu cầu:**
  - Kiểm tra `documentId` là UUID hợp lệ trước khi insert vào `custom_flashcards` (hoặc đồng bộ tài liệu offline trước để lấy UUID).
  - Nối `OcrPreprocessor.preprocessForOcr(...)` vào `OcrStudyScannerScreen._pickAndScan`.
- **Tiêu chí nghiệm thu (AC):**
  - Không phát sinh lỗi Postgres `22P02` khi tạo flashcard từ tài liệu lưu lúc offline.
  - Quét ảnh qua `OcrStudyScannerScreen` chạy qua bước tiền xử lý ảnh thành công và không làm tăng crash/OOM.

### [T-09] Hợp nhất vòng lặp Gamification theo Phương án A (`ADR-06`, `HIGH-03`)
- **Mức độ:** `High` | **Trạng thái:** `TODO`
- **File liên quan:** `lib/core/services/game_score_sync_service.dart`, `lib/core/services/xp_service.dart`, `lib/features/profile/views/profile_tab.dart`, `lib/features/learn/views/counting_lesson_screen.dart`, `lib/features/learn/views/math_ops_lesson_screen.dart`
- **Yêu cầu (theo `ADR-06`):**
  - Giữ **Score** cho đánh giá từng ván game (1–3⭐, kỷ lục cá nhân, BXH tháng/từng game).
  - Mở rộng **EXP (`XpService`)** thành đơn vị tích lũy chung toàn hệ thống:
    - Lưu tài liệu OCR: `+15 XP` (đã có)
    - Tạo Flashcard từ OCR: `+10 XP` (đã có)
    - Hoàn thành Game OCR: `+20 XP` (đã có)
    - Hoàn thành bài học Toán (`CountingLessonScreen`, `MathOpsLessonScreen`): `+10 XP`
    - Hoàn thành Mini-game trong `GameScoreSyncService.syncScore(...)`: quy đổi theo `stars` (`1⭐ → +10 XP`, `2⭐ → +15 XP`, `3⭐ → +25 XP`).
  - Hiển thị đồng bộ **Level + thanh tiến độ XP** song song với **Tổng điểm & Hạng BXH** trên `ProfileTab`.
- **Tiêu chí nghiệm thu (AC):**
  - Chơi xong bất kỳ mini-game nào trong `GameTab` hoặc hoàn thành bài học Toán đều cộng đúng mức EXP tương ứng vào `XpService` (local + Supabase `add_user_xp`).
  - `ProfileTab` và `LearningDashboardScreen` hiển thị trùng khớp `Level` và `XP`; BXH vẫn xếp hạng theo `total_score` / điểm tháng không bị phá vỡ.

### [T-10] Đồng bộ hệ màu & ngôn ngữ thiết kế cho cụm OCR và Dashboard (`HIGH-01`, `HIGH-02`, `MED-03`)
- **Mức độ:** `High` | **Trạng thái:** `TODO`
- **File liên quan:** `lib/core/theme/app_theme.dart`, `lib/features/learn/views/ocr_study_scanner_screen.dart`, `lib/features/learn/views/scanned_documents_screen.dart`, `lib/features/learn/views/scanned_document_detail_screen.dart`, `lib/features/learn/views/create_flashcards_from_doc_screen.dart`, `lib/features/learn/views/learning_dashboard_screen.dart`, `lib/features/game/views/custom_ocr_game_hub_screen.dart`
- **Yêu cầu:** Mở rộng token trong `AppColors` (`textMuted`, `surfaceSubtle`, `warning`, `correct`, `wrong`), đưa toàn bộ cụm OCR & Dashboard về nền `AppColors.background`, `AppBar` đồng nhất, font `Baloo 2`.
- **Tiêu chí nghiệm thu (AC):**
  - Không còn `Colors.blue.shade50`, `Colors.red`, hay 3 màu `AppBar` rời rạc trong cụm OCR/Dashboard; đồng bộ thị giác với `LearnTab`.

---

## GIAI ĐOẠN 3: LỖI MEDIUM / LOW & DỌN DẸP

### [T-11] Sửa lỗi UX, memory leak & anti-farming trên luồng OCR → Game (`BUG-L08`, `BUG-L09`, `BUG-L10`, `BUG-L11`, `BUG-L12`, `BUG-L13`, `BUG-L14`)
- **Mức độ:** `Medium` | **Trạng thái:** `TODO`
- **File liên quan:** `ocr_study_scanner_screen.dart`, `scanned_document_detail_screen.dart`, `custom_flashcard_service.dart`, `custom_ocr_game_hub_screen.dart`, `learning_dashboard_screen.dart`
- **Yêu cầu:**
  - Xóa nút `"Lưu vào Kho Tài Liệu (+15 XP)"` bị lặp trên `OcrStudyScannerScreen`, thêm `_isSaving` chặn bấm đúp, `.dispose()` `titleCtrl`, đổi `value:` → `initialValue:`.
  - Ở `ScannedDocumentDetailScreen`, dùng `getFlashcardsByDocument` để cho phép **Chơi lại bộ Flashcard đã tạo** thay vì luôn tạo trùng; khi xóa tài liệu dọn luôn flashcard cache của tài liệu đó.
  - Cải thiện `extractCandidateWords` hỗ trợ chữ Tiếng Việt có dấu (không cắt nát từ tiếng Việt).
  - Ở `CustomOcrGameHubScreen`: thêm `dispose()` cho `_answerCtrl`, chặn `cards.isEmpty`, kiểm tra `shuffle()` không trùng từ gốc, khóa double-tap khi `addXp(20)`, bỏ seed cố định `Random(42)` trong `build()`, Việt hóa dialog kết quả.
  - Ở `LearningDashboardScreen`: gọi `d.createdAt.toLocal()` khi đếm biểu đồ 7 ngày; hiển thị số lượt chơi từ `_mockScores` ở chế độ Offline Demo.
- **Tiêu chí nghiệm thu (AC):**
  - Toàn bộ 7 nhóm lỗi nhỏ trên được khắc phục, không còn memory leak hay double-XP.

### [T-12] Xóa dead code & bổ sung Unit/Widget Test cho phân hệ Học tập (`MED-02`, `HIGH-05`)
- **Mức độ:** `Medium` | **Trạng thái:** `TODO`
- **File liên quan:** `eduword_service.dart`, `flashcard_study_screen.dart`, `mini_game_lobby_screen.dart`, `checkin_celebration_banner.dart`, `mini_game_timer.dart`, `mini_game_how_to_play_sheet.dart`, `english_bubbles_game_screen.dart` (chờ xác nhận), `test/`
- **Yêu cầu:**
  - Xóa 6 file dead code chắc chắn không được gọi trong luồng chạy thật (`eduword_service`, `flashcard_study_screen`, `mini_game_lobby_screen`, `checkin_celebration_banner`, `mini_game_timer`, `mini_game_how_to_play_sheet`). (Chờ chủ dự án chốt việc xóa `english_bubbles_game_screen.dart`, `SudokuMultiplayer` và `VietnamLocationService`).
  - Viết tối thiểu 1 bộ unit test cho `LearningProgressService`, `CustomFlashcardService.extractCandidateWords`, `CheckinLogic`, và widget test khởi tạo `RandomFlashcardScreen`.
- **Tiêu chí nghiệm thu (AC):**
  - `flutter analyze` đạt 0 errors, 0 warnings mới.
  - `flutter test` đạt 100% pass bao gồm các test mới cho `features/learn/`.

### [T-13] Đồng bộ luồng lưu điểm `Sudoku` & nút âm thanh tối thiểu cho Mini-games
- **Mức độ:** `Medium` | **Trạng thái:** `TODO`
- **File liên quan:** `lib/features/game/views/sudoku_game_screen.dart`, `lib/features/game/views/word_scramble_game_screen.dart`, `lib/features/game/views/custom_ocr_game_hub_screen.dart`
- **Yêu cầu (thực dụng, không đập viết lại UI các game lớn):**
  - Chuyển `sudoku_game_screen.dart` từ gọi trực tiếp `SupabaseService.instance.saveScore` sang dùng `GameScoreSyncService` để thống nhất cache offline và tự động nhận thưởng EXP theo `ADR-06`.
  - Bổ sung `GameSoundToggleButton` cho `custom_ocr_game_hub_screen.dart` và `word_scramble_game_screen.dart` để đồng bộ trải nghiệm âm thanh TTS.
- **Tiêu chí nghiệm thu (AC):**
  - Hoàn thành ván Sudoku ở chế độ online/offline đều lưu điểm qua `GameScoreSyncService` và cộng EXP tương ứng.
  - Không làm vỡ giao diện hoặc logic chơi hiện có; `flutter analyze` đạt 0 errors.

### [T-14] Sửa lỗi thiết kế & UX trọng yếu cho `Picture Guess` và `Word Scramble`
- **Mức độ:** `High` | **Trạng thái:** `IN_REVIEW`
- **Đã triển khai:** Shuffle hữu hạn, hỗ trợ từ 3–10 chữ cái với ô tối thiểu 32 px và xuống hàng, cache ảnh Word Scramble, hiển thị tổng kết trong lúc lưu, giảm rebuild đồng hồ theo giây. Picture Guess có prompt khớp vị trí và fallback emoji khi ảnh lỗi. Giữ ADR-07.
- **Kiểm thử:** 45/45 ca Flutter đạt. Phân tích tĩnh các tệp Dart thay đổi sạch lỗi. Còn nghiệm thu thiết bị thật và kết nối backend.
- **File liên quan:** `lib/features/game/views/word_scramble_game_screen.dart`, `lib/features/game/views/multiple_choice_game_screen.dart`, `lib/features/game/constants/game_content.dart`
- **Yêu cầu (thực dụng, tập trung vào lỗi trải nghiệm & ổn định):**
  - **Picture Guess:**
    1. Sửa prompt ở `game_content.dart:380` khớp vị trí hiển thị (`"Which English word matches this picture?"` hoặc đưa ảnh lên trên prompt).
    2. Bổ sung fallback emoji (`GameContent.getVocabEmoji`) khi ảnh Supabase lỗi/offline thay vì chỉ hiện `Icons.broken_image_rounded`.
    3. Tối ưu `_timerController.addListener` chỉ cập nhật khi `remainingSeconds` thay đổi (hoặc dùng `AnimatedBuilder`), tránh rebuild toàn màn hình 60fps.
  - **Word Scramble (tuân thủ `ADR-07` — giữ nguyên cơ chế không báo đúng/sai giữa chừng, chỉ báo cáo chi tiết ở màn tổng kết cuối ván):**
    1. Giới hạn số lần lặp trong `do-while` shuffle (chặn treo app nếu từ chỉ có 1 ký tự/trùng ký tự).
    2. Sửa `_buildTiles` dùng `Wrap` hoặc kích thước tối thiểu cho từ dài 9–10 chữ cái để không bóp ô `< 32dp` trên màn hình 360dp.
    3. Dùng `CachedNetworkImage` thay `Image.network`; sửa điều kiện L206 để màn hình tổng kết hiện ngay kèm trạng thái loading trên nút khi đang lưu điểm; tối ưu `_timerController` tránh `setState` 60fps.
- **Tiêu chí nghiệm thu (AC):**
  - Tắt mạng (Airplane Mode) vẫn chơi được `Picture Guess` bình thường nhờ fallback emoji; câu hỏi không bị ngược vị trí `"above"`.
  - Chơi `Word Scramble` với từ 10 ký tự trên màn hình 360dp không bị bóp/cắt chữ; không lộ đúng/sai giữa chừng và xem được báo cáo chi tiết từng câu ở màn tổng kết.
  - `flutter test` (bao gồm `test/word_scramble_design_test.dart`) đạt 100% pass, `flutter analyze` 0 errors.

### [T-15] Chuẩn hóa Timer đếm xuôi, Thang điểm chống lạm phát & Auto-end 10 phút (`ADR-08`)
- **Mức độ:** `High` | **Trạng thái:** `TODO`
- **File liên quan:** `lib/features/game/utils/game_rating_logic.dart`, `lib/features/game/views/multiple_choice_game_screen.dart`, `lib/features/game/views/word_scramble_game_screen.dart`, `lib/features/game/views/multiplication_table_game_screen.dart`, `lib/features/game/views/game_tab.dart`, `test/`
- **Yêu cầu (theo `ADR-08`):**
  1. Thêm `QuestionGameScoringConfig` + `calculateQuestionGameResult(...)` vào `game_rating_logic.dart` với thang điểm vừa phải chống lạm phát:
     - `counting` / `flashcard_speed`: `3đ/câu`, `maxSpeedBonus = 5`, `par = 45s` (tối đa `35đ/ván`).
     - `comparison` / `math_ops` / `picture_guess`: `4đ/câu`, `maxSpeedBonus = 8`, `par = 60s` (tối đa `48đ/ván`).
     - `multiplication_table` (Dễ/TB/Khó): `3 / 4 / 5đ/câu`, `maxSpeedBonus = 5 / 8 / 10`, `par = 50s / 65s / 80s`.
     - `word_scramble`: `5đ/câu`, `maxSpeedBonus = 10`, `par = 90s` (tối đa `60đ/ván`).
  2. Chuyển `MultipleChoiceGameScreen` và `WordScrambleGameScreen` từ `AnimationController` đếm ngược từng câu sang `Timer.periodic(1s)` / `Stopwatch` đếm xuôi từ câu 1 đến câu 10 (hiển thị `MM:SS`, dừng khi mở dialog thoát hoặc app vào nền).
  3. Bổ sung **Auto-end khi treo `>= 10 phút` (`600s`) không tương tác**: theo dõi `_lastInteractionAt`, nếu idle `>= 600s` thì tự động gọi `_endGame()` (ghi nhận kết quả các câu đã làm, câu chưa làm tính chưa trả lời, `speedBonus = 0`, `duration_seconds` chặn trần `600`), hiển thị thông báo ngắn rõ ràng.
  4. Cập nhật mô tả thẻ game trong `game_tab.dart` bỏ cụm *"trong vòng 6/7/10 giây"*.
  5. Viết unit test cho `calculateQuestionGameResult` (ngưỡng 0–3⭐, điều kiện `correctCount >= 6` mới có `speedBonus`, trần điểm tối đa `35–60đ/ván`).
- **Tiêu chí nghiệm thu (AC):**
  - Không còn `AnimationController` đếm ngược từng câu ở `MultipleChoiceGameScreen` & `WordScrambleGameScreen` (hết rebuild 60fps).
  - Tổng điểm mỗi ván 10 câu nằm gọn trong `0–60 điểm` tùy độ khó; làm đúng `< 6` câu có `speedBonus == 0`; làm đúng `>= 9` câu trong `<= 1.2 * parTime` đạt `3⭐`.
  - Idle trong mini-game `>= 10 phút` tự kết thúc ván sạch sẽ, không crash, không lưu `duration_seconds > 600`.
  - Unit test cho `game_rating_logic.dart` và toàn bộ `flutter test` đạt 100% pass.

### [T-16] Cơ chế tự động thoát ứng dụng khi không tương tác `>= 15 phút` (`ADR-09`)
- **Mức độ:** `Medium` | **Trạng thái:** `TODO`
- **File liên quan:** `lib/core/widgets/app_inactivity_guard.dart` (mới), `lib/main.dart`, `test/`
- **Yêu cầu (theo `ADR-09`):**
  1. Tạo widget `AppInactivityGuard` bọc `child` tại `MyApp.builder` (trong `lib/main.dart`), lắng nghe mọi tương tác chạm (`Listener(behavior: HitTestBehavior.translucent, onPointerDown: ...)`) và vòng đời app (`WidgetsBindingObserver`).
  2. Lưu `_lastActivityAt = DateTime.now()`; kiểm tra định kỳ (ví dụ mỗi 30s) **và** ngay khi `didChangeAppLifecycleState(AppLifecycleState.resumed)` xem `DateTime.now().difference(_lastActivityAt) >= Duration(minutes: 15)`.
  3. Khi quá `15 phút` không tương tác: gọi `TtsService.instance.stopAll()` và gọi trực tiếp `SystemNavigator.pop()` để thoát ứng dụng trên Android (không cần viết nhánh riêng cho iOS theo `ADR-10`).
- **Tiêu chí nghiệm thu (AC):**
  - Có thể cấu hình `timeout` qua constructor (mặc định `Duration(minutes: 15)`) để viết widget test kiểm chứng với timeout ngắn (ví dụ 1–2 giây) mà không cần đợi 15 phút thật.
  - Chạm bất kỳ đâu trên màn hình reset bộ đếm; không tương tác đủ thời gian (kể cả khi quay lại từ background) kích hoạt đúng callback thoát ứng dụng.
  - `flutter test` và `flutter analyze` đạt 0 errors.

### [T-17] Sửa độ tương phản màu sắc (WCAG 2.1 AA) trên màn hình chọn Mode của các Mini-games
- **Mức độ:** `High` | **Trạng thái:** `TODO` | **Owner:** `Dev T5`
- **File liên quan:** `lib/features/game/views/multiplication_table_game_screen.dart`, `lib/features/game/views/math_crossword_game_screen.dart`, `lib/features/game/views/magic_words_game_screen.dart`, `lib/features/game/views/english_crossword_game_screen.dart`, `lib/features/game/views/sudoku_lobby_screen.dart`
- **Yêu cầu (giữ nguyên layout Tower Tier, chỉ chỉnh bảng màu đạt chuẩn tương phản `>= 4.5:1`):**
  1. **Footer Card (4 game Tower Tier):** Đổi chữ tiêu đề nhỏ (`10px`) từ `#94A3B8` (`2.56:1`) sang `#475569` (`7.58:1` trên trắng).
  2. **Hero Banner (4 game Tower Tier):** Đổi phụ đề sang `Colors.white` (`alpha 0.92–1.0`) và hạ tông đầu sáng gradient:
     - `Multiplication Table`: `[0xFF0047AB, 0xFF0284C7]` (bỏ `#00A3FF`).
     - `Math Crossword`: `[0xFF5B21B6, 0xFF7C3AED]` (bỏ `#A855F7`).
     - `Magic Words`: `[0xFF0E7490, 0xFF3730A3]` (bỏ `#0891B2`).
     - `English Crossword`: `[0xFF0F766E, 0xFF0D9488]` với chữ trắng.
  3. **Badge / Chặng bị Fail AA:**
     - Chặng Cam (`Multiplication Table`, `Math Crossword`): đổi gradient sang `[0xFFB45309, 0xFFD97706]`, chữ nhãn cam trên `#FFF7ED` dùng `#B45309` (`4.75:1`).
     - Chặng Cyan (`Magic Words` Tier 1): đổi gradient sang `[0xFF0E7490, 0xFF0891B2]`, chữ nhãn dùng `#0E7490` (`5.14:1`).
     - `Sudoku Lobby` mức Dễ: đổi chữ `#10B981` trên nền trắng sang `#047857` (`5.48:1`).
  4. Thống nhất nền `Scaffold` ở `Math Crossword` & `Multiplication Table` về `AppColors.background`.
- **Tiêu chí nghiệm thu (AC):**
  - Toàn bộ text trên màn hình chọn Mode của 5 game trên đạt tối thiểu `>= 4.5:1` (WCAG 2.1 AA), không còn chữ `#94A3B8` trên trắng hay chữ trắng trên `#00A3FF`/`#F59E0B`/`#06B6D4`.
  - Không thay đổi logic chọn mode; `flutter analyze` 0 errors, `flutter test` 100% pass.

---

## Điều chỉnh giao diện theo yêu cầu

### Điều chỉnh giao diện Word Scramble

- **Trạng thái** `IN_REVIEW`
- Ảnh hẹp hơn khung gợi ý 16 px theo chiều ngang và được căn giữa phía trên câu ví dụ. Mô tả cách hàng Clue / Hint ít nhất 18 px.
- Nội dung ảnh chừa thêm 5 px ở mỗi mép trong vùng ảnh và giữ tỉ lệ gốc.
- Khi còn 3 giây hoặc ít hơn, chỉ số đếm ngược đổi sang đỏ. Nền và nhãn Time giữ màu thông thường.
- Đã hoàn tác lần thu gọn riêng của Word Scramble. Widget test ở 360 × 720 và toàn bộ 41 ca Flutter đạt.
- Đã hoàn tác đợt áp dụng bố cục dùng chung. Toàn bộ 40 ca Flutter đạt sau khi hoàn tác.

---

## GIAI ĐOẠN 4: HOÀN THIỆN TRỤ CỘT "QUẢN LÝ HỌC TẬP" (BÀN GIAO `dev1` / T1)

> **Thứ tự triển khai khuyến nghị:** `T-28` (chốt nền sạch) → `T-29` (Điểm 2: SRS/Đã thuộc-Cần ôn — giá trị học thuật cao nhất, ít rủi ro) → `T-30` (Điểm 3: Mục tiêu ngày tùy chỉnh & Điểm yếu theo chủ đề) → `T-31` (Điểm 1: Lịch học cá nhân & Nhắc học). Sau mỗi bước chạy `flutter analyze --no-pub lib test` + `flutter test --no-pub`; **Android-only**, không build APK, không `git push`.

### [T-28] Chốt checkpoint cục bộ cho `T-27` trước khi mở rộng Quản lý học tập
- **Mức độ:** `High` | **Owner:** `dev1` (T1) | **Trạng thái:** `TODO`
- **Mục tiêu:** Đóng gói commit cục bộ sạch cho toàn bộ cụm nâng cấp OCR `T-27` (`113/113 PASS`) để dễ rollback nếu đợt `T-29`..`T-31` phát sinh lỗi.
- **Tiêu chí nghiệm thu (AC):**
  - Commit cục bộ riêng cụm `T-27` (không đưa `supabase/.temp/*` vào commit; giữ nguyên quyết định của chủ dự án về `chat-tutor/index.ts`).
  - `flutter analyze --no-pub lib test` 0 issues; `flutter test --no-pub` 113/113 PASS.

### [T-29] [Điểm 2] Trạng thái *Đã thuộc / Cần ôn lại* & Ôn tập ngắt quãng nhẹ (Leitner SRS)
- **Mức độ:** `High` | **Owner:** `dev1` (T1) | **Trạng thái:** `TODO`
- **Allowed Files:** `lib/features/learn/models/custom_flashcard.dart`, `lib/features/learn/services/custom_flashcard_service.dart`, `lib/features/learn/views/scanned_document_detail_screen.dart`, `lib/features/game/views/custom_ocr_game_hub_screen.dart`, `lib/features/learn/views/learning_dashboard_screen.dart`, `test/flashcard_srs_test.dart` (mới)
- **Yêu cầu kỹ thuật:**
  1. Mở rộng `CustomFlashcard` thêm `masteryLevel` (`0 = Mới`, `1 = Cần ôn`, `2 = Khá nhớ`, `3 = Đã thuộc`), `reviewCount`, `nextReviewAt` (`DateTime?`), `lastReviewedAt` (`DateTime?`) — mặc định tương thích ngược hoàn toàn với dữ liệu JSON cũ và không phá schema Supabase hiện tại (lưu bền cục bộ theo `userId` + đồng bộ an toàn).
  2. Quy tắc Leitner nhẹ trong `CustomFlashcardService.recordReviewResult(cardId, {required bool remembered})`:
     - Chọn **"Cần ôn lại"**: đặt `masteryLevel = 1`, `nextReviewAt = now + 4 giờ` (ưu tiên ôn lại ngay).
     - Chọn **"Đã thuộc"**: tăng `masteryLevel` (`+1`, tối đa `3`), lịch ôn tiếp theo theo bậc (`1 -> +1 ngày`, `2 -> +3 ngày`, `3 -> +7 ngày`).
  3. Tại màn lật thẻ trong `CustomOcrGameHubScreen` và chi tiết tài liệu `ScannedDocumentDetailScreen`: thêm 2 nút rõ nghĩa (*Cần ôn lại* / *Đã thuộc*), badge trạng thái thẻ, và chip lọc **"Cần ôn hôm nay"**.
  4. Trên `LearningDashboardScreen`: hiển thị thẻ tóm tắt `X thẻ cần ôn hôm nay` + nút bấm mở nhanh chế độ ôn thẻ yếu.
- **Tiêu chí nghiệm thu (AC):**
  - Dữ liệu flashcard cũ (chưa có các field SRS) đọc lên không lỗi (`masteryLevel == 0`).
  - Đánh dấu *Cần ôn lại* / *Đã thuộc* cập nhật đúng `masteryLevel`, `nextReviewAt`, số thẻ cần ôn trên Dashboard và giữ nguyên sau khi khởi động lại app (cô lập theo `userId`).
  - Unit + widget test mới trong `test/flashcard_srs_test.dart` PASS 100%, toàn bộ suite + `flutter analyze` sạch lỗi, không overflow ở `360–390dp`.

### [T-30] [Điểm 3] Mục tiêu học trong ngày tùy chỉnh & Phân tích điểm yếu theo chủ đề
- **Mức độ:** `High` | **Owner:** `dev1` (T1) | **Trạng thái:** `TODO`
- **Allowed Files:** `lib/features/learn/services/learning_progress_service.dart`, `lib/features/learn/views/learn_tab.dart`, `lib/features/learn/views/learning_dashboard_screen.dart`, `lib/features/learn/views/counting_lesson_screen.dart`, `lib/features/learn/views/math_ops_lesson_screen.dart`, `test/learning_goal_weakness_test.dart` (mới)
- **Yêu cầu kỹ thuật:**
  1. Trong `LearningProgressService`: thêm `getDailyMathTarget()` / `setDailyMathTarget(int target)` (mặc định `20`, cho phép chọn `10 / 15 / 20 / 30 / 50` câu/ngày, lưu theo `_scopedKey`, tăng `progressVersion` để `LearnTab` và `LearningDashboardScreen` cập nhật ngay).
  2. Thêm `recordTopicAttempt({required String subject, required String topic, required bool isCorrect})` và `getWeakTopics({int limit = 3})` (lưu số lượt làm & số câu đúng theo `subject::topic` trong `SharedPreferences` cô lập theo `userId`; chỉ gắn nhãn điểm yếu khi làm `>= 3` câu và tỷ lệ đúng `< 70%`).
  3. Nối ghi nhận đúng/sai ở bài học Toán (`CountingLessonScreen`, `MathOpsLessonScreen`); hiển thị mục **"Mục tiêu hôm nay (chỉnh sửa)"** và thẻ **"Chủ đề cần cải thiện"** trên `LearningDashboardScreen`.
- **Tiêu chí nghiệm thu (AC):**
  - Đổi mục tiêu ngày từ `20` → `10` cập nhật ngay thanh tiến độ trên `LearnTab` và `LearningDashboardScreen` (cô lập theo `userId`).
  - Làm sai nhiều ở một chủ đề hiển thị đúng trong danh sách *Chủ đề cần cải thiện* (tối đa 3 mục, sắp xếp theo tỷ lệ đúng tăng dần).
  - Unit + widget test mới trong `test/learning_goal_weakness_test.dart` PASS 100%, không phá test cũ.

### [T-31] [Điểm 1] Lịch học cá nhân & Nhắc học thông minh (Android-only)
- **Mức độ:** `Medium` | **Owner:** `dev1` (T1) | **Trạng thái:** `TODO`
- **Allowed Files:** `lib/features/learn/models/study_schedule.dart` (mới), `lib/features/learn/services/study_schedule_service.dart` (mới), `lib/features/learn/views/widgets/study_schedule_sheet.dart` (mới), `lib/features/learn/views/learning_dashboard_screen.dart`, `lib/features/learn/views/learn_tab.dart`, `test/study_schedule_test.dart` (mới)
- **Yêu cầu kỹ thuật (2 phương án — mặc định triển khai Phương án 1 an toàn Gradle):**
  - **Phương án 1 (Mặc định — 0 rủi ro Gradle/build trước 30/12):**
    1. Tạo `StudySchedule` (bật/tắt lịch học, danh sách thứ trong tuần `T2–CN`, khung giờ học `HH:mm`, môn ưu tiên `Toán / Tiếng Anh / Cả hai`) và `StudyScheduleService` lưu bền theo `userId`.
    2. Tạo bottom sheet `StudyScheduleSheet` mở từ `LearningDashboardScreen` để học sinh/phụ huynh thiết lập lịch học trong 1 chạm.
    3. Hiển thị **Banner nhắc học thông minh** trên `LearnTab` & `LearningDashboardScreen` khi hôm nay có lịch học mà chưa hoàn thành mục tiêu ngày (hiển thị giờ học đã hẹn + nút *Bắt đầu học ngay* / *Tạm ẩn hôm nay*).
  - **Phương án 2 (Mở rộng — chỉ thực hiện nếu chủ dự án duyệt thêm plugin):** Tích hợp `flutter_local_notifications` + `timezone` để bắn thông báo hệ thống Android khi tắt app (yêu cầu chỉnh `pubspec.yaml`, `android/app/build.gradle.kts` `coreLibraryDesugaring`, và quyền `POST_NOTIFICATIONS`).
- **Tiêu chí nghiệm thu (AC):**
  - Lưu/đọc/cập nhật lịch học theo `userId` hoạt động ổn định; logic kiểm tra *"đến giờ học hôm nay & chưa hoàn thành mục tiêu"* có unit test bao phủ đầy đủ các nhánh (đúng thứ, sai thứ, trước giờ, đến giờ, đã xong mục tiêu).
  - UI `StudyScheduleSheet` & banner nhắc học đạt WCAG 2.1 AA, không overflow ở `360–390dp`.
  - `flutter analyze --no-pub lib test` 0 issues, toàn bộ `flutter test --no-pub` PASS 100%.
