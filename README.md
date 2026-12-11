# HocZiTa — Xây dựng ứng dụng quản lý học tập tích hợp công nghệ OCR và Trò chơi hóa

**HocZiTa** là ứng dụng di động Android được phát triển bằng **Flutter**, phục vụ đề tài đồ án tốt nghiệp *"Xây dựng ứng dụng quản lý học tập tích hợp công nghệ OCR và Trò chơi hóa"*. Ứng dụng hỗ trợ người học số hóa tài liệu giấy bằng công nghệ nhận dạng ký tự quang học (OCR), tổ chức kiến thức qua thẻ ghi nhớ (Flashcard) và duy trì động lực học tập thông qua cơ chế trò chơi hóa (Gamification) cùng trợ lý học tập AI.

---

## Tính năng chính

### 1. Số hóa & Quản lý tài liệu bằng OCR (Google ML Kit)
* Chụp ảnh trực tiếp từ camera hoặc chọn ảnh tài liệu từ thư viện trên thiết bị Android.
* Trích xuất văn bản tự động bằng **Google ML Kit Text Recognition** (xử lý trực tiếp trên thiết bị).
* Lưu trữ, chỉnh sửa, phân loại và tra cứu lại các tài liệu đã quét.

### 2. Flashcard & Quản lý tiến độ học tập
* Tạo và quản lý bộ thẻ ghi nhớ (**Flashcard**) từ nội dung OCR hoặc nhập thủ công.
* Hỗ trợ thêm ghi chú, ví dụ ngữ cảnh và hình ảnh minh họa cho từng thẻ.
* Theo dõi tiến độ học tập và lịch sử ôn tập theo từng tài khoản.

### 3. Trò chơi hóa (Gamification) & Mini-games
* Hệ thống mini-game luyện tập tương tác (lật thẻ ghi nhớ, tốc độ từ vựng, đoán từ qua hình ảnh, bài tập tương tác...) kèm hệ thống tính điểm và xếp hạng sao (1–3 sao).
* Cơ chế điểm kinh nghiệm (**XP**), thăng cấp (**Level**), điểm danh hằng ngày (**Daily Check-in**), chuỗi ngày học (**Streak**) và bảng xếp hạng (**Leaderboard**).

### 4. Trợ lý học tập AI (HocDi)
* Tích hợp trợ lý AI qua **Supabase Edge Function** (`chat-tutor`), hỗ trợ giải đáp kiến thức, dịch thuật và gợi ý theo ngữ cảnh màn hình.
* Xác thực người dùng bằng JWT, lưu lịch sử hội thoại trên Supabase và áp dụng giới hạn lượt chat hằng ngày.

### 5. Tài khoản & Hồ sơ cá nhân
* Đăng ký, đăng nhập, đổi mật khẩu và quản lý hồ sơ người dùng thông qua **Supabase Auth**.
* Cập nhật và cắt chỉnh ảnh đại diện lưu trữ trên **Supabase Storage**.

---

## Kiến trúc & Công nghệ sử dụng

* **Nền tảng mục tiêu:** Android (Android-only).
* **Frontend:** Flutter (Dart).
* **OCR:** Google ML Kit Text Recognition.
* **Backend:** Supabase
  * **Supabase Auth:** Xác thực người dùng và bảo mật JWT.
  * **Supabase PostgreSQL:** Lưu trữ hồ sơ, tài liệu OCR, flashcard, điểm số, XP, lịch sử chat với Row Level Security (RLS) và RPC.
  * **Supabase Storage:** Lưu trữ ảnh đại diện và tài nguyên hình ảnh học tập.
  * **Supabase Edge Functions (Deno / TypeScript):** Triển khai hàm `chat-tutor` kết nối mô hình AI.

---

## Hướng dẫn cài đặt & Chạy trên Android

### Yêu cầu môi trường
* Flutter SDK (tương thích Dart SDK trong `pubspec.yaml`).
* Android SDK & thiết bị Android thật hoặc Android Emulator.

### Bước 1: Cài đặt thư viện
Mở terminal tại thư mục gốc dự án và chạy:
```bash
flutter pub get
```

### Bước 2: Cấu hình Supabase
Đảm bảo các biến môi trường/cấu hình Supabase (Project URL, Anon Key) đã được thiết lập đúng và chạy các migration trong thư mục `supabase/migrations/` trên dự án Supabase của bạn.

### Bước 3: Chạy ứng dụng trên thiết bị/máy ảo Android
```bash
flutter run
```

### Kiểm tra mã nguồn và chạy test
```bash
flutter analyze
flutter test
```
