# Rules & Guidelines

- **Yêu cầu build APK:** Chỉ thực hiện biên dịch/build file APK khi có yêu cầu trực tiếp từ người dùng. Không tự động build sau mỗi lần sửa code trừ khi được yêu cầu.
- **Yêu cầu push Git:** Chỉ thực hiện push code lên git khi người dùng có ghi chú rõ ràng yêu cầu: "hãy push lên git". Không tự động push sau mỗi lần sửa code hoặc commit.
- **Giao diện độ khó Mini-game:** Tuyệt đối không gắn các icon/emoji không cần thiết (như 🌱, ⚡, 👑, v.v.) tại các mức độ (dễ, trung bình, khó / khởi động, tập trung, thử thách) trong các mini-games. Giữ nhãn tab và chế độ độ khó ở dạng văn bản tinh tế, chuyên nghiệp.
- **Tự động nhận & thực thi lệnh giao việc (Áp dụng cho toàn bộ Terminal T1–T5):**
  - Khi người dùng nhập bất kỳ từ khóa kích hoạt giao việc nào (như `"giao"`, `"giao cho"`, `"cho"`, `"chuyển cho"`, `"nhận việc"`):
    - **Terminal điều phối (`T2`):** Tự động cập nhật ngay `.agent/board.md`, `docs/TASKS.md`, `docs/HANDOFF.md` kèm danh sách *Allowed Files* mà không cần hỏi xác nhận lại.
    - **Terminal nhận việc (`T1`, `T3`, `T4`, `T5`):** Tự động đọc `.agent/board.md`, lấy đúng danh sách task & *Allowed Files* của mình rồi **thực thi thẳng từ đầu đến cuối** (chạy `flutter analyze` / `flutter test` nghiệm thu), không dừng lại hỏi xác nhận trừ khi thiếu thông tin nghiêm trọng hoặc bị chặn bởi quyền hệ thống.
  - Luôn tuân thủ song song: **Android-only**, **chỉ sửa file trong *Allowed Files***, **không tự build APK**, **không tự `git push`**.
- **Ràng buộc phạm vi Chatbot HocDi (`ADR-12`):** Chatbot chỉ được phép trả lời **Toán cấp 1 (Tiểu học lớp 1–5)** và **Tiếng Anh sơ cấp 1 (Pre-A1/A1)** cùng chào hỏi/hướng dẫn dùng ứng dụng. Tuyệt đối không nới lỏng rào chắn 3 lớp (`ChatScopeGuard` ở Client, Server Guard + Strict `SYSTEM_PROMPT` ở `supabase/functions/chat-tutor/index.ts`, và bộ test đối kháng); câu mơ hồ phải hỏi lại rõ môn Toán hay Tiếng Anh, câu ngoài phạm vi phải từ chối bằng mẫu chuẩn và tuyệt đối không trả lời kèm đáp án ngoài phạm vi.
