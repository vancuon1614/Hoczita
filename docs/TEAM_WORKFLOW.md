# TEAM WORKFLOW — GIT SOURCE OF TRUTH (LOW-TOKEN)

> **Nguyên tắc:** **Không** yêu cầu các terminal tự ghi nhật ký tiến độ vào file `.md` sau mỗi bước. **Git là nguồn sự thật duy nhất** để toàn team đối chiếu tức thì, tiết kiệm tối đa token.
> **Bảng giao việc & khóa file chính thức:** [`.agent/board.md`](../.agent/board.md) *(chỉ `T2` được ghi; `T1`, `T3`, `T4`, `T5`, `T6` chỉ đọc để lấy đúng nhiệm vụ và *Allowed Files*)*.
> **Bàn giao chung Personal & Business:** [`HANDOFF.md`](../HANDOFF.md).

## 1. Vai trò & Nhiệm vụ cho phép của từng Terminal (`T1–T6`)

| Terminal | Vai trò | Nhiệm vụ được phép thực hiện (chỉ trong *Allowed Files* do `T2` giao) |
| :--- | :--- | :--- |
| **`T1`** | **Dev chính** | Triển khai tính năng/sửa lỗi core, backend/Edge Function, OCR, Chatbot (`ADR-12`), mini-game, viết/chạy unit & widget test, deploy/push PR khi có lệnh rõ, chụp/quay demo trên Android khi được giao. |
| **`T2`** | **Architect & Code Reviewer (`lead`)** | Điều phối toàn team (`project-planning` → `dispatching-parallel-agents` → `verification-before-completion`), review code/bảo mật/kiến trúc, cập nhật `.agent/board.md`, `HANDOFF.md` và `docs/*.md`. **Không** tự sửa source code ứng dụng. |
| **`T3`** | **UI/UX & QA Tester** | Kiểm thử độc lập (`flutter analyze --no-pub lib test`, `flutter test --no-pub`, `git diff --check`), kiểm tra UI/UX, overflow `360–390dp` (`textScale 1.0/1.3`), WCAG 2.1 AA, QA Android thực tế và chụp ảnh báo cáo khi được giao. **Không** tự sửa code ứng dụng. |
| **`T4`** | **Documentation (Báo cáo & Slide)** | Cập nhật trực tiếp báo cáo tốt nghiệp (`.docx` duy nhất) và bộ slide (`.pptx`) theo chuẩn `QĐ 925/QĐ-ĐHTDM`, vẽ/xuất sơ đồ vào `img doantn\sodo_agent\`, rà soát bảo mật tên gọi & từ khóa. **Không** sửa source code hay file trong repo. |
| **`T5`** | **Dev phụ** | Triển khai tính năng/sửa lỗi độc lập (UI/logic, backend/RPC, dọn dead code, bổ sung test) tách biệt vùng file với `T1` và `T6`. |
| **`T6`** | **Dev bổ sung** *(độc lập với `T1` và `T5`)* | Đa năng từ dev đến test: triển khai tính năng/sửa lỗi trong repo, viết/chạy unit & widget test, kiểm thử QA Android, chụp ảnh màn hình & cập nhật `manifest.json` trong `build/`, hỗ trợ tài liệu kỹ thuật khi `T2` giao. **Chỉ** ghi trong workspace và đúng *Allowed Files*; **không** tự ý đụng vùng file đang do `T1`/`T5` giữ, **không** nhập mật khẩu truyền qua chat. |

## 2. Quy tắc nhận & báo cáo công việc
- Gọi thống nhất các terminal là **`T1`–`T6`** (không phụ thuộc hậu tố tên tab).
- Mọi terminal chỉ bắt đầu thực thi khi có `[GIAO VIEC tu lead]` (hoặc lệnh kích hoạt giao việc từ chủ dự án theo `.agents/AGENTS.md`) và **chỉ sửa đúng *Allowed Files*** ghi trên `.agent/board.md`.
- Báo cáo ngắn gọn về `T2` (`wA:p2`) kèm kết quả kiểm thử, mã commit/PR (nếu có) và lỗi còn lại (nếu có).

## 3. Quy ước Git & PR tiền kiểm CI
- Không tự `git push` khi chưa có lệnh rõ `"hãy push lên git"`.
- **Không push thẳng lên `main`:** tách nhánh phụ (`feat/...`, `fix/...`, `docs/...`) → push nhánh phụ → mở **Pull Request vào `main`** → chờ GitHub Actions **`Flutter CI / Analyze and test`** PASS xanh (kèm QA `T3` nếu đổi UI/luồng tương tác) rồi mới Merge.
- Quy ước commit: `<type>(T-XX): <mô tả ngắn>` để dễ đối chiếu `git log`.

## 4. Ràng buộc bắt buộc cho mọi Terminal (`T1–T6`)
1. **Bảo mật tên gọi:** Chỉ gọi tên chính thức **"XÂY DỰNG ỨNG DỤNG QUẢN LÝ HỌC TẬP TÍCH HỢP CÔNG NGHỆ OCR VÀ TRÒ CHƠI HÓA"** (hoặc *"ứng dụng"*); tuyệt đối không dùng tên riêng nội bộ trong trao đổi, tài liệu, báo cáo, slide hay văn bản ra ngoài.
2. **Android-only (`ADR-10`):** Không làm nhánh/cấu hình riêng cho iOS.
3. **Không tự build APK** khi chưa được chủ dự án yêu cầu trực tiếp.
4. **Chatbot (`ADR-12`):** Không nới lỏng rào chắn 3 lớp; chỉ trả lời Toán cấp 1 (lớp 1–5) và Tiếng Anh sơ cấp 1 (Pre-A1/A1).
5. **Giao diện độ khó Mini-game:** Tuyệt đối không gắn emoji không cần thiết vào nhãn độ khó.
6. **Lưu trữ ảnh báo cáo:** Ảnh chụp từ ứng dụng → `C:\Personal\Bản báo cáo\2. BAO CAO TOT NGHIEP\File nộp\img doantn\`; sơ đồ do agent vẽ → `img doantn\sodo_agent\`; đặt tên rõ nghĩa, không lộ mật khẩu/PII người thứ ba.
