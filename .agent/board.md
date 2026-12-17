# AGENT COORDINATION BOARD (`.agent/board.md`)

> **Điều phối trung tâm:** `T2 (Architect & Review)` — **CHỈ T2 được ghi file này.**
> **Cập nhật:** 2026-12-17 (16:58) | **Tiến độ:** `T-01`..`T-50` ĐÃ HOÀN TẤT (`365/365 PASS`). Đang triển khai **`T-51`** (**`dev1`/T1 — `wA:p1`**): Tách nhánh phụ `feat/chat-scope-guard` → commit & push nhánh phụ (KHÔNG push thẳng `main`) → mở PR vào `main` tiền kiểm CI + deploy lại Edge Function `chat-tutor` lên Supabase Production theo xác nhận của người dùng.
> **Quy tắc:** Không tự build APK, chỉ `git push` khi có xác nhận người dùng, **KHÔNG push thẳng lên `main`** (luôn tách nhánh phụ → PR vào `main` → chờ `Flutter CI / Analyze and test` PASS xanh mới Merge), Android-only (`ADR-10`).

---

## 1. BẢNG GIAO VIỆC HIỆN TẠI (ĐỢT `T-51` — PR TIỀN KIỂM `T-50` & DEPLOY `chat-tutor`)

### `dev1` (T1 Codex — `wA:p1`) — `IN_PROGRESS` (`T-51`)
- **Nhiệm vụ (`T-51` — đã được người dùng xác nhận push nhánh phụ + deploy `chat-tutor`):**
  1. Tách nhánh phụ **`feat/chat-scope-guard`** từ `main` (**TUYỆT ĐỐI KHÔNG push thẳng lên `main`**).
  2. Commit gọn toàn bộ thay đổi `T-50` (6 Allowed Files + `.agents/AGENTS.md`, `docs/ARCHITECTURE.md`, `docs/TASKS.md`, `.agent/board.md`; **loại trừ `supabase/.temp/*`**).
  3. Chạy `git push -u origin feat/chat-scope-guard` (không `--force`), chuẩn bị/mở PR vào `main` để kích hoạt **`Flutter CI / Analyze and test`** (KHÔNG tự Merge trước khi CI xanh).
  4. Deploy lại Edge Function `chat-tutor` lên Supabase Production (`supabase functions deploy chat-tutor`) và kiểm chứng live (POST không JWT → HTTP `401`).
  5. **Không** sửa thêm code ứng dụng, **không** build APK. Báo mã commit, nhánh phụ, link PR và kết quả deploy về `wA:p2`.

### `uiux` (T3 UI/UX & Test — `wA:p3`) — `STANDBY` *(vừa đóng `QA T-50` — **365/365 PASS**)*
- Đã nghiệm thu độc lập `T-50` PASS 100% (`0` analyze issues, `365/365 PASS`, `git diff --check` exit 0).

### `docs` (T4 Document — `wA:p4`) — `STANDBY` *(vừa đóng `T-49` — Slide `.pptx` 13 slide 16:9)*
- **Đã hoàn tất `T-49`:** `Slide_BaoVe_HocZiTa_NguyenVanCuong.pptx` (`2,75 MB`, 13 slide `16:9`, 8 ảnh Android 15 thật, 13/13 Speaker Notes).
- **Đã hoàn tất `T-46`:** `BaoCaoTN_NguyenVanCuong_BanTam.docx` (`16.218` từ, 26 bảng, 15 media, `0` `[CHỜ ĐO]`, `0` `CHÈN ẢNH`).

### `DEV-BUS` (Dev bổ sung — tab `"t1. Dev bus"`, `wA:p6`) — `READY / STANDBY` *(nhân sự mới, độc lập với `dev1`/T1 và `dev2`/T5)*
- **Trạng thái:** Đã nhận `[BAO CAO tu dev-bus] san sang`, đã kết nối 2 chiều qua `herdr` (`wA:p6` ↔ `wA:p2`); hiện chờ phân công, **chưa sở hữu file nào**.
- **Quyền sử dụng Skill (18 skill đã cài đủ tại `C:\Users\nguye\.codex\skills\`):** Được phép dùng toàn bộ bộ skill từ dev đến test (`flutter-development`, `debugging`, `test-driven-development`, `software-testing`, `verification-before-completion`, `frontend-design`, `ui-ux-design`, `ui-ux-pro-max`, `impeccable`, `accessibility-review`, `code-review`, `security-review`, `software-architecture`, `git-workflow`, `ponytail`, `ponytail-review`, `herdr`, `graduation-report`).
- **Quy ước giao việc (theo mục 2 — Quy trình Onboarding):** Khi giao task sẽ giới thiệu `.agent/PROTOCOL.md`, chỉ rõ mã task, *Allowed Files* riêng (không trùng phạm vi T1/T5) và tiêu chí nghiệm thu. Không tự build APK, không tự `git push`, Android-only (`ADR-10`).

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
