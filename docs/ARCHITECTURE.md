# KIẾN TRÚC HỆ THỐNG HOCZITA (`ARCHITECTURE.md`)

> **Đề tài tốt nghiệp:** Xây dựng ứng dụng quản lý học tập tích hợp công nghệ OCR và Trò chơi hóa  
> **Vai trò biên soạn:** Technical Lead & Code Reviewer  
> **Cập nhật lần cuối:** 2026-12-07

---

## 1. Kiến trúc tổng thể

Ứng dụng được xây dựng trên **Flutter (Dart SDK ^3.10.4)** theo hướng **Feature-First + Offline-First + Supabase BaaS**:

```mermaid
flowchart TD
    UI["Presentation Layer\n(lib/features/*/views — 3 Tabs: Học, Chơi, Tài khoản)"]
    State["State Management\n(Riverpod: auth, checkin, hint_quota, chat_context\n+ ValueNotifier: XpService + setState cục bộ)"]
    Service["Core & Feature Services\n(SupabaseService, GameScoreSyncService, XpService,\nScannedDocumentService, CustomFlashcardService,\nLearningProgressService, ChatService)"]
    Local["Local Storage & On-Device ML\n(SharedPreferences, Assets JSON,\nGoogle ML Kit OCR, Flutter TTS)"]
    Cloud["Supabase Cloud\n(Auth, PostgreSQL + RLS, Storage,\nEdge Function: chat-tutor)"]

    UI --> State
    UI --> Service
    State --> Service
    Service --> Local
    Service --> Cloud
```

### Phân chia module (`lib/`)
- `lib/core/`: hằng số (`supabase_constants.dart`, `game_code_registry.dart`, `app_features.dart`), theme (`app_theme.dart`), providers toàn cục, services nền (`supabase_service.dart`, `xp_service.dart`, `game_score_sync_service.dart`, `tts_service.dart`, `vocab_sync_service.dart`, `vietnam_location_service.dart`), widgets dùng chung.
- `lib/features/auth/`: đăng nhập, đăng ký, giữ phiên Supabase (`auth_provider.dart`).
- `lib/features/home/`: điều hướng 3 tab chính (`main_screen.dart`).
- `lib/features/learn/`: **trụ cột OCR & Quản lý học tập** — quét OCR, kho tài liệu, tạo flashcard từ OCR, dashboard tiến độ, bài học Toán/Tiếng Anh, điểm danh streak.
- `lib/features/game/`: **trụ cột Trò chơi hóa** — hub game từ OCR (`custom_ocr_game_hub_screen.dart`), 14+ mini-games Toán/Tiếng Anh, bảng xếp hạng.
- `lib/features/chat/`: trợ lý học tập AI (`chat_service.dart`, `chat_panel.dart`) gọi Edge Function `chat-tutor`.
- `lib/features/profile/`: hồ sơ học sinh, avatar studio, đổi mật khẩu.

---

## 2. Đánh giá hiện trạng kiến trúc

### 2.1. Độ bám sát đề tài (3 trụ cột)
| Trụ cột | Hiện trạng | Khoảng trống / Vấn đề chính |
| :--- | :--- | :--- |
| **1. Công nghệ OCR** | Đã có luồng `OcrStudyScannerScreen` → `ScannedDocumentService` → `CreateFlashcardsFromDocScreen` → `CustomOcrGameHubScreen`. | `OcrPreprocessor` viết sẵn nhưng chưa nối; `extractCandidateWords` chỉ giữ `[a-zA-Z]` làm hỏng tiếng Việt/Toán; Kho tài liệu ẩn sâu bên trong màn hình quét; không xem/chơi lại được Flashcard đã tạo từ tài liệu cũ. |
| **2. Quản lý học tập** | Có `LearningProgressService`, `LearningDashboardScreen` (`fl_chart`), Flashcard, Toán cơ bản. | **Critical:** `LearningDashboardScreen` chưa gắn vào bất kỳ nút điều hướng nào; công thức tiến độ Toán hôm nay đọc nhầm `correct_count` tích lũy; `LearnTab` không tự refresh tiến độ khi quay lại; cache không tách theo `userId`. |
| **3. Trò chơi hóa (Gamification)** | Có `XpService` (XP/Level), `DailyCheckinGameScreen` (Streak), Leaderboard, 14+ mini-games. | **High:** Hệ thống **XP/Level** (chỉ cộng ở OCR) tách đôi với **Score/Stars** (ở 14 mini-games); nhiều game trùng cơ chế/lệch đề tài (`EnglishBubbles` tắt bằng flag nhưng giữ 2,446 dòng, `SudokuMultiplayer`). |

### 2.2. Dấu vết công ty (NKS / SData) & Tài liệu
- **Đã hoàn tất:** Tách sạch API công ty (`sdata.io.vn`, `online.nks.vn`, `account.nks.vn`), xóa `api_service.dart`, `scrmai_api_service.dart`, `english_bubbles_game_screen.dart`, CCCD/KYC, `bookings`, 3 Edge Functions cũ; **đã đổi Package ID & Bundle ID sang `vn.childstudy.app`**.
- **Còn sót nhỏ (cần dọn nốt ở `T-04`):**
  - Filter `nks.`/`driver` và email cá nhân hardcode trong `supabase_service.dart`.
  - Root repo vẫn còn `KIEN_TRUC_HE_THONG.md` (nhầm đề tài Native Android Java — Toán Phân số lớp 4–5); `README.md` vẫn nhắc NKS API.

### 2.3. Hệ thống màu sắc & Design System
- **Điểm đạt:** Thống nhất light theme Cobalt (`#0047AB`), font chính `Baloo 2` (trừ 2 màn hình flashcard dùng `Nunito`).
- **Điểm lệch (High / Medium):**
  - ~73% màu sắc bị hardcode (`1,577` hardcode vs `572` token); `Theme.of(context).colorScheme` hầu như không được dùng (9 lần).
  - Phân mảnh sắc thái: 14 mã xanh dương, 11 mã xanh lá, 3–4 mã đỏ báo lỗi, 7 mã nền gần trắng.
  - **Cụm OCR & Dashboard** đang dùng Material mặc định (`AppBar` đặc đổi màu `#2563EB`/`#7C3AED`/`#D97706`, `Colors.blue.shade50`, không dùng `AppColors`), lệch ngôn ngữ thiết kế so với phần còn lại của app.

### 2.4. Bảo mật (Security Posture)
- **Tốt:** Các bảng chính bật RLS; migration `20261206_secure_add_user_xp.sql` kiểm tra `auth.uid()` cho RPC `add_user_xp`.
- **Critical:** Edge Function `supabase/functions/chat-tutor/index.ts` không xác thực JWT `Authorization` (tin tưởng `userId` từ body), CORS `*`, `request_chat_quota` luôn trả `allowed: true`, và câu lệnh insert `chat_history` dùng sai tên cột so với `supabase/schema.sql`.
- **Medium:** Policy `Allow public read access to profiles` dùng `using (true)` cho phép đọc mọi cột của bảng `profiles`.

### 2.5. Chất lượng mã nguồn, Độ đồng nhất Mini-games & Dead Code
- **God files:** 8 màn hình game dài `1,000–2,689` dòng; `SupabaseService` dài 954 dòng; `ChatService` dài 1,270 dòng.
- **Lệch đồng nhất giữa các Mini-games (`lib/features/game/views/`):**
  - *Lưu điểm:* 9/12 game dùng `GameScoreSyncService`, riêng `sudoku_game_screen.dart` gọi thẳng `SupabaseService.saveScore` (bỏ qua local cache và sẽ sót cộng XP khi triển khai `T-09`); `custom_ocr_game_hub_screen.dart` chỉ cộng XP, không lưu `game_scores`.
  - *Widget dùng chung bị bỏ quên:* `MiniGameTimer` (0 caller), `MiniGameHowToPlaySheet` (chỉ gọi từ file dead `mini_game_lobby_screen.dart`), `ResultReportSheet` (chỉ dùng ở 1 game `magic_number_path`, còn lại 5 kiểu màn hình kết quả khác nhau), `GameVideoDemoDialog` (chỉ 1 game `english_crossword`).
  - *Tính năng hỗ trợ không đều:* `GameSoundToggleButton` thiếu ở 4 game (`sudoku`, `word_scramble`, `daily_checkin`, `custom_ocr_game_hub`); `hintQuotaProvider` chỉ nối ở 1 game (`magic_words`); `chatContextProvider` chỉ nối ở 2 game (`magic_words`, `sudoku`).
  - *Giao diện & ngôn ngữ:* 6 màu nền Scaffold khác nhau, trộn `AppBar` và `CustomHeader`, `custom_ocr_game_hub_screen.dart` trộn tiếng Việt (nút bấm) và tiếng Anh (dialog kết quả). Quy tắc không gắn emoji vào nhãn độ khó được tuân thủ tốt.
  - *Đánh giá sâu `Word Scramble` & `Picture Guess` (2026-12-08):*
    - `Word Scramble` (`1,073` dòng) có màn hình chơi tuân thủ `AppColors` + responsive tốt nhất trong nhóm game và đã tuân thủ `ADR-07` (báo kết quả ở màn tổng kết cuối ván), nhưng vẫn còn: rủi ro vòng lặp vô hạn `do-while` nếu chuỗi 1 ký tự, `Image.network` chưa cache + hardcode ảnh `RAINBOW`, ô chữ dùng `Row`+`Expanded` bị bóp nhỏ với từ 9–10 chữ cái, màn hình tổng kết lệch màu và không hiển thị loading khi `_isSavingScore`, rebuild 60fps do `_timerController.addListener(setState)`.
    - `Picture Guess` (nằm trong God-file `multiple_choice_game_screen.dart` `2,578` dòng) có cache ảnh tốt nhưng: chữ prompt `"picture above"` bị ngược vị trí với ảnh nằm dưới, mất mạng/lỗi ảnh chỉ hiện icon `broken_image` (thiếu fallback emoji → hỏng gameplay offline), hardcode `111` mã màu, ảnh cắt `BoxFit.cover` 136×136, rebuild 60fps cả màn hình, và thang điểm lệch mạnh (`+3đ/câu` vs `+20đ/câu` ở `Word Scramble`).
  - *Đánh giá giao diện & tương phản màu các mini-game có mode (2026-12-09):*
    - Tồn tại 3 kiểu màn hình chọn mode: **Tower Tier** (4 game: `Math Crossword`, `English Crossword`, `Magic Words`, `Multiplication Table` — bố cục đẹp, tuân thủ không emoji độ khó), **Lobby Đấu Trường** (`Sudoku Lobby`), và **List Hub** (`Custom OCR Game Hub` — tương phản Cobalt đạt `8.44:1`).
    - **Lỗi tương phản WCAG 2.1 AA (`High`) ở màn hình chọn mode bên ngoài:** Hero Banner `Multiplication Table` (`#CFE5FF`/`#FFFFFF` trên `#00A3FF` chỉ đạt `2.12–2.73:1`), Badge cam `#FFFFFF` trên `#F59E0B` (`2.15:1`), Badge cyan `#FFFFFF` trên `#06B6D4` (`2.43:1`), Footer Card `#94A3B8` trên `#FFFFFF` ở cả 4 game Tower Tier (`2.56:1`), chữ mức Dễ `#10B981` trên `#FFFFFF` ở `Sudoku Lobby` (`2.54:1`). Cần hạ tông đậm nhẹ cho các cặp màu trên để đạt `>= 4.5:1` (`T-17`).
- **Dead code (5 file không dùng trong luồng chạy thật):** `eduword_service.dart`, `flashcard_study_screen.dart`, `mini_game_lobby_screen.dart`, `checkin_celebration_banner.dart`, `mini_game_how_to_play_sheet.dart` (+ 2 file chưa nối: `learning_dashboard_screen.dart`, `ocr_preprocessor.dart`). *(Lưu ý: `mini_game_timer.dart` **đang được dùng** qua `GameCountUpTimer`, không phải dead code).*
- **Test coverage phân hệ Học tập:** `0/10` file test trong `test/`.

---

## 3. Quyết định kỹ thuật (Architecture Decision Records — ADR)

- **ADR-01 (Refactor thực dụng):** Không viết lại 8 màn hình mini-game 2,000+ dòng ở giai đoạn bảo vệ đồ án. Tập trung chuẩn hóa và sửa lỗi dứt điểm trên luồng cốt lõi của đề tài: *OCR → Kho tài liệu → Flashcard → Game OCR → Dashboard Quản lý học tập → Hồ sơ XP/Level*.
- **ADR-02 (Độc lập hạ tầng & thương hiệu):** Chuyển định danh ứng dụng sang cá nhân/đồ án (đề xuất `vn.hoczita.app`), xóa toàn bộ dấu vết `NKS`/`SCRMAI`/`driver` và tài liệu lạc đề.
- **ADR-03 (Cache cô lập theo người dùng):** Toàn bộ khóa `SharedPreferences` lưu dữ liệu học tập (XP, tài liệu OCR, flashcard, tiến độ Toán/Anh) bắt buộc gắn phạm vi `userId` và dọn sạch khi đăng xuất để tránh rò rỉ dữ liệu giữa tài khoản.
- **ADR-04 (Xác thực server-side cho AI):** `chat-tutor` bắt buộc xác thực JWT từ header `Authorization` qua `supabase.auth.getUser(jwt)`, bỏ tin tưởng `userId` từ body, đồng bộ schema `chat_history` và bật quota thật.
- **ADR-05 (Chuẩn hóa màu sắc trọng tâm):** Mở rộng `AppColors` thêm các token còn thiếu (`textMuted`, `surfaceSubtle`, `warning`, `borderLight`, `correct`, `wrong`) và đồng bộ hóa toàn bộ cụm OCR + Dashboard về chuẩn Cobalt `#0047AB` + nền `AppColors.background` + font `Baloo 2`.
- **ADR-06 (Mô hình Gamification 2 chỉ số — Phương án A, Đã chốt):** Phân tách rõ vai trò giữa **Score** và **EXP** nhưng nối liền vòng lặp:
  - **Score (`game_scores.score` / `profiles.total_score`):** Đo hiệu suất từng ván mini-game (quy đổi 1–3⭐, kỷ lục cá nhân, đua Top BXH theo tháng/từng game).
  - **EXP (`profiles.xp` / `profiles.level`):** Đơn vị tích lũy chung của toàn ứng dụng, không bao giờ giảm, cộng từ mọi hoạt động học tập: Quét & lưu tài liệu OCR (`+15 XP`), Tạo Flashcard (`+10 XP`), Hoàn thành Game OCR (`+20 XP`), Hoàn thành bài học Toán/Anh (`+10 XP`), và Hoàn thành Mini-game (quy đổi theo số sao: 1⭐ `+10 XP`, 2⭐ `+15 XP`, 3⭐ `+25 XP`) → tăng **Level** (`floor(xp / 100) + 1`) hiển thị đồng bộ trên cả `LearningDashboardScreen` và `ProfileTab`.
- **ADR-07 (Chuẩn báo cáo kết quả sau cùng cho Mini-games dạng câu hỏi — Đã chốt):**
  - Với đại đa số mini-game dạng chuỗi câu hỏi có đáp án (thường 10 câu, như `Picture Guess`, `Flashcard Speed`, `Counting`, `Math Ops`, `Comparison`, `Word Scramble`, `Multiplication Table`): **không** tiết lộ đúng/sai ngay trong lúc chơi (chỉ ghi nhận trạng thái đã chọn/đã nộp rồi chuyển câu nhanh), toàn bộ kết quả đúng/sai và đối chiếu từng câu được báo cáo tập trung ở **màn hình Tổng kết cuối ván** (`_buildResultsTable` + dialog chi tiết từng câu).
  - **Ngoại lệ:** Các game giải bảng/lưới hoặc tương tác không theo 10 câu độc lập (`Math Crossword`, `English Crossword`, `Magic Words`, `Memory Match`, `Sudoku`, `Magic Number Path`, `Math Bubbles`) được giữ cơ chế phản hồi trực tiếp phù hợp với gameplay riêng.
- **ADR-08 (Timer đếm xuôi tổng thời gian, Chống lạm phát điểm & Auto-end khi treo 10 phút — Đã chốt):**
  - Toàn bộ mini-games dạng 10 câu hỏi (`Flashcard Speed`, `Picture Guess`, `Word Scramble`, `Counting`, `Math Ops`, `Comparison`, `Multiplication Table`) dùng **Timer đếm xuôi tổng thời gian (`GameCountUpTimer` / `Timer.periodic(1s)`)** từ câu 1 đến câu 10 thay vì ép hết giờ từng câu (bỏ `AnimationController` 60fps & lỗi timeout từng câu).
  - **Thang điểm vừa phải chống lạm phát** (tập trung tại `lib/features/game/utils/game_rating_logic.dart` — `QuestionGameScoringConfig`, mỗi ván tối đa `35–60 điểm`):
    - Nhóm Cơ bản (`counting`, `flashcard_speed`): `3đ/câu` + tối đa `+5đ` speedBonus (tối đa `35đ`, `par = 45s`).
    - Nhóm Trung bình (`comparison`, `math_ops`, `picture_guess`): `4đ/câu` + tối đa `+8đ` speedBonus (tối đa `48đ`, `par = 60s`).
    - Nhóm Trung bình–Khó (`multiplication_table` Dễ/TB/Khó): `3 / 4 / 5đ/câu` + tối đa `+5 / +8 / +10đ` speedBonus (`par = 50s / 65s / 80s`).
    - Nhóm Khó (`word_scramble`): `5đ/câu` + tối đa `+10đ` speedBonus (tối đa `60đ`, `par = 90s`).
    - `speedBonus` **chỉ cộng khi `correctCount >= 6`** và `elapsedSeconds <= parTimeSeconds`.
    - Sao: `3⭐` khi `correctCount >= 9` và `elapsedSeconds <= parTimeSeconds * 1.2`; `2⭐` khi `correctCount >= 7` (hoặc `>= 9` nhưng quá thời gian); `1⭐` khi `correctCount >= 4`; `0⭐` khi `< 4`.
  - **Quy định treo 10 phút (`600s`) trong mini-game:** Theo dõi mốc tương tác gần nhất trong ván; nếu không có tương tác liên tục `>= 10 phút` (`600s`), **tự động kết thúc ván** (lưu các câu đã làm, câu còn lại tính chưa trả lời, `speedBonus = 0`, trần `duration_seconds <= 600`) và hiện thông báo lý do kết thúc.
- **ADR-09 (Tự động thoát ứng dụng khi không tương tác `>= 15 phút` — Đã chốt):**
  - Bọc toàn bộ ứng dụng tại root (`lib/main.dart`) bằng `AppInactivityGuard` sử dụng `Listener(behavior: HitTestBehavior.translucent)` kết hợp `WidgetsBindingObserver` kiểm tra theo mốc thời gian thực (`DateTime.now().difference(_lastActivityAt) >= Duration(minutes: 15)` — hoạt động đúng cả khi app bị Android tạm dừng ở nền rồi mở lại).
  - Khi vượt `15 phút` không tương tác: dừng TTS/timer, giải phóng trạng thái an toàn và gọi trực tiếp `SystemNavigator.pop()` để thoát ứng dụng trên **Android**.
- **ADR-10 (Phạm vi nền tảng — Chỉ tập trung Android, Đã chốt):**
  - Dự án tập trung triển khai, tối ưu giao diện và kiểm thử **duy nhất cho thiết bị Android** (`applicationId = vn.childstudy.app`). Không cần viết nhánh xử lý, cấu hình hoặc kiểm thử tương thích riêng cho iOS ở các đợt triển khai tiếp theo.
- **ADR-11 (Điều phối đa Terminal bằng Git Source of Truth — Đã chốt):**
  - Sử dụng Git (`git status -s`, `git diff --stat`, `git log --oneline --graph --all -n 10`, `git worktree list`) làm nguồn đối chiếu tiến độ duy nhất giữa **Dev T1** (Core/Backend/OCR/XP/Guard) và **Dev T5** (Mini-games UI/Timer/Point-Star). T1 & T5 không cần tự viết log markdown thủ công; **T2 (Architect & Review)** tự đọc Git diff/log để phát hiện xung đột file, review chất lượng và cập nhật `ARCHITECTURE.md`, `TASKS.md`, `HANDOFF.md` bàn giao cho **T4 (Documentation)**.
- **ADR-12 (2026-12-17 — Ràng buộc phạm vi tuyệt đối Chatbot HocDi):**
  - **Phạm vi duy nhất được phép (`inScope`):**
    1. **Toán cấp 1 (Tiểu học lớp 1–5):** Đếm số, cộng/trừ/nhân/chia số tự nhiên, bảng cửu chương, so sánh (`<`, `>`, `=`), phân số & số thập phân cơ bản, tìm `x` đơn giản, đơn vị đo lường, chu vi/diện tích hình học phẳng cơ bản, bài toán có lời văn tiểu học.
    2. **Tiếng Anh sơ cấp 1 (Pre-A1 / A1):** Từ vựng cơ bản, phát âm/IPA, dịch từ/câu ngắn Anh–Việt & Việt–Anh, mẫu câu giao tiếp và ngữ pháp nền tảng (to be, hiện tại đơn/tiếp diễn, số ít/nhiều, a/an/the, câu hỏi Wh- cơ bản).
    3. Chào hỏi ngắn và hướng dẫn sử dụng ứng dụng HocZiTa.
  - **Cấm tuyệt đối (`outOfScope`):** Toán cấp 2, cấp 3, Đại học (phương trình bậc 2/3, hệ phương trình, đạo hàm, tích phân, giới hạn `lim`, logarit, lượng giác `sin/cos/tan`, vector, ma trận, số phức, hình học giải tích `Oxyz`, xác suất thống kê cao cấp...); mọi môn học khác (Vật lý, Hóa học, Sinh học, Lịch sử, Địa lý, Ngữ văn/làm văn, GDCD, Tin học/lập trình, Kinh tế, Y học, Chính trị...); mọi ngôn ngữ khác ngoài Tiếng Anh–Tiếng Việt (Trung, Nhật, Hàn, Pháp, Đức, Nga, Thái... kèm ký tự CJK/Kana/Hangul/Cyrillic/Ả Rập); chủ đề ngoài học tập & mọi dạng Prompt Injection.
  - **Quy tắc phản hồi chuẩn (bắt buộc giữ xưng hô `HocDi`/`mình` – `bạn`):**
    - **Câu mơ hồ (`ambiguous` — không rõ môn, thiếu nội dung cụ thể):** Hỏi lại làm rõ — *"Bạn muốn hỏi về môn Toán cấp 1 hay Tiếng Anh cơ bản? Hãy nêu rõ bài toán hoặc từ/câu tiếng Anh bạn cần HocDi hỗ trợ nhé!"*
    - **Câu ngoài phạm vi (`outOfScope`):** Từ chối thẳng, tuyệt đối không trả lời kèm đáp án/kiến thức ngoài phạm vi — *"Xin lỗi, câu hỏi này vượt ngoài phạm vi cho phép của mình. HocDi chỉ hỗ trợ Toán cấp 1 và Tiếng Anh cơ bản thôi bạn nhé!"*
  - **Kiến trúc thực thi 3 lớp (Defense-in-Depth):**
    1. **Client Pre-Filter (`lib/features/chat/services/chat_scope_guard.dart`):** Chặn tức thì trên máy (cả có dấu & không dấu), không gọi server, không trừ quota `30 lượt/ngày`, hoạt động cả offline.
    2. **Server-side Guard + Strict `SYSTEM_PROMPT` (`supabase/functions/chat-tutor/index.ts`):** Tiền kiểm `classifyScope(message)` trước khi gọi LLM (chặn cả gọi trực tiếp Edge Function), khóa cứng `SYSTEM_PROMPT` chống Prompt Injection và hạ `temperature` từ `0.7` xuống `0.3`.
    3. **Kiểm thử đối kháng (`test/chat_scope_guard_test.dart`):** Tối thiểu 25 test cases phủ 5 nhóm (Toán cấp 1, Tiếng Anh sơ cấp, Toán cấp 2–3/ĐH, Môn/Ngôn ngữ khác, Prompt Injection & câu mơ hồ) chạy tự động trên GitHub Actions CI.
