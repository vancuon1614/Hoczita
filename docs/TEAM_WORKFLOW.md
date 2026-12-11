# TEAM WORKFLOW — GIT SOURCE OF TRUTH (LOW-TOKEN)

> **Nguyên tắc:** **Không** yêu cầu các terminal tự ghi nhật ký tiến độ vào file `.md` sau mỗi bước. **Git là nguồn sự thật duy nhất** để toàn team đối chiếu tức thì, tiết kiệm tối đa token.
> **Bảng giao việc & khóa file chính thức:** [`.agent/board.md`](../.agent/board.md) *(chỉ T2 được ghi; T1/T5/T3/T4 chỉ đọc để lấy danh sách Allowed Files)*.

## 1. Vai trò các Terminal
| Terminal | Vai trò | Cách nắm tiến độ (không đọc/ghi md thừa) |
| :--- | :--- | :--- |
| **T1** | **Dev 1** *(Core, Backend, OCR, XP, Guard, Cleanup)* | Code trực tiếp trong vùng file sở hữu bên dưới. |
| **T5** | **Dev 2** *(Mini-games UI, Timer, Point/Star)* | Code trực tiếp trong vùng file sở hữu bên dưới. |
| **T2** | **Architect & Code Reviewer (`lead`)** | Chạy `git status -s`, `git diff --stat`, `git log --oneline --graph --all -n 10` → review, chặn xung đột, trực tiếp cập nhật toàn bộ `docs/*.md` dự án (`ARCHITECTURE.md`, `TASKS.md`, `HANDOFF.md`, `BAO_CAO_TOT_NGHIEP_HOCZITA.md`...) và `.agent/board.md`. |
| **T3** | **UI/UX & QA Tester (`uiux`)** | Chạy `git diff --name-only` để biết đúng file vừa sửa → chỉ test/audit đúng phạm vi thay đổi (`flutter test --no-pub`, `flutter analyze --no-pub`), cập nhật `docs/TEST_REPORT.md`. |
| **T4** | **Documentation (`docs`)** | Đọc `git log --oneline -n 15` + `docs/TASKS.md` + `docs/TEST_REPORT.md` để **cập nhật/chỉnh sửa trực tiếp file Word `.docx` Báo cáo tốt nghiệp** (không cần sửa `docs/*.md` trong repo). |

## 2. Phân công & Ranh giới File (Xem chi tiết danh sách Allowed Files tại `.agent/board.md`)
- **T5 (Dev 2 — Gánh chính đợt này):** `T-13`, `T-09`, `T-16`, `T-12` (dead code). *(Đã commit `T-14`, `T-15` ở `06b9d1e`)*.
- **T1 (Dev 1 — Giảm tải tiết kiệm quota):** Chỉ còn 2 task rất gọn: `T-04` (dọn `KIEN_TRUC_HE_THONG.md`, `README.md`, `supabase_service.dart`, `game_code_registry.dart`) và `T-08` (nối `OcrPreprocessor`). *(Đã commit `T-01`, `T-07` ở `86578cc`)*.

## 3. Quy ước Git nhanh (nếu tách nhánh / commit)
- Nếu commit theo task, ghi mã task ở tiêu đề để T2/T3/T4 nhìn `git log` hiểu ngay:
  - VD: `feat(T-15): chuyen timer dem xuoi va thang diem chong lam phat`
  - VD: `fix(T-16): them AppInactivityGuard tu thoat sau 15p tren Android`
- Nếu tách worktree: `dev-t1` và `dev-t5` (T2 kiểm tra bằng `git worktree list` và `git log --oneline --graph --all -n 10`).

## 4. Ràng buộc bắt buộc cho mọi Terminal
1. **Tự động thực thi khi có lệnh giao việc (`"giao"`, `"giao cho"`, `"cho"`, `"chuyển cho"`, `"nhận việc"`):** T2 tự cập nhật `.agent/board.md` ngay; T1/T3/T4/T5 tự đọc `.agent/board.md` và chạy thẳng danh sách task được giao (trong đúng *Allowed Files*) không cần hỏi xác nhận lại *(đã gắn thành rule tự động toàn repo tại `.agents/AGENTS.md`)*.
2. **Android-only (`ADR-10`):** Không làm nhánh/cấu hình riêng cho iOS.
3. **Không tự build APK** khi chưa được người dùng yêu cầu.
4. **Không tự `git push`** khi chưa có lệnh `"hãy push lên git"`.
5. **Không gắn emoji** vào nhãn độ khó mini-game.
6. **Báo kết quả cuối ván (`ADR-07`):** Mini-game 10 câu không lộ đúng/sai giữa ván.
7. **Chống lạm phát điểm & Auto-end (`ADR-08`):** `3–5đ/câu` (tối đa `35–60đ/ván`), treo `>= 10p` tự kết thúc ván; treo app `>= 15p` tự thoát trên Android (`ADR-09`).
