# BÁO CÁO KIỂM THỬ & ĐÁNH GIÁ UI/UX (QA TEST REPORT)

**Dự án:** HocZiTa  
**Ngày kiểm thử:** 2026-12-07  
**Vai trò thực hiện:** UI/UX Reviewer & QA Engineer  
**Phạm vi:** Đánh giá chức năng, tính nhất quán giao diện, khả năng sử dụng (Accessibility), input validation, edge case và kiểm thử tự động (`flutter test`). *(Không chỉnh sửa source code ứng dụng).*

---

## 1. TỔNG QUAN KẾT QUẢ KIỂM THỬ TỰ ĐỘNG (EVIDENCE)

Lệnh thực thi:
```powershell
$env:NO_PROXY='127.0.0.1,localhost'; $env:no_proxy='127.0.0.1,localhost'; flutter test --no-pub
```

* **Tổng số test cases tự động đã chạy:** 30
* **Passed (có bằng chứng):** 29 / 30
* **Failed:** 1 / 30 (`test/sudoku_solver_test.dart:41`)
* **Phân tích tĩnh (`flutter analyze --no-pub`):**
  * `lib/core`, `lib/features/auth`, `lib/features/profile`: **No issues found!** (0 errors, 0 warnings, 0 infos).
  * `lib/features/game`, `lib/features/learn`: **0 errors, 0 warnings** (chỉ có 5 `info` tại `ocr_study_scanner_screen.dart:56`, `scanned_document_detail_screen.dart:100,104`, `scanned_documents_screen.dart:151`).
* **Thiết bị khả dụng (`flutter devices`):** Đã phát hiện `emulator-5554` (Android 15, API 35), `windows`, `edge`.
* **Manual / Device E2E Tests:** Chưa chạy tương tác E2E trên `emulator-5554` hoặc thiết bị thật (trạng thái: `NOT RUN` — không xác nhận Passed khi chưa có bằng chứng chạy thực tế).

---

## 2. ĐÁNH GIÁ UI/UX & ACCESSIBILITY (WCAG 2.1 AA)

| Hạng mục | Đánh giá | Bằng chứng / Ghi chú |
| :--- | :--- | :--- |
| **Phân cấp thị giác & Bố cục** | Đạt mức tốt | Các màn hình Auth (`login_screen.dart`, `register_screen.dart`), Profile và Mini-game sử dụng khoảng cách lưới đều đặn, thẻ phân tách rõ ràng. |
| **Input Validation** | Đạt mức tốt | Email chặn khoảng trắng (`FilteringTextInputFormatter.deny(RegExp(r'\s'))`), kiểm tra regex, mật khẩu kiểm tra độ dài tối thiểu `>= 6`, không cho khoảng trắng đầu/cuối. |
| **Tính nhất quán nhãn độ khó** | **Cần khắc phục (Vi phạm rule dự án)** | Còn gắn emoji (`🌱`, `🏆`) tại các thẻ/chế độ độ khó trong `lib/features/game/views/math_crossword_game_screen.dart:844,888` và `lib/features/game/views/multiplication_table_game_screen.dart:518,560`. |
| **Screen Reader / Semantics** | **Cần cải thiện** | Quét toàn bộ `lib/features/game/views/` ghi nhận **0** widget `Semantics(...)` tường minh cho các nút/ô lưới tương tác đặc thù. |
| **Thông báo lỗi đăng nhập** | **Cần cải thiện UX** | Khi Supabase trả về `invalid_credentials` (sai mật khẩu hoặc chưa có tài khoản), `auth_provider.dart` hiển thị chung `"Tài khoản không tồn tại trong hệ thống, vui lòng tạo mới."` dễ gây hiểu nhầm khi người dùng chỉ gõ sai mật khẩu. |

---

## 3. DANH SÁCH TEST CASE & KẾT QUẢ CHI TIẾT

### 3.1. Nhóm Unit & Widget Tests (Đã chạy tự động)

| ID | Mô tả Test Case | Nguồn | Kết quả | Bằng chứng |
| :--- | :--- | :--- | :--- | :--- |
| **TC_AUTH_01** | Khôi phục phiên tài khoản Supabase-only không bị tự động đăng xuất | `test/auth_session_restore_test.dart` | **PASSED** | `flutter test --no-pub` (Exit 0 cho case) |
| **TC_AUTH_02** | Khởi tạo trạng thái `unauthenticated` khi không có phiên | `test/auth_session_restore_test.dart` | **PASSED** | `flutter test --no-pub` |
| **TC_GEO_01** | Đọc 34 Tỉnh/Thành Việt Nam từ local asset `vn-geo` không cần mạng | `test/vietnam_location_service_test.dart` | **PASSED** | `flutter test --no-pub` |
| **TC_CHAT_01** | Parse Markdown (`**bold**`, `*italic*`) và giữ nguyên phép nhân `5 * 3` | `test/chat_service_and_markdown_test.dart` | **PASSED** | `flutter test --no-pub` |
| **TC_CHAT_02** | Tra cứu từ vựng offline, Telex typo và tính toán biểu thức số học | `test/chat_service_and_markdown_test.dart` | **PASSED** | `flutter test --no-pub` |
| **TC_GAME_01** | Word Scramble, English Bubbles, Flashcard, Picture Guess, Memory Match xoay vòng từ không lặp trong 1 chu kỳ | `test/mini_game_vocabulary_test.dart` | **PASSED** | `flutter test --no-pub` |
| **TC_GAME_02** | Sinh câu hỏi Bảng cửu chương (Dễ, Trung bình, Khó, Hỗn hợp 2–9) | `test/multiplication_question_generator_test.dart` | **PASSED** | `flutter test --no-pub` |
| **TC_GAME_03** | Sinh lưới Magic Words (Dễ 4x4, Trung bình 6x6, Khó 8x8) đúng ràng buộc | `test/puzzle_generator_test.dart` | **PASSED** | `flutter test --no-pub` |
| **TC_GAME_04** | Sudoku Easy mode sinh bảng hợp lệ với đúng 40 ô gợi ý (clues) | `test/sudoku_solver_test.dart` | **PASSED** | `flutter test --no-pub` |
| **TC_GAME_05** | Sudoku Hard mode sinh bảng hợp lệ với đúng 26 ô gợi ý và nghiệm duy nhất | `test/sudoku_solver_test.dart:41` | **FAILED** | `Expected: <26>, Actual: <27>` |
| **TC_APP_01** | `MyApp` khởi chạy `SplashScreen` trong `ProviderScope` không crash | `test/widget_test.dart` | **PASSED** | `flutter test --no-pub` |

### 3.2. Nhóm Input Validation, Edge Case & Luồng người dùng (Thiết kế kiểm thử)

| ID | Luồng / Màn hình | Điều kiện đầu vào & Edge Case | Kết quả mong đợi | Trạng thái |
| :--- | :--- | :--- | :--- | :--- |
| **TC_VAL_01** | Đăng nhập (`login_screen.dart`) | Email rỗng, chỉ có khoảng trắng hoặc sai định dạng (`abc@`) | Chặn submit, hiển thị thông báo lỗi tương ứng dưới ô nhập | **VERIFIED (Code)** / `NOT RUN` trên UI |
| **TC_VAL_02** | Đăng nhập (`login_screen.dart`) | Mật khẩu `< 6` ký tự hoặc có khoảng trắng đầu/cuối | Chặn submit, báo lỗi mật khẩu hợp lệ | **VERIFIED (Code)** / `NOT RUN` trên UI |
| **TC_VAL_03** | Đăng ký (`register_screen.dart`) | `Username < 3` ký tự hoặc `Xác nhận mật khẩu` không khớp | Chặn submit, báo lỗi ngay tại trường vi phạm | **VERIFIED (Code)** / `NOT RUN` trên UI |
| **TC_EDGE_01** | Hồ sơ (`edit_profile_screen.dart`) | Mở chọn Tỉnh/Thành & Quận/Huyện khi thiết bị tắt mạng (Offline) | Nạp danh sách tức thì từ local asset, không văng lỗi mạng | **PASSED** (qua `TC_GEO_01`) |
| **TC_EDGE_02** | Đăng nhập (`auth_provider.dart`) | Nhập đúng email đã tồn tại trên Supabase nhưng sai mật khẩu | Hiển thị thông báo rõ ràng `"Email hoặc mật khẩu không đúng"` | **FAILED (UX)** (hiện báo `"Tài khoản không tồn tại..."`) |

---

## 4. GHI NHẬN LỖI (BUG LOG)

### BUG-01: Sudoku Hard Mode sinh 27 ô gợi ý thay vì 26 ô như đặc tả test
* **Mức độ:** Medium (Logic / Test Failure)
* **Vị trí:** `test/sudoku_solver_test.dart:41` & `lib/features/game/utils/sudoku_generator.dart`
* **Bước tái hiện:**
  1. Chạy lệnh `flutter test --no-pub test/sudoku_solver_test.dart`.
  2. Quan sát test case `SudokuGenerator Tests Hard mode generates valid solvable puzzle with exactly 26 clues and unique solution`.
* **Kết quả mong đợi:** Lưới Sudoku mức Khó có đúng `26` ô gợi ý (`clues == 26`).
* **Kết quả thực tế:** Sinh ra `27` ô gợi ý (`Expected: <26>, Actual: <27>`), làm bộ test thất bại.

### BUG-02: Còn gắn emoji vào nhãn/thẻ độ khó mini-game
* **Mức độ:** Minor (UI/UX Rule Violation)
* **Vị trí:** `lib/features/game/views/math_crossword_game_screen.dart:844,888` và `lib/features/game/views/multiplication_table_game_screen.dart:518,560`
* **Bước tái hiện:**
  1. Mở màn hình chọn độ khó của **Ô chữ Toán học** hoặc **Bảng cửu chương**.
  2. Quan sát các thẻ/nhãn độ khó.
* **Kết quả mong đợi:** Nhãn độ khó hiển thị dạng văn bản tinh tế, chuyên nghiệp, không gắn emoji (`🌱`, `🏆`).
* **Kết quả thực tế:** Vẫn đang truyền `emoji: '🌱'` và `emoji: '🏆'` vào UI chọn độ khó.

### BUG-03: Thông báo lỗi sai mật khẩu khi đăng nhập dễ gây hiểu nhầm
* **Mức độ:** Minor (UX Copywriting)
* **Vị trí:** `lib/features/auth/providers/auth_provider.dart`
* **Bước tái hiện:**
  1. Mở màn hình Đăng nhập.
  2. Nhập email đã tồn tại trên Supabase và nhập sai mật khẩu.
* **Kết quả mong đợi:** Thông báo `"Email hoặc mật khẩu không đúng."`
* **Kết quả thực tế:** Thông báo `"Tài khoản không tồn tại trong hệ thống, vui lòng tạo mới."`

---

## 5. KIỂM TRA CHI TIẾT PHÂN HỆ HỌC TẬP (`lib/features/learn/`)

**Thời điểm kiểm tra:** 2026-12-07 14:35  
**Phạm vi:** `learn_tab.dart`, `counting_lesson_screen.dart`, `math_ops_lesson_screen.dart`, `topic_selection_sheet.dart`, `random_flashcard_screen.dart`, `advanced_flashcard_screen.dart`, `ocr_study_scanner_screen.dart`, `scanned_documents_screen.dart`, `scanned_document_detail_screen.dart`, `create_flashcards_from_doc_screen.dart`, `learning_dashboard_screen.dart`. *(Không sửa source code ứng dụng).*

### 5.1. Bằng chứng Kiểm thử Tự động & Phân tích Tĩnh (Fresh Evidence)
* **`flutter test --no-pub test/learning_module_test.dart`:** **7/7 PASSED** (exit code `0`)
  * `LearningProgressService`: Reset bộ đếm Toán theo ngày mới & tăng `progressVersion` — **PASSED**
  * `XpService` & `ScannedDocumentService`: Cô lập cache theo từng tài khoản (`user-scoped keys`) — **PASSED**
  * `AdvancedVocabApiService`: Nạp 120 từ vựng với tối thiểu 4 cấp độ CEFR (`A1`, `A2`, `B1`, `B2`) — **PASSED**
  * `ScannedDocumentService.isValidUuid` & `CustomFlashcardService.extractCandidateWords` — **PASSED**
  * `RandomFlashcardScreen`: Mount không văng lỗi `precacheImage` trong `initState` — **PASSED**
* **`flutter analyze --no-pub lib/features/learn`:** **0 errors, 0 warnings**, còn **5 gợi ý `info`**:
  * `ocr_study_scanner_screen.dart:56` (`deprecated_member_use`: `value` trên `DropdownButtonFormField`, nên dùng `initialValue`).
  * `scanned_document_detail_screen.dart:100,104` và `scanned_documents_screen.dart:151` (`unnecessary_underscores`).
* **Kiểm thử E2E trên thiết bị thật / Emulator:** `NOT RUN`.

### 5.2. Đánh giá UI/UX & Accessibility (WCAG 2.1 AA) — Trang Học Tập

| Hạng mục | Trạng thái | Chi tiết & Bằng chứng |
| :--- | :--- | :--- |
| **Độ tương phản màu (WCAG 1.4.3)** | **FAILED** | Phụ đề thẻ **Toán Học** (`learn_tab.dart:653`), thẻ **Tiếng Anh** (`learn_tab.dart:887`) và gợi ý lật thẻ ở `advanced_flashcard_screen.dart:483` dùng màu `#94A3B8` trên nền trắng (`#FFFFFF` / `#F0F9FF`) → tương phản chỉ **~2.56:1** (chuẩn WCAG AA yêu cầu `>= 4.5:1` cho chữ nhỏ `12.5px`). |
| **Kích thước vùng chạm (WCAG 2.5.5 / Mobile 48dp)** | **FAILED** | Nút **Biểu đồ Dashboard** ở header (`learn_tab.dart:197-217`) có kích thước `20 + 8*2 = 36x36dp` (`< 48dp`) và thiếu `Tooltip`/`Semantics`. Các chip gợi ý HocDi (`learn_tab.dart:517-543`) chỉ cao ~`30–32dp` (`< 48dp`). |
| **Khả năng đọc màn hình (WCAG 4.1.2)** | **FAILED** | Quét toàn bộ `lib/features/learn/` ghi nhận **0** widget `Semantics(...)` và **0** `Tooltip(...)` tường minh cho các nút biểu tượng (ví dụ nút Dashboard ở header `learn_tab.dart:210`). |
| **Co giãn cỡ chữ & Màn hình hẹp (WCAG 1.4.4)** | **Rủi ro Overflow** | `AnimatedSubjectButton` (`learn_tab.dart:981-1003`, `L1059-1095`) khóa cứng `height: 48`, không có padding ngang và không đặt `maxLines`/`overflow` cho nhãn dài `"Cơ Bản (12 Chủ đề)"` và `"Nâng Cao (IPA & Ví dụ)"` trên bố cục 2 cột. |
| **Điểm danh & Chống spam chạm** | **PASSED (Code Review)** | `counting_lesson_screen.dart` và `math_ops_lesson_screen.dart` đều có buffer 300ms chống spam tap và kiểm tra `mounted` trước khi `setState`. `topic_selection_sheet.dart:266` có kiểm tra `if (!mounted) return;` sau `Future.delayed`. |

### 5.3. Ghi nhận Lỗi mới phát hiện tại Phân hệ Học tập

#### BUG-L10: `AnimatedSubjectButton` thiếu kiểm tra `mounted` sau `Future.delayed(350ms)`
* **Mức độ:** Medium (Stability)
* **Vị trí:** `lib/features/learn/views/learn_tab.dart:1033-1052`
* **Bước tái hiện:**
  1. Ở Tab Học tập, chạm vào nút `Đếm Số` / `Thêm Bớt` / `Cơ Bản (12 Chủ đề)` / `Nâng Cao (IPA & Ví dụ)`.
  2. Trong khoảng `350ms` hiệu ứng trễ, chuyển ngay sang tab khác để unmount `LearnTab`.
* **Kết quả mong đợi:** Hủy điều hướng an toàn khi widget không còn mounted.
* **Kết quả thực tế:** Dòng `1043` gọi `widget.onTap()` (chứa `Navigator.push(context, ...)`) mà chưa kiểm tra `if (!mounted) return;`, dễ văng lỗi dùng `BuildContext` đã unmount.

#### BUG-L11: Rò rỉ bộ nhớ `TextEditingController` trong hộp thoại lưu tài liệu OCR
* **Mức độ:** Minor (Memory Leak)
* **Vị trí:** `lib/features/learn/views/ocr_study_scanner_screen.dart:34-87`
* **Bước tái hiện:** Mở màn hình Quét OCR, nhận diện văn bản, bấm Lưu vào Kho Tài Liệu nhiều lần (dù bấm Lưu hay Huỷ).
* **Kết quả mong đợi:** `titleCtrl` được giải phóng (`titleCtrl.dispose()`) sau khi đóng dialog.
* **Kết quả thực tế:** `titleCtrl` được tạo cục bộ ở dòng 34 và không bao giờ gọi `dispose()`.

#### BUG-L12: Nút "Lưu & Luyện tập" có nguy cơ kẹt trạng thái loading vĩnh viễn khi gặp lỗi
* **Mức độ:** Medium (Stability / Error Handling)
* **Vị trí:** `lib/features/learn/views/create_flashcards_from_doc_screen.dart:62-88`
* **Bước tái hiện:** Mở màn hình Tạo Flashcard từ OCR, bấm Lưu khi quá trình dịch hoặc ghi dữ liệu phát sinh exception.
* **Kết quả mong đợi:** Bắt lỗi bằng `try/catch/finally`, đặt lại `_isSaving = false` và hiển thị thông báo lỗi cho người dùng.
* **Kết quả thực tế:** Không có `try/catch/finally` bao quanh `translateWordToVi` / `saveFlashcards`; nếu xảy ra ngoại lệ, `_isSaving` giữ nguyên `true` làm khóa nút vĩnh viễn.

#### BUG-L13: `AdvancedFlashcardScreen` phát âm TTS 2 lần liên tiếp khi vừa mở màn hình & fallback lọc CEFR im lặng
* **Mức độ:** Minor (UX)
* **Vị trí:** `lib/features/learn/views/advanced_flashcard_screen.dart:60-67, 78-92`
* **Bước tái hiện:**
  1. Mở màn hình Flashcard Nâng Cao (`Nâng Cao (IPA & Ví dụ)`).
  2. Hoặc chọn một cấp độ CEFR không có từ (nếu danh sách rỗng).
* **Kết quả mong đợi:** Phát âm đúng 1 lần khi tải xong; nếu cấp độ được chọn không có từ thì hiển thị empty state rõ ràng (không tự hiển thị lẫn từ cấp độ khác).
* **Kết quả thực tế:** `_loadWords()` gọi `_applyLevelFilter()` (trong đó đã gọi `_speakCurrentWord()` ở dòng 91) rồi lại gọi `_speakCurrentWord()` thêm lần nữa ở dòng 66. Khi lọc ra rỗng (dòng 84–86), hệ thống âm thầm gán lại toàn bộ `_allWords` mà không báo người dùng.

#### BUG-L14: Dashboard Tiến Độ Học luôn hiển thị 0 lượt chơi & 0.0 sao ở Chế độ Demo Offline
* **Mức độ:** Minor (Functional / Demo Mode Consistency)
* **Vị trí:** `lib/features/learn/views/learning_dashboard_screen.dart:66-99`
* **Bước tái hiện:** Vào Chế độ Demo Offline → bấm icon Biểu đồ ở header Tab Học tập để mở `LearningDashboardScreen`.
* **Kết quả mong đợi:** Hiển thị số ván chơi và sao trung bình từ dữ liệu demo (`SupabaseService.instance.getScores()`).
* **Kết quả thực tế:** Điều kiện `if (!supabase.isOfflineDemoMode && supabase.isConfigured)` bỏ qua hoàn toàn chế độ Demo Offline nên `_gamesPlayed = 0` và `_avgStars = 0`.

#### BUG-L15: Điểm tổng ở Header Tab Học tập không tự đồng bộ theo `progressVersion` và gọi query lại mỗi lần rebuild
* **Mức độ:** Minor (UX / Performance)
* **Vị trí:** `lib/features/learn/views/learn_tab.dart:220-222`
* **Bước tái hiện:** Ở Tab Học tập, quan sát badge điểm trên header khi chuyển qua lại hoặc hoàn thành bài học.
* **Kết quả mong đợi:** Cache future hợp lý và tự động cập nhật khi điểm số thay đổi.
* **Kết quả thực tế:** `FutureBuilder(future: SupabaseService.instance.getTotalScore())` khởi tạo future mới trực tiếp trong `build()` mỗi lần rebuild, không gắn listener cập nhật điểm.

---

## 6. TỔNG NGHIỆM THU `T-18` & REVIEW UI/UX CHO `T-09`, `T-16` (2026-12-11)

**Thời điểm nghiệm thu:** 2026-12-11 14:26  
**Phạm vi:** Tổng nghiệm thu sau khi T1/T5 hoàn tất `T-04`, `T-09`, `T-12`, `T-16`, `T-18`. *(Không sửa source code ứng dụng, không build APK, không `git push`).*

### 6.1. Bằng chứng Kiểm thử Tự động & Phân tích Tĩnh (Fresh Evidence)
* **Đồng bộ dependencies:** `flutter pub get --offline` → `Got dependencies!` (exit code `0`); `pubspec.lock` còn **0** tham chiếu `video_player`.
* **Kiểm tra import file đã xóa (`T-12`):** **0** tham chiếu tới `eduword_service.dart`, `flashcard_study_screen.dart`, `mini_game_lobby_screen.dart`, `mini_game_how_to_play_sheet.dart`, `checkin_celebration_banner.dart`, và `package:video_player`.
* **`flutter analyze --no-pub lib test`:** **`No issues found!`** (exit code `0` — **0 errors, 0 warnings, 0 infos**).
* **`flutter test --no-pub`:** **78 / 78 tests PASSED, 0 FAILED** (`All tests passed!`, exit code `0`).
* **Thiết bị kết nối (`flutter devices`):** Phát hiện `emulator-5554` (`sdk gphone64 x86 64`, Android 15 — API 35), `windows`, `chrome`, `edge`.
* **E2E trên thiết bị Android thật / Emulator:** **`NOT RUN`** *(không tự build APK/chạy triển khai theo yêu cầu)*.

### 6.2. Review UI/UX & Accessibility — Thẻ Level/XP trên `ProfileTab` (`T-09`)
* **Vị trí:** `lib/features/profile/views/profile_tab.dart:1042-1105`
* **Tương phản màu (WCAG 2.1 AA):** **PASSED**
  * Badge `Lv.X` (`#002D77` trên `#FDE047`): **~10.6:1** (vượt chuẩn `4.5:1`).
  * Nhãn `XP` (`#FFFFFF` trên gradient Cobalt Blue `#0047AB`–`#1E60D0`): **~6.2:1 – 8.5:1** (`>= 4.5:1`).
  * Thanh tiến độ (`#FDE047` trên nền xanh): **> 5.0:1** (`>= 3:1` WCAG 1.4.11).
* **Overflow `360dp – 390dp`:** **PASSED** — Nhãn XP nằm trong `Expanded` (`maxLines: 1, overflow: TextOverflow.ellipsis`); giá trị `progress` được `clamp(0.0, 1.0)`.
* **Vùng chạm (`>= 48dp`):** **N/A** (khối hiển thị read-only nằm trong thẻ header hồ sơ).
* **Lưu ý Accessibility (Minor):**
  * `LinearProgressIndicator` (`profile_tab.dart:1090`) chưa có `semanticsLabel` / `semanticsValue` cho TalkBack.
  * Cỡ chữ `11px` (`Lv.X`) và `11.5px` (`XP`) hơi nhỏ so với mức `>= 12px` khuyến nghị trên mobile.

### 6.3. Review UI/UX & Độ ổn định — `AppInactivityGuard` (`T-16`, `ADR-09`)
* **Vị trí:** `lib/core/widgets/app_inactivity_guard.dart:1-94`, `lib/main.dart:61-67`
* **Kiến trúc & Luồng hoạt động:** **PASSED**
  * Bọc toàn bộ app trong `MaterialApp.builder` (phủ cả `GlobalChatOverlay` và mọi route).
  * `Listener(behavior: HitTestBehavior.translucent)` không chặn thao tác chạm/cuộn của các widget con.
  * Hết 15 phút: dừng TTS (`TtsService.instance.stopAll()`), khóa cờ `_hasTriggeredTimeout`, hủy timer và gọi `SystemNavigator.pop()` (Android-only theo `ADR-10`); có kiểm tra lại khi `AppLifecycleState.resumed`; giải phóng observer & timer đầy đủ trong `dispose()`.
  * Đã được bao phủ unit/widget test trong `test/app_inactivity_guard_test.dart` (nằm trong bộ 78/78 PASSED).
* **Lưu ý Accessibility / UX (Minor):**
  * Chỉ lắng nghe thao tác chạm (`onPointerDown` / `onPointerMove`), chưa reset timer khi điều hướng hoàn toàn bằng bàn phím vật lý / TalkBack focus.
