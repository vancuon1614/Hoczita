# Báo Cáo Công Việc Đã Thực Hiện (06–07/12/2026)

Dự án: **HocZiTa** — *Xây dựng ứng dụng quản lý học tập tích hợp công nghệ OCR và trò chơi hóa*  
Supabase Project: `sinqzsswmecneliyjfrg` (`hoczita`)

---

## 1. Bảo mật Backend & Dọn dẹp phạm vi dự án

### 1.1. Bảo mật RPC & Chuẩn hóa Database
- **Khóa bảo mật RPC `add_user_xp`** (`supabase/migrations/2026120602_secure_add_user_xp.sql`):
  - Kiểm tra `auth.uid()` (chặn phiên rỗng và chặn truyền `p_user_id` của tài khoản khác với mã lỗi `42501`).
  - Thêm `SET search_path = public`, chặn `p_amount IS NULL`, `REVOKE ALL` khỏi `PUBLIC, anon, authenticated` và chỉ `GRANT EXECUTE` cho `authenticated`.
- **Sửa lỗi cộng trùng `total_score`** (`lib/core/services/supabase_service.dart`):
  - Xóa 2 khối cập nhật `profiles.total_score` thủ công ở `saveScore` và `saveAndGetGameRank`, giữ trigger `on_game_score_inserted` làm nguồn tính tổng duy nhất.
- **Đảm bảo bảng `daily_checkins`** (`supabase/migrations/2026120601_daily_checkins.sql`) và thêm `drop policy if exists` cho `supabase/migrations/20260910_hint_quota.sql`.

### 1.2. Loại bỏ tính năng ngoài phạm vi đề tài
- **Gỡ bỏ quét CCCD & định danh KYC:**
  - Xóa `lib/features/profile/views/cccd_ocr_dialog.dart`, `lib/features/profile/views/cccd_qr_scanner_dialog.dart`.
  - Gỡ package `mobile_scanner` khỏi `pubspec.yaml` (đã cập nhật `pubspec.lock`).
  - Xóa các trường Số CCCD, Ngày cấp, Nơi cấp, 2 nút quét QR/OCR CCCD và logic parse CCCD trong `edit_profile_screen.dart`, `profile_detail_screen.dart`, `supabase_service.dart`.
- **Gỡ bỏ Đặt lịch tư vấn 1:1 (`bookings`):**
  - Xóa `lib/features/learn/views/advising_booking_screen.dart`, banner đặt lịch ở `profile_tab.dart`, hàm `saveBooking` ở `supabase_service.dart`.
  - Xóa bảng/hàm/trigger `bookings` trong `supabase/schema.sql`, tạo migration `supabase/migrations/2026120603_drop_bookings.sql`.
  - Xóa Edge Functions `confirm-booking`, `send-booking-email` (cả local và trên Supabase production) và gỡ secret `RESEND_API_KEY`.
- **Gỡ bỏ tích hợp API công ty:**
  - Xóa Edge Function `exchange-session` và gỡ secret `COMPANY_API_VERIFY_URL` trên Supabase production.

### 1.3. Chuyển dữ liệu địa giới hành chính sang `vn-geo` (34 tỉnh/thành, 2 cấp)
- Thay `assets/data/vietnam_provinces.json` bằng `assets/data/vn_geo_tree.json` từ `vn-geo`.
- Cập nhật `lib/core/services/vietnam_location_service.dart` (cache in-memory, tra theo mã/tên/fullName/slug), cập nhật nhãn **Phường / Xã** trong `edit_profile_screen.dart` và `test/vietnam_location_service_test.dart`.

---

## 2. Sửa lỗi QA chung (`BUG-01` → `BUG-03`)
- **BUG-01:** `lib/features/game/utils/sudoku_generator.dart` — thử lại tối đa 20 lần + fallback giữ nghiệm duy nhất để chế độ Hard luôn sinh đúng **26 ô gợi ý**.
- **BUG-02:** Gỡ toàn bộ emoji ở giao diện chọn độ khó (`_buildTowerTierCard`, thay bằng số chặng `01`, `02`, `03`) tại `math_crossword_game_screen.dart`, `multiplication_table_game_screen.dart`, `english_crossword_game_screen.dart`, `magic_words_game_screen.dart`.
- **BUG-03:** `lib/features/auth/providers/auth_provider.dart` — đổi thông báo lỗi đăng nhập sang `"Email hoặc mật khẩu không chính xác. Vui lòng kiểm tra lại."`.

---

## 3. Sửa lỗi & Nâng cấp phân hệ Học tập (`BUG-L01` → `BUG-L15` + OCR Flashcard)

### 3.1. Sửa các lỗi nghiêm trọng & độ ổn định
- **BUG-L01:** `lib/features/learn/views/random_flashcard_screen.dart` — không gọi `precacheImage` trước khi `initState()` hoàn tất.
- **Lỗi trùng thẻ chủ đề "Động vật" (và toàn bộ 12 chủ đề):** Chuyển `RandomFlashcardScreen` sang cơ chế xáo bộ bài không lặp (`_deckQueue` + `RandomFlashcardScreen.drawNextCards`), đảm bảo không trùng thẻ trong 1 vòng và không lặp liên tiếp ở ranh giới giữa 2 vòng.
- **BUG-L02 & BUG-L07:** `lib/features/learn/views/learn_tab.dart` — thêm nút mở `LearningDashboardScreen` trên header; bọc 2 thanh tiến độ Toán/Tiếng Anh bằng `ValueListenableBuilder(LearningProgressService.instance.progressVersion)` để tự cập nhật ngay sau khi học xong.
- **BUG-L03:** `lib/features/learn/services/learning_progress_service.dart` — reset `correct_count` theo ngày (`computeDailyCorrectCount`) cho `math_counting`/`math_ops` để không cộng dồn nhiều ngày.
- **BUG-L04:** Tách key `SharedPreferences` theo `userId` / `demo` / `guest` cho `XpService`, `LearningProgressService`, `ScannedDocumentService`, `CustomFlashcardService`.
- **BUG-L05 & BUG-L13:** `advanced_vocab_api_service.dart` + `advanced_flashcard_screen.dart` — nâng cache `v2`, suy luận cấp độ CEFR (`A1`–`C1`), gọi `_pageController.jumpToPage(0)` khi đổi bộ lọc, bỏ phát âm TTS trùng lúc mở màn hình, hiển thị trạng thái rỗng rõ ràng khi cấp độ chưa có từ.
- **BUG-L06:** `scanned_document_service.dart` + `custom_flashcard_service.dart` — kiểm tra `isValidUuid` để ID offline `doc_...` không gây lỗi FK/UUID trên Supabase.
- **BUG-L10 & BUG-L15:** `learn_tab.dart` — thêm `if (!mounted) return;` sau `Future.delayed` trong `AnimatedSubjectButton._handleTap`; tách badge điểm header thành `_HeaderScoreBadge` có cache future và tự làm mới theo `progressVersion`.
- **BUG-L11:** `ocr_study_scanner_screen.dart` — bọc dialog lưu OCR trong `try / finally` để luôn `titleCtrl.dispose()`.
- **BUG-L12:** `create_flashcards_from_doc_screen.dart` — bọc `_saveAndPlay()` trong `try / catch / finally` để không kẹt `_isSaving = true`.
- **BUG-L14:** `learning_dashboard_screen.dart` — sửa đúng cột `game_scores.profile_id` / `completed_at`, tách lỗi check-in khỏi `game_scores`, tính chuỗi ngày liên tiếp bằng `CheckinLogic.calculateStreak`, và hỗ trợ đọc điểm mẫu ở Offline Demo Mode.

### 3.2. UI/UX, Accessibility & Tương phản màu
- Đổi màu chữ phụ bị mờ (`#94A3B8` → `#64748B`) ở `learn_tab.dart` và `advanced_flashcard_screen.dart`.
- Nâng vùng chạm nút Dashboard và chip HocDi lên `>= 48×48dp`, thêm `Semantics` + `Tooltip`, chống cắt chữ trên `AnimatedSubjectButton`.
- Sửa nút **"Lưu vào Kho Tài Liệu (+15 XP)"** bị chìm nền trong `ocr_study_scanner_screen.dart` (xóa nút trùng trên banner xanh, thêm màu disabled rõ nét trên thẻ trắng).
- Sửa triệt để lỗi tiêu đề & icon back bị chìm tối trên các `AppBar` nền xanh ở `create_flashcards_from_doc_screen.dart`, `scanned_document_detail_screen.dart`, `scanned_documents_screen.dart`, `learning_dashboard_screen.dart`.

### 3.3. Nâng cấp luồng OCR → Custom Flashcard
- Mở rộng `CustomFlashcard` (`note`, `example`, `imagePath`, `localImagePath`) + migration `20261207_custom_flashcards_note_example.sql` và `20261208_custom_flashcards_image.sql`.
- `create_flashcards_from_doc_screen.dart`: thêm nút **"Thêm từ"** thủ công (nhập từ, nghĩa, ghi chú, ví dụ, ảnh), chống thêm trùng từ đã lưu/đã có, hỗ trợ gắn ảnh minh họa cho từng thẻ.
- `ocr_study_scanner_screen.dart`: thêm nút tắt **"Tạo Flashcard"** ngay trên SnackBar sau khi lưu tài liệu.
- `scanned_document_detail_screen.dart`: tải và hiển thị danh sách **Flashcard đã lưu** (kèm ảnh, ghi chú, ví dụ), hỗ trợ **Sửa**, **Xóa** từng thẻ và nút **"Ôn & Chơi lại"** trực tiếp.
- `custom_ocr_game_hub_screen.dart`: hiển thị thêm **Ghi chú** và **Ví dụ** trên mặt sau thẻ *Flashcard Speed Run*.

---

## 4. Trạng thái Migration & Kiểm thử

- **Supabase Production (`supabase db push --yes`):** Đã áp dụng thành công toàn bộ **8/8 migration** (`20260910` → `20261208`), xóa 3 Edge Functions thừa (`confirm-booking`, `send-booking-email`, `exchange-session`) và 2 secrets (`COMPANY_API_VERIFY_URL`, `RESEND_API_KEY`).
- **Phân tích tĩnh (`dart analyze`):** `0` lỗi, `0` cảnh báo trên toàn bộ các file đã sửa/thêm.
- **Kiểm thử tự động (`flutter test --no-pub`):**
  - Toàn dự án: **39/39 PASSED** (sau khi sửa `BUG-01` → `BUG-L15` + lỗi trùng thẻ).
  - Bộ test phân hệ Học tập mới (`test/learning_module_test.dart`): **10/10 PASSED** (bao gồm dedup, sửa, xóa flashcard, tiến độ theo ngày, tách cache theo user, CEFR, UUID, bộ thẻ Động vật, Dashboard demo).

---

## 5. Ghi chú / Việc tồn đọng cần lưu ý
- **Cân bằng XP chống spam:** Chưa áp dụng giới hạn/giảm dần XP theo ngày cho hành động quét OCR / ôn lại Flashcard (hiện vẫn cộng cố định +15/+10/+20 XP mỗi lần, tăng 1 Level mỗi 100 XP).
- **Ảnh thẻ trong Speed Run:** `custom_ocr_game_hub_screen.dart` đã hiển thị `note` và `example`, chưa hiển thị ảnh minh họa của thẻ khi chơi.
- **Kiểm thử thực tế trên thiết bị:** Chưa chạy kiểm thử E2E trên điện thoại thật cho luồng upload ảnh thẻ lên Supabase Storage và kiểm tra hiển thị với cỡ chữ hệ thống phóng to.
