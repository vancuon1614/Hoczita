# TÀI LIỆU BÀN GIAO CHO DEVELOPER (`HANDOFF.md`)

> **Người bàn giao:** Technical Lead & Code Reviewer  
> **Ngày bàn giao:** 2026-12-07  
> **Tài liệu liên kết:** [ARCHITECTURE.md](file:///C:/Personal/HocZiTa/docs/ARCHITECTURE.md) | [TASKS.md](file:///C:/Personal/HocZiTa/docs/TASKS.md)

---

## 1. Bối cảnh & Mục tiêu đợt triển khai

Sau 2 lượt rà soát toàn hệ thống và kiểm thử chi tiết phân hệ Học tập (`lib/features/learn/` + `custom_ocr_game_hub_screen.dart`), hệ thống đã có nền tảng tốt nhưng tồn tại **6 nhóm rủi ro Critical** (crash `RandomFlashcardScreen`, `LearningDashboardScreen` chưa gắn menu, lỗ hổng JWT + lỗi schema `chat-tutor`, còn `com.nks.hoczita_app`, tài liệu lạc đề ở root) và nhiều lỗi nghiệp vụ ở mức **High** (sai tiến độ Toán theo ngày, trộn cache khi đổi tài khoản, bộ lọc Flashcard nâng cao không hoạt động, cụm OCR lệch hệ màu).

Developer triển khai tuần tự theo `docs/TASKS.md` từ **Giai đoạn 1 → Giai đoạn 2 → Giai đoạn 3**.

---

## 1.5. Phân công & Ranh giới File giữa 2 Terminal Dev (Chống xung đột)

> **Quy trình đối chiếu không tốn token (Git Source of Truth):**
> - **Dev T1 & Dev T5** tập trung viết code & chạy test, **không cần tự ghi chép markdown thủ công** sau mỗi bước.
> - **T2 (Architect & Code Reviewer)** chủ động đọc `git status -s`, `git diff --stat`, `git log --oneline --graph --all -n 10` (và `git worktree list` nếu tách worktree) để kiểm tra tiến độ, phát hiện đụng chạm file giữa T1 và T5, rồi tổng hợp vào `docs/ARCHITECTURE.md`, `docs/TASKS.md`, `docs/HANDOFF.md` phục vụ **T4 (Documentation)**.
> - *(Khuyến nghị nếu chạy song song nhiều file:* nên commit 1 mốc sạch rồi tách nhánh/worktree `dev-t1` và `dev-t5`, vì hiện cả 2 đang cùng nằm trên working tree `ban-tam-thoi` với 70 file chưa commit).*

| Terminal | Task phụ trách | Vùng file sở hữu (File Ownership) | Lưu ý không đụng nhau |
| :--- | :--- | :--- | :--- |
| **T3** *(Must fix `1, 2, 3`)* | `T-03` (JWT, `chat_history`, quota) + `T-04` tài liệu (`KIEN_TRUC_HE_THONG.md`, `README.md`) | `supabase/functions/chat-tutor/index.ts`, `supabase/schema.sql`, `supabase/migrations/`, `KIEN_TRUC_HE_THONG.md`, `README.md` | Không đụng `lib/**`, `pubspec.yaml`, `test/**`. |
| **T1** *(Nice to have `9, 10` — nhẹ quota)* | `T-12` phần OCR game (`Random(42)` + khóa double-tap `_completed` khi `addXp(20)`) | `lib/features/game/views/custom_ocr_game_hub_screen.dart`, `test/custom_ocr_game_hub_test.dart` | Không đụng bất kỳ file nào ngoài `custom_ocr_game_hub_screen.dart`. |
| **T5** *(Should fix `4, 5, 6, 7, 8` + `T-18`)* | `T-09`, `T-16`, `T-12` (dead code, `video_player`, `m03/m04`), `T-04` code (`supabase_service`, `game_code_registry`), và **`T-18` (Test toàn bộ hệ thống)** | `lib/main.dart`, `lib/core/**`, `profile_tab.dart`, `counting/math_ops_lesson_screen.dart`, `game_rating_logic.dart`, 5 dead files, `pubspec.yaml`, các test mới | Cấm đụng file của T3 (`supabase/**`, `README.md`, `KIEN_TRUC_HE_THONG.md`) và T1 (`custom_ocr_game_hub_screen.dart`). |

---

## 2. Ràng buộc dự án bắt buộc tuân thủ

1. **Không tự động build APK:** Chỉ build APK khi người dùng yêu cầu trực tiếp.
2. **Không tự động push Git:** Chỉ push khi người dùng yêu cầu rõ ràng `"hãy push lên git"`.
3. **Giao diện độ khó Mini-game:** Không gắn emoji/icon không cần thiết (`🌱`, `⚡`, `👑`...) vào nhãn độ khó/tab; giữ dạng văn bản chuyên nghiệp.
4. **Không refactor lan man:** Không viết lại 8 màn hình mini-game lớn (`1,000–2,491` dòng); chỉ sửa đúng phạm vi từng task trong `docs/TASKS.md`.
5. **Chỉ tập trung Android (`ADR-10`):** Không cần triển khai, chỉnh sửa cấu hình hay xử lý nhánh tương thích riêng cho iOS ở các đợt triển khai tiếp theo.

---

## 3. Các quyết định đã chốt từ Chủ dự án (2026-12-07)

| Hạng mục | Quyết định đã chốt | Trạng thái hiện tại |
| :--- | :--- | :--- |
| **Gamification (`T-09`, `ADR-06`)** | **Phương án A:** Giữ Score cho thành tích/BXH từng game; EXP là đơn vị tích lũy chung toàn app (OCR + Flashcard + Bài học + Mini-game → Level). | `TODO` — Developer triển khai ở đợt tới. |
| **Package ID / Bundle ID (`T-04`)** | Đã đổi sang **`vn.childstudy.app`** (Android & iOS). | Đã xong phần Package ID; còn dọn nốt `KIEN_TRUC_HE_THONG.md`, `README.md`, filter `nks.`/`vanncuong`. |
| **Tinh gọn tính năng dư thừa (`T-12`)** | Đã xóa `english_bubbles`, CCCD/KYC, `bookings`, `api_service`, `scrmai_api_service`; giữ `vn-geo` 2 cấp. | Còn xóa nốt 6 file dead code không dùng (`eduword_service`, `flashcard_study_screen`, `mini_game_lobby_screen`, `checkin_celebration_banner`, `mini_game_timer`, `mini_game_how_to_play_sheet`). |
| **Bộ lọc `AdvancedFlashcardScreen` (`T-07`)** | Giữ bản suy luận CEFR hiện tại, mở rộng/tinh chỉnh thêm ở lần sau. | `DONE` (đợt hiện tại). |
| **Báo cáo kết quả Mini-game (`ADR-07`)** | Các game dạng chuỗi câu hỏi có đáp án (10 câu: `Picture Guess`, `Word Scramble`, `Flashcard Speed`, `Counting`, `Math Ops`, `Comparison`, `Multiplication Table`) **không** báo đúng/sai ngay giữa ván, chỉ báo cáo chi tiết ở màn hình Tổng kết cuối ván. Ngoại lệ: `Crossword`, `Magic Words`, `Memory Match`, `Sudoku`, `Magic Number Path`, `Math Bubbles`. | Đã chốt & đồng bộ vào `T-14`. |
| **Timer & Point/Star Mini-game 10 câu (`ADR-08`)** | Dùng **Timer đếm xuôi tổng thời gian** từ câu 1 → câu 10; thang điểm vừa phải chống lạm phát (`3–5đ/câu`, tối đa `35–60đ/ván`) trong `game_rating_logic.dart`; **treo `>= 10 phút` không tương tác tự động kết thúc ván**. | `IN_REVIEW` (`T-15` — đã triển khai & 52/52 test pass). |
| **Tự động thoát app khi idle `>= 15 phút` (`ADR-09`)** | Bọc `AppInactivityGuard` ở root `main.dart`; không tương tác `>= 15 phút` (kể cả quay lại từ background) → dừng TTS/timer và gọi `SystemNavigator.pop()` thoát app trên Android. | `TODO` (`T-16`). |
| **Phạm vi nền tảng (`ADR-10`)** | **Chỉ tập trung thiết bị Android**, không triển khai hoặc tối ưu riêng cho iOS nữa. | Đã chốt. |

---

## 4. Lưu ý kỹ thuật quan trọng cho Developer khi triển khai

- **`T-01` (`RandomFlashcardScreen`):** Lỗi nằm ở `initState()` gọi `_generateMoreCards(10)` mà bên trong hàm này gọi `precacheImage(..., context)`. Tách tham số `bool precache = true` (truyền `false` khi gọi từ `initState`, để `addPostFrameCallback` ở L64 đảm nhiệm precache lần đầu).
- **`T-03` (`chat-tutor`):**
  - Lấy token từ `req.headers.get("Authorization")`, gọi `admin.auth.getUser(jwt)` để lấy `user.id`.
  - Kiểm tra kỹ bảng `chat_history` thực tế đang chạy trên Supabase Production xem đang dùng schema `(profile_id, user_message, ai_reply, screen_context)` như `supabase/schema.sql` hay schema `(user_id, role, message, context)` như `index.ts` trước khi deploy migration để tránh lệch production.
- **`T-05` (Cô lập cache theo `userId`):** Khi user chưa đăng nhập (Guest) hoặc ở Offline Demo Mode, dùng key prefix riêng (`guest` / `demo_student`) và dọn sạch trạng thái in-memory (`XpService.notifier`, cache trong `AdvancedVocabApiService`) khi `signOut()`.
- **`T-06` (Tiến độ Toán hôm nay):** Nếu thêm cột `daily_correct_count` vào `learning_progress`, nhớ tạo file migration SQL mới trong `supabase/migrations/` kèm fallback an toàn nếu client chạy trước khi DB áp migration.
- **`T-08` (UUID `document_id`):** Validate bằng regex UUID trước khi gửi lên Supabase; nếu tài liệu đang là local ID (`doc_...`), đẩy tài liệu lên `scanned_documents` trước hoặc giữ flashcard ở local queue cho đến khi tài liệu có UUID thật.
- **`T-09` (Gamification Phương án A — `ADR-06`, Đã chốt):**
  - Không thay đổi logic bảng xếp hạng theo `total_score` / `game_scores`.
  - Tại `GameScoreSyncService.syncScore(...)`, sau khi lưu điểm thành công, gọi `XpService.instance.addXp(xpReward, reason: 'game_$gameName')` với bảng quy đổi: `1⭐ = 10 XP`, `2⭐ = 15 XP`, `3⭐ = 25 XP` (chặn cộng trùng nếu cùng 1 phiên chơi bị gọi lặp).
  - Trên `ProfileTab`, lắng nghe `XpService.instance.notifier` bằng `ValueListenableBuilder<XpState>` để hiển thị badge `Lv.X` và thanh tiến độ XP tự cập nhật tức thì.
- **`T-11` (`extractCandidateWords`):** Dùng regex Unicode `RegExp(r"[^\p{L}0-9'-]", unicode: true)` để giữ nguyên tiếng Việt có dấu thay vì `[^a-zA-Z]`.
- **`T-13` (Đồng bộ tối thiểu Mini-games):** Chỉ chuyển `sudoku_game_screen.dart` (L362) qua `GameScoreSyncService` và bổ sung `GameSoundToggleButton` ở `custom_ocr_game_hub_screen.dart` / `word_scramble_game_screen.dart`. **Không** refactor lại toàn bộ 5 kiểu dialog kết quả hay gom 8 game lớn về 1 template trong đợt tốt nghiệp này vì rủi ro hồi quy cao hơn lợi ích.
- **`T-14` (`Picture Guess` & `Word Scramble`):**
  - Với `Picture Guess`, chỉ cần đổi câu prompt thành `"Which English word matches this picture?"` (hoặc đưa ảnh lên trên) và truyền fallback emoji theo `correctAnswer` trong `errorWidget` của `CachedNetworkImage`. Không cần tách `Picture Guess` ra khỏi `MultipleChoiceGameScreen` lúc này.
  - Với `Word Scramble`, lưu ý giữ nguyên các `Key` test đang dùng trong `test/word_scramble_design_test.dart` (`word-scramble-clue`, `word-scramble-clue-text`, `word-scramble-image`, `word-scramble-letters`) để không làm gãy widget test hiện có.
- **`T-15` (Timer đếm xuôi, Chống lạm phát điểm & Auto-end 10p — `ADR-08`):**
  - Mở rộng trực tiếp trong `lib/features/game/utils/game_rating_logic.dart` với thang điểm gọn `3–5đ/câu` (tối đa `35–60đ/ván`); dùng chung `GameCountUpTimer.formatSeconds(...)` đã có sẵn (nhớ **không xóa** `mini_game_timer.dart` ở `T-12`).
  - Trong ván chơi, cập nhật `_lastInteractionAt` ở mọi thao tác chọn đáp án / bấm nút; khi `DateTime.now().difference(_lastInteractionAt) >= Duration(minutes: 10)` thì tự gọi `_endGame()` (không cộng `speedBonus`, chặn trần `duration_seconds <= 600`).
- **`T-16` (Tự động thoát app sau 15p idle — `ADR-09`, Android-only theo `ADR-10`):**
  - Gọi trực tiếp `SystemNavigator.pop()` sau khi `TtsService.instance.stopAll()` (không cần nhánh fallback cho iOS).
  - Phải kiểm tra `DateTime.now().difference(_lastActivityAt)` trong `didChangeAppLifecycleState(AppLifecycleState.resumed)` vì Android có thể tạm dừng `Timer` khi app ở nền.
- **`T-17` (Tương phản màu WCAG 2.1 AA màn hình chọn Mode):**
  - Chỉ tinh chỉnh mã màu gradient/chữ theo bảng trong `TASKS.md`, **không** refactor gộp `_buildTowerTierCard` thành widget mới nếu không cần thiết để tránh phát sinh hồi quy ở 4 file lớn.

---

## 5. Checklist nghiệm thu trước khi gửi lại Technical Lead Review

Trước khi báo hoàn thành mỗi giai đoạn, Developer cần đính kèm bằng chứng:
- [ ] `flutter analyze` trả về **0 errors** (và không phát sinh warning mới ở các file vừa sửa).
- [ ] `flutter test` đạt **100% pass** (bao gồm các test mới viết cho `features/learn/`).
- [ ] Không còn từ khóa `com.nks`, `SCRMAI`, email cá nhân hardcode trong mã nguồn ứng dụng (sau `T-04`).
- [ ] Đã kiểm tra thực tế luồng: *Đăng nhập → Quét OCR → Lưu kho → Tạo Flashcard → Chơi Game OCR → Xem Dashboard → Đăng xuất → Đổi sang tài khoản khác*.
- [ ] Cập nhật trạng thái từng task tương ứng trong `docs/TASKS.md` từ `TODO` → `IN_REVIEW`.

---

## Cập nhật Primary Developer

### T-14 — Logic Word Scramble và Picture Guess

- Word Scramble xáo chữ một lần rồi đổi hai ký tự khác nhau nếu cần, bảo đảm kết thúc với chuỗi rỗng hoặc toàn ký tự giống nhau.
- Kho từ hỗ trợ 3–10 chữ cái. Ô chữ xuống hàng và giữ chiều rộng tối thiểu 32 px. Khung gợi ý có chiều cao tối thiểu để tránh tràn khi từ dài làm bảng chữ tăng số hàng.
- Word Scramble dùng `CachedNetworkImage`, hiện tổng kết ngay khi kết thúc và hiển thị nút đang lưu. Đồng hồ hai màn chỉ rebuild khi đổi giây.
- Picture Guess có prompt không phụ thuộc vị trí ảnh và dùng emoji theo đáp án khi ảnh lỗi. Lỗi precache được xử lý để tiếp tục màn chơi.
- ADR-07 tiếp tục áp dụng. Chưa nghiệm thu mạng và lưu điểm trên thiết bị thật.
- Kiểm thử sau sửa đạt 45/45 ca Flutter. Phân tích tĩnh các tệp Dart thay đổi không phát hiện lỗi. Ca hồi quy gồm shuffle chuỗi rỗng/ký tự lặp, giữ đủ ký tự, ảnh Picture Guess lỗi và ô chữ 10 ký tự rộng tối thiểu 32 px trên màn hình 360 px.

### Giao diện Word Scramble

- [Màn hình Word Scramble](../lib/features/game/views/word_scramble_game_screen.dart) đã trở về bố cục trước lần thu gọn. Ảnh nằm giữa phía trên câu ví dụ và hàng Hint, Reset, Submit nằm trong phần nội dung cuộn.
- Ảnh chừa 5 px ở mỗi mép trong vùng hiển thị và dùng `BoxFit.contain` để giữ tỉ lệ gốc.
- Trong 3 giây cuối, chỉ số đếm ngược chuyển đỏ. Widget test đối chiếu màu nền, nhãn Time và số đếm giữa trạng thái thường và cảnh báo.
- [Widget test Word Scramble](../test/word_scramble_design_test.dart) kiểm tra ảnh, bộ đếm giờ và thao tác trên bảng chữ ở 360 × 720. Toàn bộ 41 ca Flutter đạt. Phân tích tĩnh hai tệp Dart sạch lỗi. Chưa kiểm tra trên thiết bị thật.

### Hoàn tác bố cục màn chơi dùng chung

- Đã khôi phục giao diện trước đợt đồng bộ ở Word Scramble, trắc nghiệm, So Sánh, Bảng Cửu Chương, OCR Flashcard Speed Run và OCR Word Scramble. Đã gỡ widget bố cục chung.
- Toàn bộ 40 ca Flutter đạt. Phân tích tĩnh các tệp Dart đã hoàn tác không phát hiện lỗi. Chưa kiểm tra trên thiết bị thật.

---

## Bàn giao `T-65` cho `dev1` (T1) — 2026-12-20 (`DONE` — `T3` QA PASS)

- **Phạm vi file (`Allowed Files`):** `lib/features/chat/views/chat_panel.dart`, `lib/features/chat/services/chat_service.dart`, `test/chat_offline_ui_test.dart`, `test/chat_service_and_markdown_test.dart`.
- **Không đụng:** `lib/features/chat/services/chat_scope_guard.dart`, `supabase/functions/chat-tutor/index.ts`, mọi file ngoài *Allowed Files*.
- **Lưu ý gốc lỗi:**
  1. Ở `chat_panel.dart:203-211`, chip `'📖 Nghĩa từ con mèo là gì?'` thiếu từ khóa `'tiếng Anh'` nên `ChatScopeGuard.classify()` trả `ambiguous` (như ảnh chụp thực tế); chip `'✨ Gửi lời động viên'` không thuộc phạm vi `ADR-12`; chủ dự án yêu cầu **bỏ `'Phép cộng là gì?'`**. Chuẩn hóa thành: `'Nghĩa từ con mèo trong tiếng Anh'`, `'Từ vựng tiếng Anh chủ đề vũ trụ'`, `'Động vật dưới biển bằng tiếng Anh'`, `'5 + 3 bằng mấy?'` (sạch emoji, 100% `inScope`) và truyền `isQuickSuggestion: true` vào `ChatService.sendMessage(...)` để chip luôn được trả lời thẳng.
  2. Ở `chat_service.dart:80-81`, `topicWarning` dùng giọng gắt kèm `!!` (`"Xin vui lòng nghiêm túc..."`). Cần viết lại lịch sự, nhẹ nhàng cả `topicWarning` lẫn `lockedReply` khi người dùng hỏi xen kẽ nhiều chủ đề.
  3. Lưu ngày hiển thị thanh gợi ý (`YYYY-MM-DD`, local) trong `SharedPreferences` theo `userId` (`chat_suggestions_last_shown_date_v1:<userId>`) để chỉ hiện ở lần mở đầu tiên mỗi ngày (giữ hiển thị hết phiên đầu tiên đó, ẩn từ lần mở tiếp theo trong ngày, sang ngày mới hiện lại).
  4. Xóa emoji thừa trong chip gợi ý, `_getContextDisplayName` (`📚`) và thông báo lỗi mạng (`🔄`).
- **Kiểm tra:** `flutter analyze --no-pub lib test` (`0 issues`), `flutter test --no-pub` (PASS 100%, kèm test mới cho các ca trên), `git diff --check`. Không build APK, không `git push`.
- **Kết quả chốt (2026-12-21):** `dev1` hoàn tất đúng 4 *Allowed Files* (`analyze 0`, full `515/515 PASS`, targeted `123/123 PASS`, hash guard/server nguyên); `T2` dọn 2 dòng trailing whitespace `docs/TEAM_WORKFLOW.md` (`git diff --check` exit 0); `T3` QA độc lập **PASS** (`304/304` targeted).

---

## Bàn giao `T-66` cho `dev1` (T1) — 2026-12-21 (`IN_REVIEW`)

- **Phạm vi file (`Allowed Files`):** `lib/features/learn/models/math_evaluation.dart` (mới), `lib/features/learn/services/math_evaluation_service.dart` (mới), `lib/features/learn/views/math_document_screen.dart`, `supabase/functions/math-evaluate/index.ts` (mới), `supabase/migrations/20261221_math_eval_quota.sql` (tùy chọn local), `test/math_document_test.dart`, `test/math_evaluation_service_test.dart` (mới), `test/ocr_math_auto_answer_test.dart` (chỉ sửa case route Toán theo T-66; giữ nguyên unit parser).
- **Không đụng:** `lib/features/chat/services/chat_scope_guard.dart`, `supabase/functions/chat-tutor/index.ts`, mọi file ngoài *Allowed Files*.
- **Thiết kế chính:** Tách Edge Function `math-evaluate` riêng để bảo toàn `chat-tutor` & `ADR-12`. Local-first (bộ tính đơn giản 0 token) → cache `SharedPreferences` theo `userId` + hash `(rawText, studentWork)` → gọi `math-evaluate` (`Gemini` chính → API dự phòng OpenAI-compatible chỉ khi lỗi/hết quota; prompt gọn JSON, `maxOutputTokens` thấp để tiết kiệm `7.5M` token). Tách `suggestMathAnswer` khỏi ô `Bài làm` khi chưa lưu.
- **Giới hạn:** Không build APK, không deploy, không chạy migration live, không commit/push.
- **Kiểm tra:** `flutter analyze --no-pub lib test` (`0 issues`), `flutter test --no-pub` (PASS 100% kèm test mới `T-66`), `git diff --check` exit 0.
- **Trạng thái hiện tại:** Code/test riêng của `T-66` xong 8 *Allowed Files* (`20/20` widget + `41` mock + `168` `ADR-12` PASS, `analyze 0`, hash guard/`chat-tutor` nguyên). Đang chờ `dev2` (`wA:p5`) ổn định `learning_dashboard_screen.dart` (2 warning `unused_element`: `_scheduleControl` L1047, `_StatTile` L2099) & `test/learning_goal_weakness_test.dart:212` để `T3` chốt full suite.

---

## Bàn giao `T-67` cho `dev1` (T1) — 2026-12-21 (`DONE` — `T3` QA PASS)

- **Phạm vi file (`Allowed Files`):** `lib/features/game/views/multiplication_table_game_screen.dart`, `test/multiplication_table_screen_test.dart` (mới).
- **Lỗi gốc:** Dòng `1260-1266` hiển thị `q.formulaHeader` thay vì `q.questionText` cho mức Dễ/Trung bình, làm mất phép tính thực tế.
- **Yêu cầu:** Hiển thị đúng `q.questionText` cho Dễ/TB (có thể giữ `q.formulaHeader` làm nhãn phụ nhỏ), giữ hướng dẫn TB ngắn gọn, không emoji nhãn độ khó, WCAG 2.1 AA, không overflow `360×640`/`390×844` (textScale `1.0`/`1.3`). Thêm widget regression 3 mức độ.
- **Kiểm tra:** Scoped `flutter analyze` (`0 issues`), `flutter test --no-pub test/multiplication_question_generator_test.dart test/multiplication_table_screen_test.dart` PASS 100%, scoped `git diff --check` exit 0. Không build APK, không commit/push.
- **Kết quả chốt (2026-12-21):** `dev1` hoàn tất 2 *Allowed Files* (`analyze 0`, `16/16 PASS`, scoped diff exit 0); `T3` QA độc lập **PASS** (`304/304` targeted, không overflow `360×640`/`390×844` scale `1.0/1.3`, minHeight `48dp`, WCAG 2.1 AA).

---

## Bàn giao `T-68` cho `dev1` (T1) — 2026-12-21 (`DONE` — `T3` QA PASS)

- **Phạm vi file (`Allowed Files`):** `lib/features/game/utils/game_rating_logic.dart`, `lib/features/game/views/english_crossword_game_screen.dart`, `lib/features/game/views/math_crossword_game_screen.dart`, `lib/features/game/views/magic_words_game_screen.dart`, `lib/features/game/views/memory_match_game_screen.dart`, `lib/features/game/views/game_tab.dart`, `test/game_rating_logic_test.dart`.
- **Quy tắc tính sao mini-game không có 10 câu:**
  - Crossword (Toán/Anh) & Magic Words → `resolveWendStarRating(wrongAttempts, hintUsedCount)` (sửa `||` → `&&`: 3⭐ khi sai `<= 1` và gợi ý `== 0`; 2⭐ khi sai `<= 4` và gợi ý `<= 1`; hoàn thành còn lại 1⭐).
  - Memory Match → `resolveMemoryMatchStarRating(pairCount, wrongFlips)` (3⭐ khi sai `<= (pairCount * 0.5).floor()`; 2⭐ khi sai `<= (pairCount * 1.25).floor()`; hoàn thành còn lại 1⭐).
- **Sửa `GameTab`:** Tách `multiplication_table` khỏi `math_ops` (`M02`), bỏ fallback `sudoku_medium` sang `sudoku_easy`/`M05`, chuẩn hóa `getModeStars`.
- **Kiểm tra:** Scoped `flutter analyze --no-pub` (`0 issues`), `flutter test --no-pub test/game_rating_logic_test.dart` PASS 100%, scoped `git diff --check` exit 0. Không build APK, không commit/push.
- **Kết quả chốt (2026-12-21):** `dev1` hoàn tất 9 *Allowed Files* (thêm 2 caller `multiplication_table_game_screen.dart` & `multiple_choice_game_screen.dart` được `T2` duyệt; bỏ qua mã `M02` cũ theo chỉ đạo chủ dự án). `T3` QA độc lập **PASS** (`analyze 0` trên 9 file, `60/60 PASS` = `48/48` + `12/12`, scoped diff exit 0).

---

## Bàn giao `T-69` cho `dev1` (T1) — 2026-12-21 (`DONE` — `T3` QA PASS)

- **Đầu vào:** `C:/Users/nguye/Downloads/onthe.html` (nền `#F4F9FC`, Cobalt `#0047AB`, thanh tiến độ, thẻ lớn bo góc, badge trạng thái, *Cần ôn lại* / *Đã thuộc* ngang bằng, *Thẻ tiếp* full width).
- **Allowed Files:** `lib/features/learn/views/widgets/custom_flashcard_image.dart` (mới), `lib/features/learn/views/scanned_document_detail_screen.dart`, `lib/features/game/views/custom_ocr_game_hub_screen.dart`, `test/custom_ocr_game_hub_test.dart`, `test/custom_flashcard_image_test.dart` (mới).
- **Yêu cầu:** Giữ font `Baloo 2`, tiến độ theo số thẻ thực (không cố định `5`), dùng chung `custom_flashcard_image.dart` (`BoxFit.contain`, local → Storage, loading/error gọn, không emoji thừa), giữ SRS/XP/route, WCAG 2.1 AA, không overflow `360×640`/`390×844` (textScale `1.0`/`1.3`). Chưa mở `custom_flashcard_service.dart`.
- **Kiểm tra:** Scoped `flutter analyze --no-pub` (`0 issues`), `flutter test --no-pub test/custom_ocr_game_hub_test.dart test/custom_flashcard_image_test.dart` PASS 100%, scoped `git diff --check` exit 0. Không build APK, không commit/push.
- **Kết quả chốt (2026-12-21):** `dev1` hoàn tất đúng 5 *Allowed Files* (hoàn trả case Memory Match về nguyên bản HEAD, không sửa `_OcrMemoryMatchScreen`). `T3` QA độc lập **PASS** (`analyze 0` trên 5 file, `16/16` test `T-69` PASS, scoped diff exit 0; ghi nhận riêng 1 fail cũ Memory Match ngoài phạm vi).

---

## Bàn giao `T-70` cho `dev1` (T1) — 2026-12-22 (`DONE` — `T3` QA PASS)

- **Đầu vào:** `C:/Users/nguye/AppData/Local/Temp/codex-clipboard-t4M7hq.png`.
- **Allowed Files:** `lib/features/game/views/daily_checkin_game_screen.dart`, `test/daily_checkin_game_screen_test.dart` (mới).
- **Yêu cầu:** Bỏ *Gợi ý*; current streak qua `CheckinLogic.calculateStreak(checkedDates, today)` (`ref.watch(checkinProvider)`, không lấy `best`); icon lửa + toàn bộ chữ/số streak màu đỏ; giữ `GameCountUpTimer`; palette pastel local trong view + chip queen/streak + dock 2 nút Undo/Reset. Không sửa provider/backend/generator/logic/lưu điểm.
- **Kiểm tra:** Scoped `flutter analyze --no-pub` (`0 issues`), `flutter test --no-pub test/daily_checkin_game_screen_test.dart` PASS 100%, scoped `git diff --check` exit 0. Không build APK, không commit/push.
- **Kết quả chốt (2026-12-22):** `dev1` hoàn tất đúng 2 *Allowed Files* (`analyze 0`, `8/8 PASS`, SHA256 generator/model/provider/checkin_logic giữ nguyên). `T3` QA độc lập **PASS** (`0` analyze issues, `8/8 PASS`, `git diff --check` exit 0).
