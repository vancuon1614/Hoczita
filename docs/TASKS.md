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
| **T-24** | Cập nhật giao diện Hồ sơ / Sửa hồ sơ / Đổi mật khẩu theo mẫu HTML (commit `71fc210`) | `Medium` | `dev1` + `uiux` | `DONE` | `uiux` nghiệm thu **100% PASSED**: `flutter analyze` 0 issues, `flutter test` toàn dự án **85/85 PASSED, 0 FAILED**; đã giao `dev1` commit cục bộ bản sửa `profile_tab.dart`. |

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
