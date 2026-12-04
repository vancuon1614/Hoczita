# BÁO CÁO ĐỒ ÁN TỐT NGHIỆP

**ĐỀ TÀI:**  
# XÂY DỰNG ỨNG DỤNG QUẢN LÝ HỌC TẬP TÍCH HỢP CÔNG NGHỆ OCR VÀ TRÒ CHƠI HOÁ (HOCZITA)

> **Ghi chú quản lý tiến độ (Dành cho tác giả):**  
> - Các phần đã hoàn thiện trong mã nguồn được viết đầy đủ nội dung để đưa thẳng vào báo cáo.  
> - Các phần đánh dấu **`[TODO - CHƯA HOÀN TẤT]`** là những hạng mục cần bổ sung code/ảnh chụp/số liệu thực tế trước ngày bảo vệ.

---

## MỤC LỤC DỰ KIẾN
1. **Chương 1:** Tổng quan đề tài
2. **Chương 2:** Cơ sở lý thuyết và Công nghệ sử dụng
3. **Chương 3:** Phân tích và Thiết kế hệ thống
4. **Chương 4:** Triển khai và Kết quả thực hiện
5. **Chương 5:** Kiểm thử, Đánh giá và Hướng phát triển

---

## CHƯƠNG 1: TỔNG QUAN ĐỀ TÀI

### 1.1. Đặt vấn đề & Lý do chọn đề tài
Trong bối cảnh chuyển đổi số giáo dục, người học (đặc biệt là học sinh) thường gặp hai rào cản lớn khi tự học:
1. **Thiếu động lực duy trì thói quen học tập:** Việc học lý thuyết thuần túy dễ gây nhàm chán, thiếu phản hồi tức thì.
2. **Khó khăn khi tra cứu tài liệu giấy:** Khi đọc sách giáo khoa hoặc vở bài tập, người học phải gõ tay từng từ/câu để tra từ điển hoặc nhờ AI giải thích, làm gián đoạn quá trình học.

Từ thực tế đó, đề tài **"Xây dựng ứng dụng quản lý học tập tích hợp công nghệ OCR và trò chơi hoá (HocZiTa)"** được thực hiện nhằm kết hợp 3 yếu tố:
- **Quản lý học tập:** Tổ chức bài học Toán – Tiếng Anh, điểm danh hàng ngày, lưu trữ tiến độ và trợ lý AI giải đáp.
- **Công nghệ OCR (Optical Character Recognition):** Chụp/chọn ảnh tài liệu giấy để nhận diện chữ tự động trên thiết bị, kết nối trực tiếp với giọng đọc phát âm (TTS) và dịch nghĩa AI.
- **Trò chơi hoá (Gamification):** Hệ thống Mini-Game đa dạng kèm cơ chế tính sao (`stars`), bảng chọn độ khó và đồng bộ điểm số.

### 1.2. Mục tiêu và Phạm vi đề tài
- **Mục tiêu:** Xây dựng ứng dụng di động đa nền tảng (trọng tâm Android) hoạt động ổn định cả khi trực tuyến (Online) lẫn ngoại tuyến (Offline).
- **Phạm vi:** Tập trung vào hai môn học nền tảng là **Toán học** và **Ngoại ngữ (Tiếng Anh)**, hỗ trợ tài khoản người dùng, AI Chatbot, OCR tài liệu học tập và 15+ mini-game tương tác.

---

## CHƯƠNG 2: CƠ SỞ LÝ THUYẾT VÀ CÔNG NGHỆ SỬ DỤNG

### 2.1. Công nghệ phát triển giao diện (Flutter & Riverpod)
- **Flutter (Dart SDK ^3.10.4):** Cho phép xây dựng giao diện mượt mà, biên dịch mã máy (native ARM) cho Android.
- **Riverpod (`flutter_riverpod`):** Quản lý trạng thái (State Management) tách biệt logic khỏi UI, hỗ trợ kiểm soát trạng thái đăng nhập (`authProvider`), tương tác game (`isGameActiveProvider`) và ngữ cảnh trò chuyện (`chatContextProvider`).

### 2.2. Nền tảng Backend & Cơ sở dữ liệu (Supabase)
- **Supabase Auth:** Quản lý đăng ký, đăng nhập và phiên làm việc của người dùng.
- **PostgreSQL Database:** Lưu trữ các bảng dữ liệu chính gồm `profiles` (hồ sơ), `game_scores` (điểm số và số sao), `daily_checkins` (điểm danh hàng ngày).
- **Supabase Storage (`game-assets`):** Lưu trữ và phân phối tài nguyên hình ảnh động (`.gif`, `.webp`) cho các mini-game thông qua `CachedNetworkImage`.
- **Supabase Edge Functions (`chat-tutor`):** Đóng vai trò API trung gian gọi mô hình AI **Gemini** để trả lời câu hỏi học tập và dịch thuật.

### 2.3. Công nghệ Nhận diện ký tự quang học (OCR)
- **Google ML Kit Text Recognition (`google_mlkit_text_recognition`):** Thực hiện nhận diện văn bản (`TextRecognizer` với `TextRecognitionScript.latin`) **trực tiếp trên thiết bị (on-device)**, không phụ thuộc kết nối mạng và không giới hạn lượt quét.
- **Ứng dụng trong hệ thống:**
  1. **Quét Tài Liệu Học Tập (`OcrStudyScannerScreen`):** Chụp/chọn ảnh sách vở $\rightarrow$ bóc tách văn bản $\rightarrow$ chỉnh sửa $\rightarrow$ nghe phát âm (TTS) $\rightarrow$ dịch nghĩa với AI.
  2. **Quét thông tin cá nhân (`cccd_ocr_dialog`):** Hỗ trợ nhập liệu nhanh thông tin hồ sơ.

### 2.4. Công nghệ Chuyển văn bản thành giọng nói (TTS)
- **Dual-Engine TTS (`TtsService`):** Sử dụng `flutter_tts` làm engine chính để đọc tiếng Anh và tiếng Việt, kết hợp cơ chế bộ nhớ đệm âm thanh cục bộ (`tts_offline_cache`) và bộ tổng hợp dự phòng để đảm bảo hoạt động ổn định ở chế độ Offline (kể cả trên các thiết bị nội địa thiếu gói dịch vụ Google thông qua `TtsSetupDialog`).

### 2.5. Trò chơi hoá (Gamification) trong giáo dục
- Áp dụng cơ chế phần thưởng **1–3 sao (`stars`)** cho mỗi trò chơi, phân chia cấp độ thử thách rõ ràng (`MiniGameLobbyScreen`), kết hợp hiệu ứng phản hồi âm thanh và hình ảnh (`AnimatedGameIcon`) giúp tăng hứng thú và ghi nhớ kiến thức tự nhiên.

---

## CHƯƠNG 3: PHÂN TÍCH VÀ THIẾT KẾ HỆ THỐNG

### 3.1. Kiến trúc thư mục (Feature-first Modular Architecture)
Mã nguồn được tổ chức khoa học trong thư mục `lib/`:
- `core/`: Chứa các thành phần dùng chung (`constants/game_code_registry.dart`, `services/supabase_service.dart`, `services/tts_service.dart`, `services/game_score_sync_service.dart`, `theme/app_theme.dart`, `widgets/animated_icon.dart`).
- `features/auth/` & `features/onboarding/`: Xử lý đăng nhập, khởi tạo phiên và chế độ dùng thử ngoại tuyến (Offline Demo Mode).
- `features/home/`: Màn hình chính (`MainScreen`) điều hướng giữa các tab và kiểm tra thiết lập TTS.
- `features/learn/`: Phân hệ học tập (`LearnTab`), bài học Toán/Tiếng Anh, điểm danh tuần và màn hình Quét OCR (`OcrStudyScannerScreen`).
- `features/game/`: Phân hệ Mini-Game (`GameTab`), sảnh chờ (`MiniGameLobbyScreen`) và các màn hình trò chơi.
- `features/chat/`: Trợ lý AI (`ChatPanel`, `ChatService`).
- `features/profile/`: Quản lý hồ sơ người dùng, đổi mật khẩu, quét CCCD OCR.

### 3.2. Thiết kế cơ sở dữ liệu & Mã định danh trò chơi
- **Chuẩn hóa mã trò chơi (`GameCodeRegistry`):**
  - Nhóm **Toán học (`M01–M06`):** `M01` (Đếm số nhanh), `M02` (Tính nhanh / Bảng cửu chương / Bong bóng toán học), `M03` (Chiếc cân toán học), `M04` (Ô chữ toán học), `M05` (Sudoku), `M06` (Đường số diệu kỳ).
  - Nhóm **Ngoại ngữ (`E01–E06`):** `E01` (Flashcard Speed Run), `E02` (Memory Match), `E03` (Picture Guess), `E04` (English Crossword), `E05` (Word Scramble / Word Bubbles), `E06` (Magic Words).
- **Cơ chế đồng bộ Online/Offline:** Điểm số được lưu vào `SharedPreferences` ngay khi hoàn thành màn chơi và đồng bộ lên bảng `game_scores` trên Supabase khi có kết nối mạng.

> **`[TODO - CHƯA HOÀN TẤT]`**: Bổ sung **Sơ đồ Use Case tổng quát**, **Sơ đồ ERD (Cơ sở dữ liệu)** và **Sơ đồ tuần tự (Sequence Diagram)** cho luồng *Quét OCR $\rightarrow$ AI Dịch* và *Chơi Mini-Game $\rightarrow$ Lưu điểm*.

---

## CHƯƠNG 4: TRIỂN KHAI VÀ KẾT QUẢ THỰC HIỆN

### 4.1. Phân hệ Quản lý học tập & Quét tài liệu OCR
- **Màn hình Học tập (`LearnTab`):** Hiển thị lời chào cá nhân hóa, thẻ điểm danh hàng ngày (`WeekCheckinRow`), thẻ truy cập Trợ lý AI HocDi, thẻ **Quét Tài Liệu Học Tập (OCR)** và danh sách các khóa học Toán – Tiếng Anh.
- **Tính năng Quét Tài Liệu Học Tập (`OcrStudyScannerScreen`):**
  - Hỗ trợ 2 nguồn ảnh: chụp trực tiếp từ Camera hoặc chọn từ Thư viện ảnh.
  - Nhận diện văn bản tiếng Anh/tiếng Việt không dấu bằng ML Kit `TextRecognizer`.
  - Cho phép người học chỉnh sửa văn bản sau quét, sao chép nhanh, bấm **Nghe phát âm** qua `TtsService`, và bấm **Dịch với AI** qua `ChatService`.

### 4.2. Phân hệ Trò chơi hoá (Hệ thống Mini-Game)
- **Giao diện danh sách (`GameTab`):** Chia 2 tab **Ngoại ngữ** và **Toán học**, hiển thị tiến độ số sao (`0–3 sao`) đạt được ở từng trò chơi.
- **Tối ưu hiển thị & Offline (`AnimatedGameIcon`):** Các thẻ game sử dụng ảnh động từ Supabase Storage khi có mạng và tự động fallback sang bộ `AnimatedGameIcon` dạng badge gradient có nhãn phân biệt (`A-Z`, `+÷`, `ABC`, `1+2`, `+−`) khi mất mạng.
- **Sảnh chờ thống nhất (`MiniGameLobbyScreen`):** Cho phép chọn mức độ khó với giao diện văn bản tinh tế, xem hướng dẫn nhanh 1 phút trước khi vào chơi.

### 4.3. Phân hệ Trợ lý AI Chatbot (`ChatService`)
- **Kiến trúc 2 tầng:**
  1. **Tầng Cloud:** Gọi Supabase Edge Function `chat-tutor` sử dụng mô hình Gemini để giải đáp kiến thức và dịch thuật.
  2. **Tầng Fallback thông minh cục bộ:** Khi mất mạng hoặc API server bận, hệ thống tự động bóc tách yêu cầu dịch (hỗ trợ cả tiếng Việt có dấu và không dấu) và xử lý dịch câu hoàn chỉnh kèm giải thích từ vựng.

> **`[TODO - CHƯA HOÀN TẤT]`**:
> 1. **Triển khai Bảng Thống Kê Tiến Độ Học Tập (Learning Dashboard):** Tổng hợp số sao theo môn, chuỗi ngày điểm danh (`streak`) và lịch sử học tập gần đây để làm nổi bật hơn phần "Quản lý học tập".
> 2. **Chụp ảnh màn hình thực tế (Screenshots)** trên điện thoại Android cho các màn hình: Đăng nhập, `LearnTab`, `OcrStudyScannerScreen` (ảnh trước và sau khi quét), `GameTab`, một số Mini-game tiêu biểu và `ChatPanel` để chèn minh họa vào chương này.

---

## CHƯƠNG 5: KIỂM THỬ, ĐÁNH GIÁ VÀ HƯỚNG PHÁT TRIỂN

### 5.1. Kiểm thử chức năng & phân tích mã nguồn
- Đã kiểm tra cấu trúc và cú pháp mã nguồn bằng `flutter analyze`, sửa các lỗi biên dịch tại `OcrStudyScannerScreen` và tối ưu bộ icon trong `GameTab`.
- Đã kiểm thử thực tế chức năng dịch câu tiếng Việt có dấu và không dấu trên `ChatService` với các mẫu câu tự nhiên.

> **`[TODO - CHƯA HOÀN TẤT]`**:
> - Chạy `flutter analyze` toàn dự án lần cuối và ghi nhận kết quả `No issues found`.
> - Lập **Bảng kịch bản kiểm thử (Test Cases)** thực tế trên thiết bị Android (kiểm thử OCR với sách in/vở viết, kiểm thử TTS offline, kiểm thử đồng bộ điểm `game_scores`).

### 5.2. Đánh giá ưu điểm và hạn chế
- **Ưu điểm:**
  - Kết hợp mượt mà 3 trụ cột: Quản lý học tập – OCR – Trò chơi hoá.
  - Khả năng hoạt động **Offline** tốt (OCR on-device, TTS cache/fallback, Mini-game lưu điểm cục bộ, Chatbot fallback).
  - Giao diện thân thiện, phù hợp với đối tượng học sinh.
- **Hạn chế:**
  - Độ chính xác của OCR phụ thuộc vào ánh sáng và độ nét của chữ viết tay.
  - Tính năng AI nâng cao phụ thuộc vào hạn mức (quota) của Gemini API trên server.

### 5.3. Hướng phát triển tương lai
- Cho phép tách và lưu trực tiếp các từ vựng mới quét từ OCR vào bộ **Flashcard cá nhân** để ôn tập và đưa vào Mini-game.
- Mở rộng nhận diện công thức Toán học phức tạp từ ảnh chụp (Math OCR) để AI hướng dẫn giải từng bước.
- Bổ sung chế độ thi đấu trực tuyến nhiều người chơi (Multiplayer Arena) cho các mini-game.
