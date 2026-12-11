# AGENT COORDINATION BOARD (`.agent/board.md`)

> **Điều phối trung tâm:** `T2 (Architect & Review)` — **CHỈ T2 được ghi file này.**  
> **Cập nhật:** 2026-12-11 (14:06) | **Tiến độ:** **18/18 task tự động ĐÃ HOÀN TẤT** (`flutter analyze` **0 issues**, `flutter test` **78/78 PASSED**). Chỉ còn kiểm thử E2E trên máy Android thật + deploy `chat-tutor`/`db push` khi bạn sẵn sàng.  
> **Quy tắc:** Không tự build APK, không tự `git push`, Android-only (`ADR-10`).

---

## 1. BẢNG GIAO VIỆC HIỆN TẠI (CHỐT ĐỢT CUỐI `T-18`)

### `dev2` (T5 Dev Neon) — Dọn 16 warnings + fix 1 test mock + `flutter pub get` (Chuẩn bị cho `T-18`)
- **Nhiệm vụ:**
  1. Dọn sạch 16 `unused_*` warnings tại `counting_lesson_screen.dart`, `math_ops_lesson_screen.dart`, `multiplication_table_game_screen.dart`.
  2. Sửa mock test harness ở `test/t13_sound_toggle_widget_test.dart` (mock kênh động `audioplayers/events/...` và `GoogleFonts.config.allowRuntimeFetching = false`) để pass 100%.
  3. Chạy `flutter pub get` để đồng bộ `pubspec.lock` sau khi gỡ `video_player`.
- **Allowed Files:** `lib/features/learn/views/counting_lesson_screen.dart`, `lib/features/learn/views/math_ops_lesson_screen.dart`, `lib/features/game/views/multiplication_table_game_screen.dart`, `test/t13_sound_toggle_widget_test.dart`, `pubspec.lock`.

### `docs` (T4 Document) — Chỉ đảm nhiệm file Word `.docx` Báo cáo tốt nghiệp
- **Phạm vi cố định:** Cập nhật, chỉnh sửa, biên soạn trực tiếp file Word `.docx` báo cáo tốt nghiệp (`BaoCaoTN_NguyenVanCuong_Full_2026-12-08.docx`). **Không** cần chỉnh `docs/*.md` trong repo (do `lead`/T2 trực tiếp cập nhật). Không sửa code.

### `lead` (T2 Architect & Review) — Điều phối & Cập nhật `docs/*.md` trong dự án
- **Phạm vi cố định:** Giữ `.agent/board.md`, `docs/ARCHITECTURE.md`, `docs/TASKS.md`, `docs/HANDOFF.md`, `docs/TEAM_WORKFLOW.md`, `docs/BAO_CAO_TOT_NGHIEP_HOCZITA.md`, `docs/User_Guide_HocZiTa.md`. Không tự sửa source code ứng dụng.

### `uiux` (T3 UI/UX & Test) — `T-21` *(Chạy ngay sau khi `dev1` xong `T-20`)*
- **Nhiệm vụ:** Kiểm thử `Word Scramble` trên **tất cả 12 chủ đề / 120 từ** (đặc biệt nhóm từ dài nhất 9–10+ ký tự như `WATERMELON`, `STRAWBERRY`, `HELICOPTER`, `MOTORCYCLE`, `BASKETBALL`, `ASTRONAUT`, `SPACESHIP`, `TELESCOPE`, `SATELLITE`, `SPACESUIT`, `JELLYFISH`, `ICE CREAM`...) trên các khung màn hình Android hẹp (`360×640`, `360×740`, `390×844`) để kiểm tra:
  1. Ô nhập (`YOUR ANSWER`) & ô chữ cái (`AVAILABLE LETTERS`) đã căn giữa ngang đúng `T-20` chưa.
  2. Có từ nào làm đẩy cụm nút `Hint / Reset / Submit` bị lấp/khuất, tràn màn hình (`RenderFlex overflow`) hoặc làm ô chữ bị cắt/không bấm được không.
  - Chỉ đọc & chạy test (không sửa `lib/`), báo cáo rõ danh sách từ/viewport lỗi nếu có.

### `dev1` (T1 Codex) — `T-23` (`IN_PROGRESS`, Commit cục bộ & Deploy Supabase)
- **Nhiệm vụ:**
  1. **Commit cục bộ (TUYỆT ĐỐI KHÔNG `git push`):** Kiểm tra `git status -s`, tránh stage file rác tạm (`supabase/.temp/`, `.idea/`, `__pycache__/`, file log tạm); stage toàn bộ mã nguồn, migration, test, assets và tài liệu dự án đã hoàn tất và tạo commit cục bộ sạch theo Conventional Commits (VD: `feat(release): hoan tat T-03..T-22, ADR-06..ADR-10, 81+ tests pass`).
  2. **Deploy Supabase Production (`sinqzsswmecneliyjfrg`):**
     - Chạy `supabase db push --yes` để áp dụng migration `20261211_chat_quota_limit.sql` (`request_chat_quota` 30 tin/ngày + index `chat_history`).
     - Chạy `supabase functions deploy chat-tutor` để đẩy bản vá bảo mật JWT & sửa cột `chat_history` lên production.
  3. **Kiểm chứng live:** Gọi thử endpoint `chat-tutor` không gửi JWT → xác nhận trả về HTTP `401` (`unauthorized`).
- **Ràng buộc:** **TUYỆT ĐỐI KHÔNG `git push`**, **KHÔNG build APK**, không sửa thêm code ứng dụng.
