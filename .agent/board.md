# AGENT COORDINATION BOARD (`.agent/board.md`)

> **Điều phối trung tâm:** `T2 (Architect & Review)` — **CHỈ T2 được ghi file này.**  
> **Cập nhật:** 2026-12-11 (14:06) | **Tiến độ:** **18/18 task tự động ĐÃ HOÀN TẤT** (`flutter analyze` **0 issues**, `flutter test` **78/78 PASSED**). Chỉ còn kiểm thử E2E trên máy Android thật + deploy `chat-tutor`/`db push` khi bạn sẵn sàng.  
> **Quy tắc:** Không tự build APK, không tự `git push`, Android-only (`ADR-10`).

---

## 1. BẢNG GIAO VIỆC HIỆN TẠI (CHỐT ĐỢT CUỐI `T-18`)

### `dev2` (T5 Dev Neon) — `READY / STANDBY`
- Đã nhận `[BAO CAO tu dev2] san sang`. Toàn bộ task dev (`T-01`..`T-23`) đã `DONE`, tạm chờ điều phối đợt việc mới từ người dùng/lead.

### `docs` (T4 Document) — Chỉ đảm nhiệm file Word `.docx` Báo cáo tốt nghiệp
- **Phạm vi cố định:** Cập nhật, chỉnh sửa, biên soạn trực tiếp file Word `.docx` báo cáo tốt nghiệp (`BaoCaoTN_NguyenVanCuong_Full_2026-12-08.docx`). **Không** cần chỉnh `docs/*.md` trong repo (do `lead`/T2 trực tiếp cập nhật). Không sửa code.

### `lead` (T2 Architect & Review) — Điều phối & Cập nhật `docs/*.md` trong dự án
- **Phạm vi cố định:** Giữ `.agent/board.md`, `docs/ARCHITECTURE.md`, `docs/TASKS.md`, `docs/HANDOFF.md`, `docs/TEAM_WORKFLOW.md`, `docs/BAO_CAO_TOT_NGHIEP_HOCZITA.md`, `docs/User_Guide_HocZiTa.md`. Không tự sửa source code ứng dụng.

### `uiux` (T3 UI/UX & Test) — `STANDBY` *(vừa đóng `T-24` — `85/85 PASSED`)*
- Đã nghiệm thu `T-24` đạt **100%**: `flutter analyze` **0 issues**, `flutter test` toàn dự án **85/85 PASSED, 0 FAILED**. Tạm nghỉ chờ đợt việc mới.

### `dev1` (T1 Codex) — `T-24 Commit` (`IN_PROGRESS` — Commit cục bộ bản sửa sau nghiệm thu `85/85 PASS`)
- **Nhiệm vụ:** Kiểm tra `git status -s`, stage bản sửa `lib/features/profile/views/profile_tab.dart` (và các file công việc/docs đã hoàn tất nếu có; **không stage `supabase/.temp/*`**), tạo commit cục bộ sạch (VD: `fix(profile): remove custom semanticsValue on XP progress bar`). **TUYỆT ĐỐI KHÔNG `git push`, KHÔNG build APK.** Báo lại `lead` bằng `[BAO CAO tu dev1]`.
