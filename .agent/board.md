# AGENT COORDINATION BOARD (`.agent/board.md`)

> **Điều phối trung tâm:** `T2 (Architect & Review)` — **CHỈ T2 được ghi file này.**
> **Cập nhật:** 2026-12-22 (17:21) | **Tiến độ:** `T-01`..`T-65`, `T-67`..`T-70` **DONE (`T3` QA PASS)** | `T-66` **`IN_REVIEW`** (chờ ổn định Dashboard + case Memory Match cũ) | `dev1`, `uiux` đang `STANDBY`.
> **Quy tắc:** Không tự build APK, chỉ `git push` khi có xác nhận người dùng, **KHÔNG push thẳng lên `main`** (PR tiền kiểm CI), Android-only (`ADR-10`), tuyệt đối không gắn emoji vào nhãn độ khó mini-game. **T2 không tự chạy `flutter test`** (kiểm thử độc lập do `T3` + GitHub Actions CI đảm nhiệm). **Tên gọi chính thức duy nhất:** `"XÂY DỰNG ỨNG DỤNG QUẢN LÝ HỌC TẬP TÍCH HỢP CÔNG NGHỆ OCR VÀ TRÒ CHƠI HÓA"` (tuyệt đối không dùng tên riêng nội bộ). **Ảnh báo cáo:** ảnh chụp từ ứng dụng lưu tại `C:\Personal\Bản báo cáo\2. BAO CAO TOT NGHIEP\File nộp\img doantn\`, sơ đồ do agent vẽ lưu trong thư mục con `img doantn\sodo_agent\`, đặt tên file rõ nghĩa (`login.png`/`dangnhap.png`, `usecase.png`...).

---

## 1. BẢNG GIAO VIỆC HIỆN TẠI (`T-70` `DONE` | `T-66` `IN_REVIEW` | `dev1`, `uiux` `STANDBY`)

### `uiux` (T3 UI/UX & QA — `wA:p3`) — `STANDBY` *(vừa đóng QA `T-70` — **PASS 8/8**)*
- **Đã nghiệm thu độc lập `T-70` PASS (READ-ONLY):** Scoped analyze 2 file **`0 issues`**, **`8/8 PASS`** (`360×640` & `390×844` scale `1.0/1.3`, reactive current streak `#B91C1C` trên `#FFF1F2`, không Gợi ý, `GameCountUpTimer` mặc định, dock *Hoàn tác / Làm lại* `>= 48dp`, dispose an toàn), `git diff --check` exit 0. Không build APK, không commit/push.

### `dev1` (T1 Codex — `wA:p1`) — `STANDBY` *(vừa hoàn tất `T-70` — `8/8 PASS`, `0` analyze issues)*
- **Đã hoàn tất `T-70` (đúng 2 *Allowed Files*):** `lib/features/game/views/daily_checkin_game_screen.dart`, `test/daily_checkin_game_screen_test.dart` *(mới)*. UI pastel theo ảnh mẫu, bỏ *Gợi ý*, chip vương miện / `current streak` (`CheckinLogic.calculateStreak` từ `ref.watch`), lửa/chữ/số streak màu đỏ, giữ `GameCountUpTimer`, dock *Hoàn tác / Làm lại* (Reset giữ puzzle & timer), fix `ref` trong `dispose`. Scoped analyze `0 issues`, **`8/8 PASS`** (`360×640`/`390×844` scale `1.0/1.3`, `current != best`, Undo/Reset, timer, dispose), scoped `git diff --check` exit 0. SHA256 generator/model/provider/checkin_logic không đổi. Logs: `build/t70-analyze.log`, `build/t70-tests.log`. Chưa QA trực quan trên Android; không build APK, không commit/push.

### `uiux` (T3 UI/UX & QA — `wA:p3`) — `STANDBY` *(vừa đóng QA `T-69` — **PASS 16/16**)*
- **Đã nghiệm thu độc lập phần T1 của `T-69` PASS (5 file, READ-ONLY):**
  - Scoped `flutter analyze --no-pub`: **`0 issues`** (exit 0); scoped `git diff --check` exit 0; **`16/16` test `T-69` PASS** (ghi nhận riêng 1 fail cũ ngoài phạm vi `Memory Match renders without crash...` do `_OcrMemoryMatchScreen` đang sửa đồng thời).
  - Đạt: `custom_flashcard_image.dart` (`BoxFit.contain`, local → Storage signed URL, `ResizeImage <= 1024px`, không emoji), `scanned_document_detail_screen.dart` dùng chung không cắt ảnh, `_OcrFlashcardSpeedRunScreen` theo mẫu `onthe.html` (`#F4F9FC`, `#0047AB`, `Baloo 2`, tiến độ chia đoạn theo số thẻ thực, *Cần ôn lại*/*Đã thuộc* ngang bằng `48dp`, *Thẻ tiếp* full width, giữ SRS/XP `+20`/route, không overflow `360×640`/`390×844` scale `1.0/1.3`). Chưa QA ảnh Storage thật / font `Baloo 2` trên thiết bị Android.

### `dev1` (T1 Codex — `wA:p1`) — `STANDBY` *(vừa hoàn tất phần T1 `T-69` — `16/16 PASS`, `0` analyze issues)*
- **Đã hoàn tất phần T1 của `T-69` (5 *Allowed Files*, đúng phân vùng):** hoàn trả case Memory Match về nguyên bản HEAD (`build/t69-partition-check.json: true`), không sửa `_OcrMemoryMatchScreen`. Scoped analyze 5 file `0 issues`, phần T1 Ôn thẻ + ảnh **`16/16 PASS`**, scoped `git diff --check` exit 0. Chạy nguyên 2 file: `16 PASS / 1 FAIL` (duy nhất case Memory Match cũ tìm `'Ghép cặp (0/3)'` do UI/flow đã đổi bởi chủ khác). Logs: `build/t69-handoff.md`, `build/t69-*.log`. Chưa QA Android/Storage live; không build APK, không commit/push.

### `uiux` (T3 UI/UX & QA — `wA:p3`) — `STANDBY` *(vừa đóng QA `T-68` — **PASS 60/60**)*
- **Đã nghiệm thu độc lập `T-68` PASS (9 file, READ-ONLY):**
  - Scoped `flutter analyze --no-pub`: **`0 issues`** (exit 0); `flutter test --no-pub test/game_rating_logic_test.dart test/multiplication_table_screen_test.dart`: **`60/60 PASS, 0 FAIL`** (`48/48` + `12/12`); scoped `git diff --check` exit 0.
  - Đạt đủ 3 mục: `resolveWendStarRating` (`&&`), `resolveZipStarRating`, `resolveMemoryMatchStarRating`; 4 game giải đố bỏ `stars: 0`, hiển thị sao kết thúc & guard `_isGameOver`; `multiplication_table` & `math_ops` lưu tên riêng, `GameTab` lấy `MAX 0..3`, không trộn `M02`, không fallback `sudoku_medium`. Không build APK, không commit/push.

### `dev1` (T1 Codex — `wA:p1`) — `STANDBY` *(vừa hoàn tất `T-68` — `48/48` unit PASS, `0` analyze issues)*
- **Đã hoàn tất code/test `T-68` (đúng 9 *Allowed Files*):** `game_rating_logic.dart`, `english_crossword_game_screen.dart`, `math_crossword_game_screen.dart`, `magic_words_game_screen.dart`, `memory_match_game_screen.dart`, `game_tab.dart`, `test/game_rating_logic_test.dart`, `multiplication_table_game_screen.dart`, `multiple_choice_game_screen.dart`. Analyze 9 file `0 issues`, **`48/48` unit PASS**, scoped `git diff --check` exit 0. Logs: `build/t68-handoff.md`, `build/t68-*.log`. Chưa QA UI/Android/live backend.

### `dev2` (T5 — `wA:p5`) — `IN_PROGRESS (Ổn định Dashboard)`
- **Allowed Files:** `lib/features/learn/views/learning_dashboard_screen.dart`, `test/learning_goal_weakness_test.dart`.
- **Yêu cầu:**
  1. Đảm bảo `learning_dashboard_screen.dart` compile sạch (`test/deleted_account_session_test.dart` PASS).
  2. Sửa `test/learning_goal_weakness_test.dart:212` khớp UI mới (`'Ôn Động Vật'`).
  3. **Bổ sung (từ QA `T3`):** Dọn 2 warning `unused_element` (`_scheduleControl` L1047, `_StatTile` L2099) trong `learning_dashboard_screen.dart` để `flutter analyze --no-pub lib test` đạt `0 issues`.

### `uiux` (T3 UI/UX & QA — `wA:p3`) — `STANDBY` *(vừa đóng QA `T-65` + `T-67` — **PASS 304/304**)*
- **Đã nghiệm thu độc lập `T-65` & `T-67` PASS (READ-ONLY):**
  - `flutter test --no-pub test/chat_offline_ui_test.dart test/chat_scope_guard_test.dart test/chat_service_and_markdown_test.dart test/multiplication_table_screen_test.dart` → **`304/304 PASS, 0 FAIL`**; `git diff --check` exit 0.
  - **`T-65` ĐẠT:** 4 chip gợi ý sạch emoji/đúng môn bấm trả lời ngay, `claimDailySuggestions()` theo `userId` mỗi ngày, cảnh báo đa chủ đề lịch sự bỏ `!!`, header/error sạch emoji, giữ `ADR-12`.
  - **`T-67` ĐẠT:** Dễ/TB hiện đúng `q.questionText` (`Tính kết quả:` / `Tìm số thiếu:`), Khó giữ toán đố, gợi ý không đè đề, không emoji nhãn độ khó, không overflow `360×640`/`390×844` scale `1.0/1.3`, nút *Trả lời* trong viewport, minHeight `48dp`, WCAG 2.1 AA đạt.
  - Phát hiện 2 warning ngoài phạm vi tại `learning_dashboard_screen.dart` (`_scheduleControl` L1047, `_StatTile` L2099) — đã chuyển `dev2` xử lý. `emulator-5554` online (chưa chạy bản mới do READ-ONLY).

### `dev1` (T1 Codex — `wA:p1`) — `STANDBY` *(vừa hoàn tất `T-67` — `16/16 PASS`, `0` analyze issues)*
- **Đã hoàn tất code/test `T-67` (đúng 2 *Allowed Files*):** `lib/features/game/views/multiplication_table_game_screen.dart`, `test/multiplication_table_screen_test.dart` *(mới)*. Dễ/TB hiện `q.questionText`, TB hướng dẫn *Tìm số thiếu*, Khó giữ toán đố; sửa overflow `360×640` scale `1.3` (title/metric 1 dòng, đệm gọn màn thấp, ô đáp án minHeight `48dp`), không đổi generator/score/EXP, không emoji nhãn độ khó. Scoped analyze `0 issues`, **`16/16 PASS`** (4 generator + 12 widget), scoped `git diff --check` exit 0. Logs: `build/t67-handoff.md`, `build/t67-*.log`. Chưa QA Android/emulator hay lobby responsive.

### `dev1` (T1 Codex — `wA:p1`) — `IN_REVIEW (T-66)` *(chờ ổn định dashboard `wA:p5` để chốt full suite)*
- **Task:** **`T-66`** — Đánh giá bài làm Tài liệu Toán (`MathDocumentScreen`) 3 tầng: Local evaluator miễn phí → Cache `userId` → Edge Function riêng **`math-evaluate`** (`Gemini` chính → API dự phòng khi lỗi/hết quota, tiết kiệm ngân sách `7.5M` token).
- **Allowed Files:**
  - `lib/features/learn/models/math_evaluation.dart` *(mới)*
  - `lib/features/learn/services/math_evaluation_service.dart` *(mới)*
  - `lib/features/learn/views/math_document_screen.dart`
  - `supabase/functions/math-evaluate/index.ts` *(mới)*
  - `supabase/migrations/20261221_math_eval_quota.sql` *(tùy chọn, chỉ viết file local, không chạy live)*
  - `test/math_document_test.dart`
  - `test/math_evaluation_service_test.dart` *(mới)*
  - `test/ocr_math_auto_answer_test.dart` *(bổ sung 2026-12-21: chỉ cập nhật case route Toán sang ô `Bài làm` trống + gợi ý mẫu tách riêng + không ghi đè bài cũ; giữ nguyên unit parser)*
- **Không đụng:** `lib/features/chat/services/chat_scope_guard.dart`, `supabase/functions/chat-tutor/index.ts`, mọi file ngoài *Allowed Files*.
- **Yêu cầu:**
  1. **Tách gợi ý mẫu khỏi ô `Bài làm`:** Khi tài liệu chưa có bài làm đã lưu, ô `Bài làm` để **trống** (không tự điền `CustomFlashcardService.suggestMathAnswer(...)` vào ô nhập để tránh chấm lại đáp án sẵn). Hiển thị gợi ý mẫu thành mục tham khảo riêng (chỉ hiện khi bấm xem nếu có).
  2. **Đánh giá cục bộ trước (0 token):** Dùng `CustomFlashcardService.suggestMathAnswer` / bộ tính nội bộ cho bài toán 1 dòng đơn giản → trả kết quả ngay (`isCorrect`, `expectedAnswer`, `feedback`, `source: local`) và không gọi AI.
  3. **Cache theo `userId` + hash `(rawText, studentWork)`:** Lưu kết quả đánh giá trong `SharedPreferences` cô lập theo `userId`; bấm chấm lại cùng nội dung trả cache ngay (`0 token`).
  4. **Edge Function riêng `supabase/functions/math-evaluate/index.ts`:** Xác thực JWT (`Authorization` → `admin.auth.getUser(jwt)`, thiếu/sai trả `401`), kiểm tra phạm vi Toán cấp 1 (lớp 1–5) + chống prompt injection/input quá dài, quota ngày, **Gemini chính** → **API dự phòng** (OpenAI-compatible) **chỉ khi** dịch vụ chính lỗi (429/5xx/timeout/network) hoặc hết quota. Prompt gọn JSON (`status`, `isCorrect`, `expectedAnswer`, `feedback`, `hint`), giới hạn `maxOutputTokens` thấp + temperature thấp (`0.1–0.2`) để tiết kiệm ngân sách dự phòng `7.5M` token. Không chạy migration live, không deploy.
  5. **UI `MathDocumentScreen`:** Thêm nút *Đánh giá bài làm* và thẻ kết quả gọn gàng (sạch emoji thừa, phân biệt nguồn kiểm tra nhanh trên máy / trợ lý AI, xử lý offline/429/lỗi mượt mà, WCAG 2.1 AA, không overflow `360–390dp`).
- **Xong khi:** `flutter analyze --no-pub lib test` (`0 issues`), `flutter test --no-pub` PASS 100% (kèm unit/widget test mới cho: tách gợi ý khỏi ô `Bài làm`, chấm local 0 AI call, cache `userId`, fallback Gemini→API dự phòng/quota/JWT/lọc phạm vi, UI lỗi/offline), `git diff --check` exit 0, hash `chat_scope_guard.dart` & `chat-tutor/index.ts` giữ nguyên. Không build APK, không deploy, không chạy migration live, không commit/push.

### `dev1` (T1 Codex — `wA:p1`) — `LỊCH SỬ (T-65 IN_REVIEW)` *(đợi `T3` QA UI/Android)*
- **Đã hoàn tất code/test `T-65` (đúng 4 *Allowed Files*):** `lib/features/chat/views/chat_panel.dart`, `lib/features/chat/services/chat_service.dart`, `test/chat_offline_ui_test.dart`, `test/chat_service_and_markdown_test.dart`.
  1. 4 chip gợi ý sạch emoji, đúng môn, dùng chung allowlist (`'Nghĩa từ con mèo trong tiếng Anh'`, `'Từ vựng tiếng Anh chủ đề vũ trụ'`, `'Động vật dưới biển bằng tiếng Anh'`, `'5 + 3 bằng mấy?'`); truyền `isQuickSuggestion: true`, trả nội dung cục bộ ngay không cảnh báo đổi môn; giữ nguyên cooldown 15p và `ADR-12` (flag không bypass nội dung tùy ý).
  2. Claim daily `yyyy-MM-dd` (local) theo `userId` qua `SharedPreferences` `chat_suggestions_last_shown_date_v1:<encoded userId>`, serialize chống race 2 panel cùng claim; giữ hiện suốt phiên đầu, mở lại cùng ngày ẩn, ngày mới/tài khoản mới hiện lại.
  3. Lời cảnh báo đa chủ đề & tạm khóa lịch sự (bỏ `!!`), header/error sạch emoji; sửa parser prefix `Nghĩa từ` để chip `Cat` trả đúng không gọi mạng.
  4. Kiểm chứng: `flutter analyze --no-pub lib test` (`0 issues`), full `flutter test --no-pub` (**`515/515 PASS`**, +9 test `T-65` mới), targeted `123/123 PASS`, hash `chat_scope_guard.dart` & `supabase/functions/chat-tutor/index.ts` không đổi. T2 đã dọn trailing whitespace dòng 3–4 `docs/TEAM_WORKFLOW.md` → global `git diff --check` **PASS (exit 0)**. Logs: `build/t65-*.log`, `build/t65-protected-files.json`. Không build APK, không commit/push/deploy.
- **Lưu ý còn lại:** Chưa QA UI/tương tác trên thiết bị/emulator Android (`T3` khi sẵn sàng).

### `dev1` (T1 Codex — `wA:p1`) — `LỊCH SỬ (T-64 PASS)` *(video demo `04:53.08`)*
- **Đã đóng `T-64` (PASS):** Quay hoàn chỉnh video demo tại `build/demo-video/`:
  - File ghép chính: `demo_ung_dung_ocr_trochoihoa.mp4` (**`04:53.08`**, `12.500.787` bytes, đã giải mã kiểm chứng toàn bộ).
  - Các đoạn gốc: `demo_phan1.mp4` (`02:31.03`), `demo_phan2.mp4` (`02:27.48`), `demo_phan3.mp4` (`00:26.14`) + `timeline.md` đủ 5 phần (Quản lý học tập, OCR/SRS, Sudoku 34s 0 lỗi + BXH tháng, Chatbot `ADR-12`, Hồ sơ). Đã dọn tệp tạm trên emulator, không lộ mật khẩu, không sửa code/docs/board, không commit/push/build APK.

### `uiux` (T3 UI/UX & Test — `wA:p3`) — `STANDBY` *(vừa đóng `T-63` PASS — 37 ảnh tài khoản thật tại `img doantn\`)*
- **Đã đóng `T-63` (PASS):** Chụp và ghi đè trực tiếp **37 ảnh `1344×2992`** trên phiên tài khoản thật (`vancuong`) tại `C:\Personal\Bản báo cáo\2. BAO CAO TOT NGHIEP\File nộp\img doantn\` + cập nhật `manifest.json` (`TOTAL=79`, `authenticated_real=37`, `unauthenticated=2`, `guest=1`, `demo_offline=39`; `0` SHA256 mismatch, `0` mật khẩu, `0` tên riêng nội bộ). Giữ nguyên `01_login.png`, `02_register.png`, `57_guest_access_restriction.png` và `sodo_agent\`. Không đăng xuất, không `kill-server`/`disconnect`/`flutter run`, không sửa code/board/docs/docx/pptx, không commit/push/build APK.
- **Lưu ý 39 ảnh giữ `demo_offline`:** Nhóm phụ thuộc tài liệu OCR mẫu (kho tài khoản thật đang trống) và các màn tổng kết sau khi chơi hết ván (tránh ghi dữ liệu giả vào tài khoản thật).

### `dev1` (T1 Codex — `wA:p1`) — `STANDBY` *(đã bàn giao `T-63` sang `uiux`/T3 do bị chặn tap UI trên emulator)*

### `DEV-BUS` (Dev bổ sung — tab `"t6. Dev bus"`, `wA:p6`) — `STANDBY` *(đã train lại quy trình thực thi & không đụng emulator lúc `T1` chạy `T-63`)*

### `dev2` (T5 — `wA:p5`) — `STANDBY` *(đã ngắt & hủy `T-63` để chuyển lại cho `DEV-BUS`/T6)*

### `docs` (T4 Document — `wA:p4`) — `STANDBY` *(vừa đóng `T-62` PASS — `sodo_agent\` + `.docx` & `.pptx` sạch 100%)*
- **Đã đóng `T-62` (PASS):**
  1. Xuất đủ 5 sơ đồ agent vẽ vào `C:\Personal\Bản báo cáo\2. BAO CAO TOT NGHIEP\File nộp\img doantn\sodo_agent\` (`usecase.png`, `activity_ocr_reuse.png`, `sequence_save_ocr.png`, `class_diagram.png`, `erd.png`).
  2. Cập nhật Hình 4.15 trong `BaoCaoTN_NguyenVanCuong_BanTam.docx` dùng đúng cụm 3 ảnh Sudoku (`39_minigame_sudoku_lobby.png`, `21_minigame_sudoku.png`, `58_sudoku_result.png` — `00:24`, `0` lỗi, `+138` điểm; bỏ ảnh `23`), giữ giải thích TRƯỚC hình & chú thích `12pt` DƯỚI hình chuẩn QĐ `925/QĐ-ĐHTDM`.
  3. Đồng bộ `0` analyze issues, **`506/506 PASS`** (`168/168 parity`, `T-01..T-60`, `79/79` ảnh `21/21` luồng) cho cả `.docx` (46 media) & `.pptx` (13 slide, 8 media); kiểm chứng Python XML: **`0` tên riêng nội bộ**, **`0` từ khóa công ty**, **`0` số liệu cũ (`373/227/365/v52`)**. Không tạo bản sao mới, không sửa repo.

### `dev1` (T1 Codex — `wA:p1`) — `STANDBY` *(vừa đóng `T-61` PASS — 79/79 PNG + `manifest.json` sạch 100% tại `img doantn\`)*
- **Đã đóng `T-61` (PASS):** Xác minh đủ 79/79 PNG + `manifest.json` tại `C:\Personal\Bản báo cáo\2. BAO CAO TOT NGHIEP\File nộp\img doantn\`, `0` SHA256 mismatch, `relative_path` khớp tên file, `0` `absolute_path`, `0` tên riêng nội bộ, `sodo_agent\` tồn tại. Không sửa source/test/docs/board, không commit/push/deploy/build APK.

### `DEV-BUS` (Dev bổ sung — tab `"t6. Dev bus"`, `wA:p6`) — `PAUSED` *(hết quota — đã bàn giao `T-60` sang `dev1` ở mốc 79 PNG / 60 mục đã gắn `workflow_id`)*

### `uiux` (T3 UI/UX & Test — `wA:p3`) — `STANDBY` *(vừa đóng `QA T-59` — **506/506 PASS**)*
- **Đã nghiệm thu độc lập `T-59` PASS 100%:** `flutter analyze --no-pub lib test` (`0 issues`), `flutter test --no-pub` (**`506/506 PASS`**), `git diff --check` exit 0. Xác nhận chọn môn mặc định `"toán"`/`"tiếng anh"`, chặn toán cao hơn 1:1 Client+Server (`ADR-12`), kỷ luật chống spam 15 phút cô lập `userId` + 0 Edge call khi khóa + `_turnQueue` chống race condition, `SYSTEM_PROMPT` sạch.

### `uiux` (T3 UI/UX & Test — `wA:p3`) — `STANDBY` *(vừa đóng `QA T-57` — **461/461 PASS**)*
- **Đã nghiệm thu độc lập `T-57` PASS 100%:** `flutter analyze --no-pub lib test` (`0 issues`), `flutter test --no-pub` (**`461/461 PASS`**), `git diff --check` exit 0. Xác nhận parser dịch, ví dụ toán `+/-/×`, giữ mạch môn stateless từ `history` (không rò state giữa tài khoản), và `ADR-12` Client+Server đồng bộ 1:1.

### `docs` (T4 Document — `wA:p4`) — `STANDBY` *(vừa đóng `T-56` PASS — `.docx` + `.pptx` sạch 100%)*
- **Đã hoàn tất `T-56`** trực tiếp trên `BaoCaoTN_NguyenVanCuong_BanTam.docx` & bộ slide `.pptx` hiện có trong `C:\Personal\Bản báo cáo\2. BAO CAO TOT NGHIEP\File nộp\` (không tạo bản sao mới, không sửa repo):
  1. Cập nhật Hình 4.15 bằng cụm 3 ảnh mới `T-55` (`1344×2992`: Sảnh Sudoku Việt hóa, Sudoku 9×9 Việt hóa, Tổng kết Đếm Số Nhanh `10/10, 3⭐, +30đ, 00:41`), có giải thích TRƯỚC hình & chú thích `12pt` đậm giữa DƯỚI hình chuẩn QĐ `925/QĐ-ĐHTDM`.
  2. Đồng bộ `0` analyze issues, **`373/373 PASS`** (`T-01..T-55`, gồm `T-50/T-51` `ADR-12` + PR #3 `f9b71e5` + `chat-tutor` v52 ACTIVE & `T-54` Việt hóa 100% Sudoku + 8 widget test mới) trên cả `.docx` (304 đoạn, 42 bảng, 45 media, giữ nguyên TLTK APA 6th) & `.pptx` (13 slide, 13/13 speaker notes).
  3. Kiểm chứng Python XML: **`0` tên riêng nội bộ**, **`0` từ khóa công ty**, **`0` số liệu cũ `227/91db688`** trên cả `.docx` và `.pptx`.

### `lead` (T2 Architect & Review) — Điều phối & Cập nhật `docs/*.md` trong dự án
- **Phạm vi cố định:** Giữ `.agent/board.md`, `docs/ARCHITECTURE.md`, `docs/TASKS.md`, `docs/HANDOFF.md`, `docs/TEAM_WORKFLOW.md`, `docs/BAO_CAO_TOT_NGHIEP_HOCZITA.md`, `docs/User_Guide_HocZiTa.md`. Không tự sửa source code ứng dụng.

---

## 2. QUY TRÌNH ONBOARDING & TIỀN KIỂM QUA PULL REQUEST (CẬP NHẬT 2026-12-17)
1. **Onboarding:** Khi có nhân sự mới, T2 giới thiệu `.agent/PROTOCOL.md`, xác định vai trò, giao từng việc với 1 đầu mối, *Allowed Files* và tiêu chí nghiệm thu rõ ràng.
2. **Triển khai & Tiền kiểm PR (Áp dụng cho `dev1`, `dev2`, `DEV-BUS`, `docs`, `uiux`):**
   - Sửa và test local trong phạm vi được giao; chỉ push khi người dùng cho phép rõ ràng (`"hãy push lên git"`).
   - **KHÔNG push thẳng lên `main`:** Bắt buộc tách nhánh phụ (`feat/...`, `fix/...`, `docs/...`) → push nhánh phụ → mở **Pull Request vào `main`** → báo T2 **số PR + mã commit** để đối chiếu.
3. **CI tự động:** GitHub Actions tự chạy **`Flutter CI / Analyze and test`** trên PR vào `main`; lịch Windows chuyển kết quả (đạt/lỗi/hủy) về T2. CI chỉ báo kết quả, không giao việc.
4. **QA UI/Android (T3) & Đối chiếu commit:** PR đổi UI/luồng thao tác phải qua T3 test Android (báo đạt/lỗi, mã commit, thiết bị, kích thước/cỡ chữ, ảnh nếu cần). T2 đối chiếu kết quả CI và T3 trên **cùng mã commit**; có commit mới phải lấy CI mới và test lại UI bị ảnh hưởng.
5. **Chốt PR & Merge vào `main`:** Chỉ Merge PR vào `main` sau khi **`Flutter CI / Analyze and test` PASS xanh** và đủ kiểm tra (kết hợp Branch Protection rule cho `main` trên GitHub Settings → Branches). T2 giao lại lỗi cho đúng đầu mối nếu fail.
