# AGENT COORDINATION BOARD (`.agent/board.md`)

> **Điều phối trung tâm:** `T2 (Architect & Review)` — **CHỈ T2 được ghi file này.**
> **Cập nhật:** 2026-12-17 (13:13) | **Tiến độ:** `T-01`..`T-45` & `T-47` ĐÃ HOÀN TẤT (`227/227 PASS`). Đang chạy song song: **`T-46`** (`docs`/T4 cập nhật `BaoCaoTN_NguyenVanCuong_BanTam.docx`) và **`T-48`** (`dev1`/T1 commit đợt `T-29`..`T-42` + `flutter_ci.yml`, giữ `chat-tutor/index.ts` & `supabase/.temp/*` ngoài commit, rồi push lên `origin/main` theo xác nhận trực tiếp từ người dùng để kích hoạt GitHub Actions).
> **Quy tắc:** Không tự build APK, chỉ `git push` khi có xác nhận người dùng, Android-only (`ADR-10`).

---

## 1. BẢNG GIAO VIỆC HIỆN TẠI (CHẶNG 3 — `T-46` CẬP NHẬT BÁO CÁO WORD DUY NHẤT)

### `docs` (T4 Document — `wA:p4`) — `IN_PROGRESS` (`T-46`)
- **File làm việc duy nhất (Allowed File):** `C:\Personal\Bản báo cáo\2. BAO CAO TOT NGHIEP\File nộp\BaoCaoTN_NguyenVanCuong_BanTam.docx` *(ghi trực tiếp, KHÔNG tạo file `.docx` mới)*.
- **Nhiệm vụ (`T-46`):**
  1. Đồng bộ tiến độ `T-38`..`T-45`: `flutter analyze` `0 issues`, `flutter test` **`227/227 PASS`**, OCR Toán gợi ý đáp án, khung *Kế hoạch & Tiến độ* hợp nhất, Google OAuth + chặn trùng email 2 lớp (`check_email_exists`), xử lý tài khoản bị xóa (`auth_sync_listener`), dọn `ios/` + `flutter_ci.yml`, chuẩn hóa dialog 11 mini-game.
  2. Cập nhật kết quả E2E Android 15 (`Pixel_9_Pro_XL`, `1344×2992`): `T-43` (3/3 PASS) & `T-44` (0 FlutterError, 0 overflow, 0 crash).
  3. Chèn **8 ảnh màn hình Android 15 thật** từ `C:\Personal\HocZiTa\build\report-screenshots\` vào đúng các vị trí Hình Chương 4.
  4. Chèn **bảng số liệu & phân tích lỗi OCR CER/WER 24 ảnh (144 lượt ML Kit)** từ `C:\Personal\Bản báo cáo\bảng số liệu & phân tích lỗi OCR CERWER\ocr_cer_wer_summary.md` (giữ trung thực bối cảnh 24 ảnh tổng hợp trên emulator Android 15).
  5. Gỡ các nhãn `[THIẾU MINH CHỨNG]` / `[CHỜ ĐO]` đã được bổ sung minh chứng thật; giữ định dạng, 4 tóm tắt đầu chương 1–4 và 0 từ khóa công ty. **Không** sửa file trong repo.

### `dev1` (T1 Codex — `wA:p1`) — `IN_PROGRESS` (`T-48`)
- **Nhiệm vụ (`T-48` — Commit & Push lên `origin/main` theo xác nhận trực tiếp từ người dùng):**
  1. Stage & commit gọn toàn bộ thay đổi đã qua QA `227/227 PASS` (`T-29`..`T-42`, dọn `ios/`, `.github/workflows/flutter_ci.yml`, `scripts/report_flutter_ci.ps1`, `.agent/board.md`, `docs/TASKS.md`, v.v.).
  2. **GIỮ NGOÀI COMMIT:** `supabase/functions/chat-tutor/index.ts` (theo chọn lựa 1 của người dùng) và toàn bộ `supabase/.temp/*`.
  3. Chạy `git fetch origin`, kiểm tra trạng thái `main` vs `origin/main` & `ban-tam-thoi` (KHÔNG `--force`), đồng bộ sạch lên `main` và `git push origin main` (và `git push origin ban-tam-thoi` nếu phù hợp) để kích hoạt `Flutter CI` trên GitHub Actions.
  4. **Không** sửa source code, **không** build APK. Báo mã commit + kết quả push về `wA:p2` để đối chiếu CI.

### `uiux` (T3 UI/UX & Test — `wA:p3`) — `STANDBY` *(vừa đóng `T-47` — **227/227 PASS** chuẩn CI runner)*
- Đã nghiệm thu **`T-47` PASS 100%**: `.github/workflows/flutter_ci.yml` ĐẠT (Flutter `3.47.5` khớp local, `pull_request [main]` + `workflow_dispatch`, `contents: read`, `persist-credentials: false`); chạy sạch không biến font tùy chỉnh (Ahem mặc định): `flutter analyze --no-pub lib test` **0 issues**, `flutter test --no-pub` **227/227 PASS, 0 FAIL**, `git diff --check` exit 0. Lưu ý: CI chạy trên `pull_request [main]` / `workflow_dispatch` (không chạy khi push thẳng vào `main`).

### `DEV-BUS` (Dev bổ sung — tab `"t1. Dev bus"`, `wA:p6`) — `READY / STANDBY` *(nhân sự mới, độc lập với `dev1`/T1 và `dev2`/T5)*
- **Trạng thái:** Đã nhận `[BAO CAO tu dev-bus] san sang`, đã kết nối 2 chiều qua `herdr` (`wA:p6` ↔ `wA:p2`); hiện chờ phân công, **chưa sở hữu file nào**.
- **Quyền sử dụng Skill (18 skill đã cài đủ tại `C:\Users\nguye\.codex\skills\`):** Được phép dùng toàn bộ bộ skill từ dev đến test (`flutter-development`, `debugging`, `test-driven-development`, `software-testing`, `verification-before-completion`, `frontend-design`, `ui-ux-design`, `ui-ux-pro-max`, `impeccable`, `accessibility-review`, `code-review`, `security-review`, `software-architecture`, `git-workflow`, `ponytail`, `ponytail-review`, `herdr`, `graduation-report`).
- **Quy ước giao việc (theo mục 2 — Quy trình Onboarding):** Khi giao task sẽ giới thiệu `.agent/PROTOCOL.md`, chỉ rõ mã task, *Allowed Files* riêng (không trùng phạm vi T1/T5) và tiêu chí nghiệm thu. Không tự build APK, không tự `git push`, Android-only (`ADR-10`).

### `lead` (T2 Architect & Review) — Điều phối & Cập nhật `docs/*.md` trong dự án
- **Phạm vi cố định:** Giữ `.agent/board.md`, `docs/ARCHITECTURE.md`, `docs/TASKS.md`, `docs/HANDOFF.md`, `docs/TEAM_WORKFLOW.md`, `docs/BAO_CAO_TOT_NGHIEP_HOCZITA.md`, `docs/User_Guide_HocZiTa.md`. Không tự sửa source code ứng dụng.

---

## 2. QUY TRÌNH ONBOARDING & CHỐT PR (ĐÃ THÔNG QUA 2026-12-14)
1. **Onboarding:** Khi có nhân sự mới, T2 giới thiệu `.agent/PROTOCOL.md`, xác định vai trò, giao từng việc với 1 đầu mối, *Allowed Files* và tiêu chí nghiệm thu rõ ràng.
2. **Triển khai & PR:** Đầu mối sửa và test local trong phạm vi được giao; chỉ push khi được phép. Khi tạo PR, báo T2 **số PR + mã commit** để đối chiếu.
3. **CI tự động:** GitHub Actions tự chạy `analyze` và `test` trên PR vào `main`; lịch Windows chuyển kết quả (đạt/lỗi/hủy) về T2. CI chỉ báo kết quả, không giao việc.
4. **QA UI/Android (T3) & Đối chiếu commit:** PR đổi UI/luồng thao tác phải qua T3 test Android (báo đạt/lỗi, mã commit, thiết bị, kích thước/cỡ chữ, ảnh nếu cần). T2 đối chiếu kết quả CI và T3 trên **cùng mã commit**; có commit mới phải lấy CI mới và test lại UI bị ảnh hưởng.
5. **Chốt PR:** T2 giao lại lỗi cho đúng đầu mối và chỉ chốt PR khi đủ kiểm tra (do GitHub chưa bật required CI check).
