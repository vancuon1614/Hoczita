# Kế Hoạch Triển Khai Hoàn Thiện Dự Án Báo Cáo Tốt Nghiệp (Cuối Tháng)

**Tên đề tài:** Xây dựng ứng dụng quản lý học tập tích hợp công nghệ OCR và trò chơi hoá (**HocZiTa**)

---

## Giai đoạn 1: Hoàn thiện Tích hợp OCR vào Luồng Học Tập (Tuần 1)
- **Mục tiêu:** Đảm bảo công nghệ OCR (`google_mlkit_text_recognition`) phục vụ trực tiếp cho người học, không chỉ dừng ở quét thông tin cá nhân.
- **Công việc chính:**
  - [x] Xây dựng màn hình **Quét Tài Liệu Học Tập (OCR)** (`ocr_study_scanner_screen.dart`): chụp ảnh/chọn ảnh sách vở $\rightarrow$ nhận diện văn bản $\rightarrow$ chỉnh sửa $\rightarrow$ nghe phát âm (TTS) $\rightarrow$ dịch & giải thích với AI Chatbot.
  - [x] Gắn thẻ truy cập nhanh tại `LearnTab` (`learn_tab.dart`).
  - [ ] Kiểm thử thực tế trên thiết bị Android với ảnh chụp sách tiếng Anh, vở viết, tài liệu in nhiều ánh sáng khác nhau.
  - [ ] (Tùy chọn nâng cao) Lưu từ vựng tách được từ OCR vào danh sách ôn tập cá nhân.

---

## Giai đoạn 2: Hoàn thiện Phân Hệ Quản Lý Học Tập & Thống Kê Tiến Độ (Tuần 2)
- **Mục tiêu:** Làm rõ khía cạnh **"Quản lý học tập"** bên cạnh mảng Mini-Game.
- **Công việc chính:**
  - Xây dựng **Bảng Thống Kê Tiến Độ Học Tập (Learning Dashboard)** hiển thị:
    - Tổng số sao (`stars`) đạt được theo từng mảng (**Toán học** / **Ngoại ngữ**).
    - Chuỗi ngày điểm danh liên tiếp (`daily_checkins` streak).
    - Lịch sử các lượt chơi/học gần đây từ `game_scores`.
  - Đồng bộ trạng thái hoàn thành bài học & điểm số khi chuyển đổi giữa chế độ Offline và Online.

---

## Giai đoạn 3: Kiểm Thử Toàn Diện & Tối Ưu Trải Nghiệm (Tuần 3)
- **Mục tiêu:** Ổn định hiệu năng, giao diện và xử lý các tình huống thực tế khi demo bảo vệ.
- **Công việc chính:**
  - Chạy `flutter analyze` đảm bảo 0 lỗi trên toàn dự án.
  - Kiểm thử luồng **Offline** (TTS đọc văn bản, Mini-game, Fallback Chatbot, OCR trên thiết bị).
  - Kiểm thử luồng **Online** (Đăng nhập Supabase, đồng bộ điểm `game_scores`, Edge Function `chat-tutor`).
  - Xuất bản build APK hoàn chỉnh để cài đặt trên máy demo.

---

## Giai đoạn 4: Hoàn Thiện Báo Cáo Tốt Nghiệp & Slide Bảo Vệ (Tuần 4 - Cuối Tháng)
- **Mục tiêu:** Chuẩn hóa tài liệu thuyết minh và kịch bản demo trước hội đồng.
- **Công việc chính:**
  - Cập nhật kiến trúc hệ thống (`KIEN_TRUC_HE_THONG.md`), tài liệu đặc tả (`SRS_HocZiTa.md`), và hướng dẫn sử dụng (`User_Guide_HocZiTa.md`) bổ sung luồng **OCR Học Tập**.
  - Chụp ảnh màn hình thực tế các tính năng chính: Quét OCR, AI Chatbot, Mini-Game Toán/Tiếng Anh, Dashboard tiến độ.
  - Chuẩn bị kịch bản demo 5–7 phút tập trung vào 3 trụ cột: **Quản lý học tập – Công nghệ OCR – Trò chơi hoá**.
