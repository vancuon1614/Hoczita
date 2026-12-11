# BÁO CÁO ĐỒ ÁN TỐT NGHIỆP

**ĐỀ TÀI:**  
# XÂY DỰNG ỨNG DỤNG QUẢN LÝ HỌC TẬP TÍCH HỢP CÔNG NGHỆ OCR VÀ TRÒ CHƠI HOÁ

> **Ghi chú đối chiếu (Cập nhật ngày 2026-12-11 — Commit nền `873bb02`):**  
> - Nội dung được đối chiếu trực tiếp với `git log`, `docs/ARCHITECTURE.md`, `docs/TASKS.md`, `supabase/schema.sql` và `supabase/functions/chat-tutor/index.ts`.  
> - Báo cáo phân tách rõ **chức năng đã hoàn thành (đã xác minh trong mã nguồn)** và **chức năng dự kiến / đang hoàn thiện**.  
> - Các nhãn **`[THIẾU MINH CHỨNG]`** đánh dấu những hạng mục cần bổ sung ảnh chụp màn hình Android, nhật ký kiểm thử thiết bị thật hoặc số liệu đo thực nghiệm OCR trước khi in nộp.

---

## MỤC LỤC DỰ KIẾN
1. **Chương 1:** Tổng quan đề tài
2. **Chương 2:** Cơ sở lý thuyết và Công nghệ sử dụng
3. **Chương 3:** Phân tích và Thiết kế hệ thống
4. **Chương 4:** Triển khai và Kết quả thực hiện
5. **Chương 5:** Kiểm thử, Đánh giá và Hướng phát triển

---

## CHƯƠNG 1: TỔNG QUAN ĐỀ TÀI

### 1.1. Đặt vấn đề & Lý do chọn đề tài
Trong bối cảnh chuyển đổi số giáo dục, người học (đặc biệt là học sinh tự học Toán và Tiếng Anh cơ bản) thường gặp ba rào cản lớn khi kết hợp tài liệu giấy với thiết bị di động:
1. **Khó khăn khi khai thác tài liệu giấy:** Khi đọc sách giáo khoa hoặc vở bài tập, người học phải gõ tay từng từ/câu để tra từ điển, nghe phát âm hoặc hỏi trợ lý học tập, làm gián đoạn mạch học.
2. **Học liệu và tiến độ bị phân tán:** Ảnh chụp bài học, danh sách từ vựng và kết quả luyện tập nằm rải rác trên nhiều công cụ, khó theo dõi tiến độ tự học hằng ngày.
3. **Thiếu động lực duy trì thói quen ôn tập:** Việc ôn luyện thuần túy thiếu phản hồi và thử thách dễ gây nhàm chán.

Từ thực tế đó, đề tài **"Xây dựng ứng dụng quản lý học tập tích hợp công nghệ OCR và trò chơi hoá"** được thực hiện nhằm kết nối ba trụ cột vào một luồng sử dụng khép kín:
- **Quản lý học tập cá nhân:** Tổ chức kho tài liệu đã quét, bộ flashcard tự tạo, bài học Toán – Tiếng Anh, điểm danh hằng ngày (`streak`) và màn hình thống kê tiến độ (`LearningDashboardScreen`). *(Chưa bao gồm quản lý lớp học, tài khoản giáo viên/phụ huynh hay giao bài tập).*
- **Công nghệ OCR (Optical Character Recognition):** Chụp/chọn ảnh tài liệu giấy, tiền xử lý ảnh (`OcrPreprocessor`), nhận dạng văn bản hệ chữ Latin trực tiếp trên thiết bị (Google ML Kit), hiệu đính, nghe phát âm (TTS) và chuyển hoá thành bộ flashcard ôn tập.
- **Trò chơi hoá (Gamification):** Hệ thống mini-game Toán – Tiếng Anh và trò chơi ôn tập từ tài liệu OCR tích hợp cơ chế chấm sao (`0–3 sao`), thang điểm chống lạm phát, điểm kinh nghiệm (`XP`), cấp độ (`Level`) và chuỗi điểm danh.

### 1.2. Mục tiêu và Phạm vi đề tài
- **Phạm vi nền tảng (`ADR-10` — Android-only):** Dự án tập trung triển khai, tối ưu giao diện và kiểm thử **duy nhất trên thiết bị Android** (`applicationId = vn.childstudy.app`). Không phát triển nhánh xử lý, cấu hình hay kiểm thử tương thích riêng cho iOS.
- **Phạm vi nghiệp vụ:** Tập trung vào hai môn học nền tảng là **Toán học** và **Tiếng Anh**, hỗ trợ xác thực tài khoản Supabase (kèm chế độ dùng thử ngoại tuyến), OCR tài liệu chữ in hệ Latin trên thiết bị, quản lý kho tài liệu/flashcard, trợ lý AI có xác thực JWT & hạn mức ngày, và hệ thống mini-game tương tác.
- **Ngoài phạm vi nghiệm thu hiện tại:** Nhận dạng chữ viết tay, công thức toán học phức tạp, quản lý lớp học/giáo viên và thi đấu trực tuyến nhiều người chơi quy mô lớn.

---

## CHƯƠNG 2: CƠ SỞ LÝ THUYẾT VÀ CÔNG NGHỆ SỬ DỤNG

### 2.1. Công nghệ phát triển giao diện (Flutter & Riverpod)
- **Flutter (Dart SDK `^3.10.4`):** Biên dịch mã máy native ARM cho thiết bị Android, xây dựng giao diện thống nhất theo hệ màu Cobalt (`#0047AB`) và phông chữ `Baloo 2`.
- **Quản lý trạng thái (`flutter_riverpod ^3.3.1` kết hợp `ValueNotifier`):** Tách biệt logic khỏi giao diện; Riverpod quản lý trạng thái xuyên suốt ứng dụng (`authProvider`, `checkin`, `hintQuotaProvider`, `chatContextProvider`), kết hợp `ValueNotifier` cho cập nhật tức thời điểm kinh nghiệm (`XpService`) và làm mới tiến độ học (`LearningProgressService.progressVersion`).

### 2.2. Nền tảng Backend, Bảo mật & Cơ sở dữ liệu (Supabase)
- **Supabase Auth:** Quản lý đăng ký, đăng nhập và khôi phục phiên làm việc độc lập qua JWT.
- **PostgreSQL Database & Row Level Security (RLS):** Lưu trữ các bảng dữ liệu chính gồm `profiles` (hồ sơ, `total_score`, `xp`, `level`), `scanned_documents` (kho tài liệu OCR), `custom_flashcards` (thẻ từ vựng từ OCR), `game_scores` (lịch sử chơi và điểm số), `learning_progress` (tiến độ luyện tập), `daily_checkins` (điểm danh hằng ngày), `chat_history` (lịch sử hỏi đáp AI) và `daily_hint_quota` (hạn mức gợi ý). Toàn bộ bảng dữ liệu cá nhân đều bật RLS theo `auth.uid()`; hàm RPC `add_user_xp` kiểm tra `auth.uid()` qua migration `20261206_secure_add_user_xp.sql`.
- **Supabase Storage:** Sử dụng bucket riêng tư `scanned-docs` (phân thư mục theo `auth.uid()`) cho ảnh tài liệu quét và bucket tài nguyên cho hình ảnh mini-game thông qua `CachedNetworkImage`.
- **Supabase Edge Functions (`chat-tutor` — `T-03`, `DONE`):** Đóng vai trò API trung gian gọi mô hình AI (Gemini, có dự phòng OpenAI). Hàm đã hoàn tất xác thực **JWT từ header `Authorization`** thông qua `admin.auth.getUser(jwt)` (không tin `userId` từ request body), áp dụng **quota tối đa 30 tin nhắn/ngày/người dùng** qua migration `20261211_chat_quota_limit.sql` và RPC `request_chat_quota` (trả HTTP `429` / `quota_exceeded` khi vượt ngưỡng), đồng bộ tên cột insert bảng `chat_history` khớp `supabase/schema.sql`, và đã được kiểm tra đạt (`PASS`).

### 2.3. Công nghệ Nhận dạng ký tự quang học (OCR) & Tiền xử lý ảnh
- **Google ML Kit Text Recognition (`google_mlkit_text_recognition ^0.15.1`):** Thực hiện nhận dạng văn bản (`TextRecognizer` với `TextRecognitionScript.latin`) **trực tiếp trên thiết bị (on-device)**, không phụ thuộc mạng.
- **Tiền xử lý ảnh (`OcrPreprocessor` — `T-08`):** Đã được nối vào luồng quét tại `OcrStudyScannerScreen` (commit `ff5f340`), thực hiện chuyển ảnh xám, tăng độ tương phản và xoay chỉnh hướng ảnh nhằm cải thiện chất lượng đầu vào trước khi đưa qua ML Kit.
- **Đánh giá độ chính xác OCR:** Sử dụng hai chỉ số chuẩn **CER (Character Error Rate)** và **WER (Word Error Rate)** tính bằng khoảng cách Levenshtein (hỗ trợ qua công cụ `scripts/evaluate_ocr_cer_wer.py`). `[THIẾU MINH CHỨNG: tập ảnh thực nghiệm, bản chép chuẩn và kết quả đo CER/WER trên thiết bị Android thật]`.

### 2.4. Công nghệ Chuyển văn bản thành giọng nói (TTS) & Khả năng tiếp cận (WCAG 2.1 AA)
- **Dual-Engine TTS (`TtsService`):** Sử dụng `flutter_tts` làm engine chính để đọc tiếng Anh và tiếng Việt, kết hợp bộ nhớ đệm âm thanh cục bộ và hướng dẫn thiết lập giọng đọc trên thiết bị Android.
- **Tiêu chuẩn tương phản màu sắc WCAG 2.1 AA (`T-17`):** Áp dụng yêu cầu tỉ lệ tương phản tối thiểu `>= 4.5:1` cho văn bản thường trên giao diện di động, giúp giảm mỏi mắt và bảo đảm khả năng đọc rõ ràng trên màn hình chọn chế độ mini-game cũng như cụm màn hình OCR/Dashboard.

### 2.5. Trò chơi hoá (Gamification) trong giáo dục
- Phân biệt rõ **trò chơi giải trí** và **trò chơi hoá (gamification)**: vận dụng các cơ chế điểm số (`Score`), chấm `0–3 sao`, điểm kinh nghiệm (`XP`) và cấp độ (`Level = floor(xp / 100) + 1`), chuỗi điểm danh (`Streak`), mức độ thử thách hiển thị bằng văn bản tinh tế (không gắn emoji thừa) và báo cáo kết quả cuối ván (`ADR-07`).

---

## CHƯƠNG 3: PHÂN TÍCH VÀ THIẾT KẾ HỆ THỐNG

### 3.1. Kiến trúc thư mục (Feature-First Modular Architecture)
Mã nguồn được tổ chức theo hướng tính năng trong thư mục `lib/`:
- `core/`: Hằng số (`supabase_constants.dart`, `game_code_registry.dart`), hệ thống giao diện (`app_theme.dart`), dịch vụ nền (`supabase_service.dart`, `xp_service.dart`, `game_score_sync_service.dart`, `tts_service.dart`, `vocab_sync_service.dart`, `vietnam_location_service.dart`) và widget dùng chung (bao gồm `app_inactivity_guard.dart` bọc tại `lib/main.dart`).
- `features/auth/` & `features/onboarding/`: Đăng ký, đăng nhập, khôi phục phiên Supabase (`auth_provider.dart`) và chế độ dùng thử ngoại tuyến.
- `features/home/`: Màn hình chính (`MainScreen`) điều hướng 3 tab cốt lõi: **Học**, **Chơi**, **Tài khoản**.
- `features/learn/`: **Trụ cột OCR & Quản lý học tập** — `LearnTab`, `OcrStudyScannerScreen`, `OcrPreprocessor`, `ScannedDocumentService`, `ScannedDocumentsScreen`, `ScannedDocumentDetailScreen`, `CreateFlashcardsFromDocScreen`, `CustomFlashcardService`, `LearningDashboardScreen`, `LearningProgressService`, `RandomFlashcardScreen`, `AdvancedFlashcardScreen`.
- `features/game/`: **Trụ cột Trò chơi hoá** — `GameTab`, `CustomOcrGameHubScreen`, hệ thống mini-game Toán/Tiếng Anh và logic tính điểm/sao tập trung tại `game_rating_logic.dart`.
- `features/chat/`: Trợ lý học tập AI (`ChatPanel`, `ChatService`).
- `features/profile/`: Hồ sơ cá nhân, đổi mật khẩu và ảnh đại diện *(đã gỡ bỏ các thành phần thử nghiệm không thuộc đề tài như quét CCCD/đặt lịch)*.

### 3.2. Thiết kế cơ sở dữ liệu, Cô lập dữ liệu & Quy tắc trò chơi hoá
- **Chuẩn hoá mã trò chơi (`GameCodeRegistry`):**
  - Nhóm **Toán học (`M01–M06`):** `M01` (Đếm số nhanh), `M02` (Tính nhanh / Bảng cửu chương / Bong bóng toán học), `M03` (Chiếc cân toán học), `M04` (Ô chữ toán học), `M05` (Sudoku), `M06` (Đường số diệu kỳ).
  - Nhóm **Ngoại ngữ (`E01–E06`):** `E01` (Flashcard Speed Run), `E02` (Memory Match), `E03` (Picture Guess), `E04` (English Crossword), `E05` (Word Scramble), `E06` (Magic Words).
- **Cô lập bộ nhớ đệm theo tài khoản (`ADR-03`, `T-05`):** Toàn bộ khoá `SharedPreferences` lưu tài liệu OCR, flashcard, XP và tiến độ học được gắn phạm vi theo mã người dùng (`_<uid>`, `_demo`, `_guest`) nhằm ngăn rò rỉ dữ liệu khi đổi tài khoản trên cùng thiết bị.
- **Chuẩn báo kết quả cuối ván (`ADR-07`):** Với các mini-game dạng chuỗi 10 câu hỏi (`Picture Guess`, `Flashcard Speed`, `Counting`, `Math Ops`, `Comparison`, `Word Scramble`, `Multiplication Table`), hệ thống không tiết lộ đúng/sai giữa ván mà tổng hợp đối chiếu từng câu tại màn hình Tổng kết cuối ván.
- **Chuẩn Timer đếm xuôi, Thang điểm chống lạm phát & Auto-end 10 phút (`ADR-08`, `T-15`):**
  - Chuyển toàn bộ nhóm mini-game 10 câu sang **đồng hồ đếm xuôi tổng thời gian (`MM:SS`)** bằng `Timer.periodic(1s)` thay cho đếm ngược từng câu (`AnimationController` 60fps).
  - Thang điểm tối đa mỗi ván giới hạn trong **`35–60 điểm`** tập trung tại `QuestionGameScoringConfig` (`game_rating_logic.dart`):
    - Cơ bản (`counting`, `flashcard_speed`): `3đ/câu` + tối đa `+5đ` speedBonus (tối đa `35đ`, `par = 45s`).
    - Trung bình (`comparison`, `math_ops`, `picture_guess`): `4đ/câu` + tối đa `+8đ` speedBonus (tối đa `48đ`, `par = 60s`).
    - Bảng cửu chương (`multiplication_table` Dễ/TB/Khó): `3 / 4 / 5đ/câu` + tối đa `+5 / +8 / +10đ` (`par = 50s / 65s / 80s`).
    - Khó (`word_scramble`): `5đ/câu` + tối đa `+10đ` speedBonus (tối đa `60đ`, `par = 90s`).
  - `speedBonus` chỉ được cộng khi trả lời đúng **`>= 6` câu** và `elapsedSeconds <= parTimeSeconds`. Quy đổi sao: `3⭐` (`>= 9` câu và `<= 1.2 * parTime`), `2⭐` (`>= 7` câu hoặc `>= 9` quá giờ), `1⭐` (`>= 4` câu), `0⭐` (`< 4` câu).
  - **Auto-end khi treo `>= 10 phút` (`600s`):** Khi không có tương tác liên tục từ 10 phút trở lên trong ván, trò chơi tự động kết thúc, lưu kết quả các câu đã làm (`speedBonus = 0`, trần `duration_seconds <= 600`) và thông báo lý do kết thúc.

> **`[THIẾU MINH CHỨNG]`**: Đối chiếu đồng bộ sơ đồ Use Case, Activity, Sequence và ERD trong bản Word chính thức với các migration mới nhất (`20261206_daily_checkins.sql`, `20261206_secure_add_user_xp.sql`).

---

## CHƯƠNG 4: TRIỂN KHAI VÀ KẾT QUẢ THỰC HIỆN

### 4.1. Các chức năng đã hoàn thành và xác minh (`17/18` task `DONE` đến 11/12/2026)

1. **Phân hệ Quét OCR, Tiền xử lý ảnh, Kho tài liệu & Flashcard (`T-08`, `T-11`, `T-12` — `DONE`):**
   - `OcrStudyScannerScreen` đã nối lớp **`OcrPreprocessor`** vào luồng xử lý ảnh, tách 3 hộp thoại OCR sang `StatefulWidget` độc lập, sửa cảnh báo lint và khắc phục lỗi tràn giao diện `42px` trên màn hình `390dp` (commits `ff5f340`, `873bb02`).
   - Hỗ trợ lưu tài liệu vào `scanned_documents` + bucket riêng tư `scanned-docs`, kiểm tra định dạng UUID (`isValidUuid`) khi đồng bộ flashcard, hỗ trợ tạo/sửa/xoá/ghi chú thẻ từ vựng và ôn tập ngay trong `CustomOcrGameHubScreen` (3 chế độ: Lật thẻ, Ghép cặp từ–nghĩa, Sắp xếp chữ cái; đã bỏ seed cố định `Random(42)` và thêm khoá `_isCompleting` chống cộng trùng XP, xác minh qua `custom_ocr_game_hub_test.dart` 2/2 pass).

2. **Phân hệ Quản lý học tập, Flashcard & Thống kê tiến độ (`T-01`, `T-02`, `T-05`, `T-06`, `T-07` — `DONE`):**
   - Đã gắn lối vào trực tiếp tới **`LearningDashboardScreen`** ngay trên thanh tiêu đề `LearnTab` (vùng chạm `>= 48dp`), hiển thị tổng hợp XP/Level, số tài liệu, số thẻ, sao trung bình, chuỗi ngày điểm danh liên tiếp (`CheckinLogic.calculateStreak`) và biểu đồ cột 7 ngày (`fl_chart`).
   - Sửa lỗi crash `precacheImage` trong `initState()` ở `RandomFlashcardScreen` + chống lặp thẻ; nâng cấp bộ lọc phân tầng CEFR (`A1–B2`) cho `AdvancedFlashcardScreen` (commit `86578cc`).
   - Tách bộ đếm số câu Toán đúng theo ngày (`computeDailyCorrectCount`) để đặt lại về 0 khi sang ngày mới và tự động làm mới thanh tiến độ trên `LearnTab` qua `progressVersion`.
   - Cô lập toàn bộ khoá bộ nhớ đệm `SharedPreferences` theo `userId` / `demo` / `guest`.

3. **Phân hệ Mini-Games, Đồng bộ Sudoku, Timer đếm xuôi & Thang điểm `ADR-08` (`T-13`, `T-14`, `T-15` — `DONE`):**
   - **`Sudoku` (`T-13`):** Đưa luồng lưu điểm qua `GameScoreSyncService` (`saveScoreParallel`) để thống nhất bộ nhớ đệm ngoại tuyến, bổ sung `GameSoundToggleButton` (vùng chạm `44dp`), chuyển thanh điều khiển trên cùng sang `Row` và sửa lỗi tràn `37px` (commits `a7b3e24`, `4d62de6`).
   - **`Picture Guess` & `Word Scramble` (`T-14`):** Sửa prompt khớp vị trí ảnh, thêm fallback emoji khi mất mạng, căn chỉnh khung ảnh/nút loa, giới hạn vòng lặp shuffle và hỗ trợ từ dài 3–10 ký tự không bị bóp ô (commits `06b9d1e`, `d9b45ff`).
   - **Chuẩn hoá `ADR-08` (`T-15`):** Áp dụng đồng hồ đếm xuôi `MM:SS`, thang điểm chống lạm phát `35–60đ/ván`, tự kết thúc ván khi treo `>= 10 phút` và đồng bộ nút loa cho *Chiếc Cân Toán Học* (commits `06b9d1e`, `719e576`).

4. **Hợp nhất hệ thống Gamification (`ADR-06`, `T-09` — `DONE`):**
   - Thống nhất cơ chế cộng EXP trên toàn ứng dụng qua `XpService`: ngoài luồng OCR (`+15 XP` lưu tài liệu, `+10 XP` tạo thẻ, `+20 XP` hoàn thành game OCR), hoàn thành bài học Toán cộng `+10 XP` và hoàn thành mini-game qua `GameScoreSyncService` quy đổi EXP theo số sao (`1⭐ = +10 XP`, `2⭐ = +15 XP`, `3⭐ = +25 XP`).
   - Hiển thị đồng bộ cấp độ (`Lv.X`) và thanh tiến độ XP trên cả `LearningDashboardScreen` lẫn `ProfileTab`; đã xác minh bằng `gamification_xp_sync_test.dart` đạt.

5. **Chuẩn hoá màu sắc WCAG 2.1 AA, Bảo mật AI, Dọn mã nguồn & An toàn vận hành (`T-03`, `T-04`, `T-10`, `T-12`, `T-16`, `T-17` — `DONE`):**
   - **WCAG 2.1 AA (`T-10`, `T-17`):** Sửa độ tương phản màu sắc đạt `>= 4.5:1` trên màn hình chọn chế độ của 5 mini-games (`Multiplication Table`, `Math Crossword`, `Magic Words`, `English Crossword`, `Sudoku Lobby` — commit `2c94384`) và đồng bộ cụm OCR/Dashboard.
   - **Bảo mật AI `chat-tutor` (`T-03`):** Hoàn tất xác thực JWT từ header `Authorization`, đồng bộ schema `chat_history` và áp dụng quota **30 tin nhắn/ngày/người dùng** (`20261211_chat_quota_limit.sql`); kiểm tra đạt `PASS`.
   - **An toàn vận hành Android-only (`T-16`, `ADR-09`, `ADR-10`):** Đã triển khai `AppInactivityGuard` (`lib/core/widgets/app_inactivity_guard.dart`) bọc tại `lib/main.dart`, tự động dừng TTS và gọi `SystemNavigator.pop()` thoát ứng dụng trên Android khi không tương tác `>= 15 phút` (`app_inactivity_guard_test.dart` đạt).
   - **Tinh gọn mã nguồn (`T-04`, `T-12`):** Hoàn tất đổi gói `vn.childstudy.app`, xoá tài liệu lạc đề `KIEN_TRUC_HE_THONG.md`, viết lại `README.md`, gỡ dấu vết cũ (`nks.`, `driver`, `NKS SCRMAI API`), xoá 5 tệp dead code (`eduword_service.dart`, `flashcard_study_screen.dart`, `mini_game_lobby_screen.dart`, `checkin_celebration_banner.dart`, `mini_game_how_to_play_sheet.dart`), gỡ gói `video_player` và sửa alias `M02/M03/M04` trong `game_rating_logic.dart`.

### 4.2. Hạng mục nghiệm thu thực tế còn lại (theo `docs/TASKS.md` ngày 11/12/2026)
- **`T-18` (`DONE (Auto) / E2E NOT RUN`):** Đã hoàn tất 100% phần tự động — dọn sạch 16 cảnh báo tĩnh, đồng bộ `pubspec.lock` không còn `video_player`, `flutter analyze --no-pub lib test` đạt **`No issues found!` (0 errors, 0 warnings, 0 infos)** và `flutter test --no-pub` đạt **`78/78` ca PASSED (`0` failed)**; chỉ còn bước kiểm thử tương tác đầu-cuối (E2E) trực tiếp trên thiết bị Android thật và đo thực nghiệm OCR (`CER`/`WER`).

> **`[THIẾU MINH CHỨNG]`**: Chụp ảnh màn hình thực tế (Screenshots) trên thiết bị Android chạy bản APK nghiệm thu cho các màn hình: Đăng nhập, `LearnTab`, `OcrStudyScannerScreen` (trước/sau quét), `ScannedDocumentsScreen`, `CreateFlashcardsFromDocScreen`, `CustomOcrGameHubScreen`, `LearningDashboardScreen` và các mini-game sau khi chuẩn hoá WCAG 2.1 AA / `ADR-08`.

---

## CHƯƠNG 5: KIỂM THỬ, ĐÁNH GIÁ VÀ HƯỚNG PHÁT TRIỂN

### 5.1. Kiểm thử tự động & phân tích tĩnh (dữ liệu đã xác minh)
- Bộ kiểm thử tự động trong thư mục `test/` đã được mở rộng bao phủ toàn bộ phân hệ trọng tâm: `learning_module_test.dart`, `flashcard_regression_test.dart`, `auth_session_restore_test.dart`, `game_rating_logic_test.dart`, `word_scramble_design_test.dart`, `gamification_xp_sync_test.dart` (`T-09` đạt), `custom_ocr_game_hub_test.dart` (`T-12` 2/2 đạt), `app_inactivity_guard_test.dart` (`T-16` đạt), cùng các bài kiểm thử logic mini-game và chat/Markdown.
- Ghi nhận lịch sử kiểm thử đã báo cáo:
  - Đợt kiểm thử QA ngày 07/12/2026 (`docs/TEST_REPORT.md`): `29/30` ca đạt (`1` ca `sudoku_solver_test.dart:41` sinh 27/26 ô gợi ý), `flutter analyze --no-pub` đạt `0` lỗi, `0` cảnh báo.
  - Đợt kiểm thử hồi quy `T-14` (`docs/TASKS.md`): `45/45` ca Flutter đạt và các tệp Dart thay đổi sạch lỗi phân tích tĩnh.
  - Đợt tổng nghiệm thu **`T-18`** ngày 11/12/2026 (`docs/TEST_REPORT.md`): `flutter pub get --offline` sạch `video_player`, `flutter analyze --no-pub lib test` đạt **`No issues found!` (`0` errors, `0` warnings, `0` infos)** và toàn bộ **`78/78` ca `flutter test --no-pub` PASSED (`0` failed)**; review UI/UX & Accessibility cho `T-09` (`ProfileTab` Level/XP, tương phản `~6.2–10.6:1`) và `T-16` (`AppInactivityGuard`) đạt `PASSED`.

> **`[THIẾU MINH CHỨNG]`**:
> - Hoàn tất bảng kịch bản kiểm thử đầu-cuối (E2E) trên thiết bị Android thật (`KT-01` đến `KT-10`), kiểm tra phân quyền RLS với hai tài khoản thật trên Supabase và đo thực nghiệm OCR (`CER`/`WER` trên 24 ảnh mẫu theo 3 điều kiện chụp).

### 5.2. Đánh giá ưu điểm và hạn chế
- **Ưu điểm đã xác minh:**
  - Khép kín luồng ba trụ cột: Quản lý học liệu cá nhân – OCR trên thiết bị (có tiền xử lý `OcrPreprocessor`) – Trò chơi hoá hợp nhất (`Score` + `EXP`/`Level` hiển thị đồng bộ trên `LearningDashboardScreen` và `ProfileTab`).
  - Bảo mật và cô lập dữ liệu nhiều lớp: RLS theo `auth.uid()`, kiểm tra JWT & quota `30 tin nhắn/ngày` ở `chat-tutor`, RPC `add_user_xp` an toàn và khoá `SharedPreferences` tách riêng theo tài khoản.
  - Trải nghiệm nhất quán và an toàn trên Android (`ADR-10`): chuẩn tương phản WCAG 2.1 AA (`>= 4.5:1`), timer đếm xuôi giảm áp lực, thang điểm chống lạm phát (`35–60đ/ván`), tự kết thúc ván khi treo `>= 10 phút` (`ADR-08`) và tự động thoát ứng dụng khi không tương tác `>= 15 phút` (`ADR-09`).
- **Hạn chế còn tồn tại:**
  - Chưa có số liệu đo thực nghiệm `CER`/`WER` để lượng hoá mức cải thiện thực tế của `OcrPreprocessor` theo từng điều kiện ánh sáng/góc chụp.
  - Tài liệu/flashcard tạo trong lúc mất mạng chưa có hàng đợi đồng bộ ngược hai chiều lên Supabase.
  - Đang chờ hoàn tất đợt tổng nghiệm thu `T-18` trên thiết bị Android thật.

### 5.3. Hướng phát triển tương lai
- Hoàn tất đợt tổng nghiệm thu cuối cùng (`T-18`) và thực hiện đo đạc thực nghiệm OCR (`CER`/`WER`) trên bộ ảnh chuẩn.
- Xây dựng hàng đợi đồng bộ hai chiều ngoại tuyến cho kho tài liệu OCR và bộ flashcard cá nhân.
- Mở rộng trích xuất từ vựng tiếng Việt có dấu, nhận dạng công thức toán học (Math OCR) và nghiên cứu tích hợp thuật toán lặp lại ngắt quãng (Spaced Repetition) cho phân hệ flashcard.
