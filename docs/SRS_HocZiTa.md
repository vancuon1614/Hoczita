# Tài liệu Đặc tả Yêu cầu Phần mềm (SRS)
## Hệ thống HocZiTa – Nền tảng học tập và trò chơi trí tuệ dành cho học sinh lớp 1

**Dự án:** HocZiTa – Nền tảng học tập và trò chơi trí tuệ dành cho học sinh lớp 1  
**Phiên bản:** 1.0.0 (Cập nhật Kiến trúc Thực tế, Supabase BaaS & Mini-Games Hub)  
**Tác giả:** Nguyễn Văn Cường  
**Ngày:** 29/10/2026  

---

## 1. Giới thiệu (Introduction)

### 1.1 Mục đích
Tài liệu này cung cấp các đặc tả chi tiết về chức năng, phi chức năng, kiến trúc hệ thống và thiết kế dữ liệu thực tế cho dự án **HocZiTa phiên bản 1.0.0**. Mục tiêu là xây dựng một nền tảng học tập và trò chơi trí tuệ đa nền tảng (Flutter di động) dành riêng cho lứa tuổi học sinh lớp 1 (5 đến 7 tuổi), kết hợp phương pháp giáo dục hiện đại "Học mà chơi, chơi mà học" (Gamified Learning), tích hợp trợ lý học tập thông minh HocDi AI, công nghệ tổng hợp giọng nói Text-to-Speech (TTS) chuẩn bản ngữ, đấu trường Sudoku trực tuyến và hạ tầng máy chủ đám mây Supabase BaaS kết hợp NKS Central API.

### 1.2 Phạm vi hệ thống
Hệ thống HocZiTa tập trung cung cấp các phân hệ chính sau:
- **Ứng dụng di động (Flutter Android/iOS):** Cung cấp môi trường học tập trực quan gồm khóa học Toán lớp 1 (đếm số, thêm bớt phạm vi 100) và Tiếng Anh 12 chủ đề cơ bản kết hợp Flashcard 3D IPA nâng cao.
- **Kho Trò chơi Trí tuệ Mini-Games (15 game):** Gồm 7 game Ngoại ngữ (Memory Match, Picture Guess, Crossword, Word Scramble, Magic Words, Flashcard Speed, Word Bubbles) và 8 game Toán học (Đếm số nhanh, Tính nhanh, So sánh trái phải, Math Crossword, Magic Number Path, Bảng cửu chương âm thanh, Bong bóng toán học, Sudoku đa cấp độ).
- **Đấu trường Sudoku Trực tuyến (Multiplayer Room):** Cho phép tạo phòng, chia sẻ mã phòng và thi đấu giải Sudoku tính thời gian thực giữa các học sinh.
- **Trợ lý sư phạm ảo HocDi AI:** Chatbot đồng hành 24/7 hướng dẫn phương pháp suy luận, giải nghĩa từ vựng và gửi lời động viên tự học.
- **Hồ sơ & Vinh danh học sinh:** Quản lý điểm số, Studio Avatar 3D Clay, Bảng xếp hạng Bục vinh danh 3D Podium và tính năng Đặt lịch tư vấn 1:1 với Giáo viên chuyên môn.
- **Cơ chế Offline-First:** Đảm bảo ứng dụng hoạt động mượt mà khi mất mạng và tự động đồng bộ điểm số lên đám mây qua `GameScoreSyncService`.

### 1.3 Đối tượng hướng đến
- **Đội ngũ phát triển (Developers & QA):** Nắm bắt cấu trúc module, mô hình dữ liệu, luồng nghiệp vụ và tiêu chuẩn kiểm thử tự động của hệ thống.
- **Giảng viên hướng dẫn & Hội đồng nghiệm thu:** Đánh giá tính khả thi, mức độ hoàn thiện kỹ thuật và giá trị sư phạm thực tiễn của đề tài tốt nghiệp.
- **Cán bộ quản lý dự án NKS Company:** Giám sát tiến độ hoàn thiện các phân hệ chức năng và chuẩn hóa tích hợp API doanh nghiệp.

---

## 2. Mô tả tổng quan (Overall Description)

### 2.1 Bối cảnh sản phẩm
Các ứng dụng học tập hiện nay cho trẻ em thường gặp một trong hai hạn chế lớn: hoặc quá nặng về lý thuyết học thuật khô khan khiến trẻ nhanh nản chí, hoặc quá chú trọng vào trò chơi giải trí đơn thuần mà thiếu vắng sự dẫn dắt sư phạm bài bản. HocZiTa ra đời nhằm giải quyết bài toán này bằng cách dung hòa trọn vẹn phương pháp "Gamified Learning": biến mỗi phép tính, mỗi từ vựng thành những thử thách tương tác nhiều giác quan (âm thanh, hình ảnh 3D Clay, giọng đọc bản ngữ TTS, nhịp độ đếm ngược), đồng thời tạo động lực liên tục qua cơ chế Streak, điểm thưởng Sao và bục vinh danh.

### 2.2 Kiến trúc tổng quan
Hệ thống được thiết kế theo kiến trúc Client – Server nhiều tầng hiện đại, kết hợp triệt để cơ chế Offline-First và đồng bộ đám mây:
- **Tầng Client (Mobile App):** Xây dựng bằng Flutter 3 & Dart, quản lý trạng thái tập trung với Flutter Riverpod 3 (kiến trúc `ProviderScope`, loại bỏ phụ thuộc cứng vào `BuildContext`), render đồ họa 60-120 fps mượt mà.
- **Tầng Backend & Cloud Database (Supabase BaaS):** Nền tảng PostgreSQL 15 quản lý cơ sở dữ liệu quan hệ, kích hoạt Row Level Security (RLS) bảo vệ từng hàng dữ liệu, Supabase Auth cấp phát mã thông báo JWT an toàn và Storage lưu trữ tài nguyên.
- **Tầng AI & Giọng nói (AI Companion & TTS Service):** Trợ lý HocDi AI tích hợp qua mô hình ngôn ngữ lớn xử lý hội thoại sư phạm, kết hợp Android Native TTS và iOS AVSpeechSynthesizer phát âm giọng chuẩn 0.45 tốc độ trẻ em.
- **Tầng Lưu trữ Cục bộ & Hàng đợi Đồng bộ:** SharedPreferences lưu trữ phiên đăng nhập và tài khoản đã nhớ (Saved Accounts); SQLite/Offline Queue lưu điểm số trò chơi khi mất mạng và tự động đồng bộ qua `GameScoreSyncService`.
- **Tầng Doanh nghiệp NKS (NKS Central API):** Đồng bộ mật khẩu tài khoản và thông tin người dùng với máy chủ tổng công ty NKS (`account.nks.vn`).

```mermaid
graph TD
    subgraph Client ["Tầng Client (Flutter Mobile App)"]
        UI["Giao diện Người dùng (Material 3 & 3D Clay)"]
        State["Quản lý trạng thái (Riverpod 3 ProviderScope)"]
        LocalStorage["Lưu trữ cục bộ (SharedPreferences & Cache)"]
        UI --> State
        State --> LocalStorage
    end

    subgraph BaaS ["Tầng Backend Cloud (Supabase Managed BaaS)"]
        Auth["Supabase Auth (JWT & Session)"]
        Database["PostgreSQL Database & RLS Security"]
        Realtime["WebSocket Realtime (Sudoku Room)"]
        Storage["Supabase Storage (Avatars & Assets)"]
    end

    subgraph Services ["Tầng Dịch vụ & Doanh nghiệp"]
        TTS["Native Text-to-Speech (0.45 Speech Rate)"]
        HocDiAI["Trợ lý Sư phạm Ảo HocDi AI"]
        NKSAPI["NKS Central Sync API (account.nks.vn)"]
    end

    State -->|HTTPS RESTful| Auth
    State -->|PostgREST| Database
    State -->|WSS Realtime| Realtime
    State -->|Native Bridge| TTS
    State -->|HTTPS Request| HocDiAI
    State -->|HTTPS RESTful| NKSAPI
```

Luồng xử lý tổng quát: Client khởi tạo → kiểm tra trạng thái mạng và phiên đăng nhập → (nếu mất mạng hoặc lỗi 503) kích hoạt Chế độ Demo Offline với guest account → khi hoàn thành bài học/ván chơi, điểm lưu vào hàng đợi cục bộ → service ngầm `GameScoreSyncService` lắng nghe kết nối và tự động đẩy dữ liệu lên Supabase BaaS mà không làm gián đoạn người dùng.

### 2.3 Các nhóm người dùng

| Nhóm người dùng | Vai trò & Trách nhiệm |
| :--- | :--- |
| **Học sinh lớp 1 (Learner)** | Người trực tiếp tương tác học bài Toán, học từ vựng Tiếng Anh, nghe phát âm TTS, tham gia 15 mini-games, tạo phòng/đấu Sudoku online, tương tác với trợ lý HocDi AI và tích lũy điểm số. |
| **Phụ huynh học sinh (Parent)** | Đăng ký tài khoản, hỗ trợ quản lý mật khẩu, theo dõi biểu đồ tiến độ học tập, chuỗi Streak hàng ngày và sử dụng tính năng Đặt lịch tư vấn 1:1 với Giáo viên chuyên môn. |
| **Giáo viên chuyên môn (Advisor)** | Tiếp nhận thông tin lịch hẹn tư vấn 1:1 từ phụ huynh, tra cứu lịch sử điểm số và chuỗi rèn luyện của học sinh để chuẩn bị nội dung định hướng phương pháp học tập phù hợp. |
| **Quản trị viên (Administrator)** | Giám sát bảng điều khiển Supabase Dashboard, quản trị cấu trúc bài học, kiểm duyệt ngân hàng từ vựng, theo dõi nhật ký đồng bộ NKS Central API và giám sát số liệu vận hành. |

---

## 3. Các Module chức năng chi tiết (Functional Modules)

### 3.1 Module Người dùng & Xác thực (User & Auth Module)
- **Đăng ký/Đăng nhập Supabase Auth:** Hỗ trợ đăng ký bằng Username, Email và Mật khẩu (>= 6 ký tự), xác thực bằng JWT Token, kiểm tra định dạng dữ liệu chặt chẽ ở Client.
- **Đăng nhập nhanh một chạm (Saved Accounts):** Tự động lưu trữ danh sách tối đa 3 tài khoản đã đăng nhập thành công vào bộ nhớ cục bộ, hiển thị thẻ tài khoản kèm lời chào thân mật để trẻ không phải gõ lại bàn phím.
- **Chế độ Khách (Guest Mode):** Cho phép người học chưa đăng nhập vẫn trải nghiệm đầy đủ các bài học Đếm số, Thêm bớt và Từ vựng mà không bị rào cản.
- **Chế độ Demo Ngoại tuyến (Offline Demo Fallback):** Tự động bắt lỗi khi mất mạng hoặc máy chủ trả về mã lỗi 503, hiển thị hộp thoại mời kích hoạt tài khoản ngoại tuyến (`guest@hoczita.edu.vn`) để tiếp tục học tập.
- **Đổi mật khẩu & Đồng bộ NKS API:** Cập nhật mật khẩu đồng thời trên Supabase Auth và NKS Central API qua giao thức HTTPS RESTful.

### 3.2 Module Học tập (Learning Module)
- **Khóa học Toán lớp 1:** Bài học Đếm số trực quan (Counting Lesson) với các vật thể quen thuộc (quả táo, gấu bông, ngôi sao) và Bài học Thêm bớt (Math Ops Lesson) trong phạm vi 10, 20 đến 100 với hình ảnh minh họa số lượng trực quan.
- **Khóa học Tiếng Anh 12 Chủ đề:** Bao gồm Động vật (Animals), Màu sắc (Colors), Hoa quả (Fruits), Gia đình (Family), Số đếm (Numbers), Trường học (School)... với hình ảnh phong cách 3D Clay bắt mắt.
- **Flashcard 3D IPA Nâng cao:** Hiệu ứng lật thẻ 3D Flip Card xem phiên âm quốc tế IPA, nghĩa tiếng Việt và câu ví dụ minh họa ngữ cảnh.
- **Phát âm bản ngữ TTS:** Tích hợp công nghệ Text-to-Speech với giọng đọc chuẩn bản ngữ, tốc độ phát âm 0.45 êm dịu, phù hợp cho học sinh nhỏ tuổi nhại giọng bắt chước.
- **Điểm danh nhận quà hàng ngày (Daily Check-in):** Cộng +10 Kim cương 💎 mỗi ngày và duy trì chuỗi Streak rèn luyện bền vững.

### 3.3 Module Trợ lý học tập thông minh HocDi AI (AI Companion Module)
- **Bảng trò chuyện nổi toàn cục (Global Chat Panel):** Biểu tượng robot HocDi luôn hiển thị ở góc màn hình học tập, mở bảng chat mượt mà mà không làm mất trạng thái bài học.
- **Gợi ý câu hỏi nhanh (Quick Chips):** Cung cấp 3 nút bấm tiện dụng: 📖 Hỏi từ vựng, 🧮 Gợi ý giải toán (hướng dẫn tư duy suy luận mà không giải bài hộ), ✨ Lời động viên học tập.
- **Bảo vệ nội dung giáo dục:** Bộ lọc an toàn kiểm duyệt ngôn từ, đảm bảo mọi phản hồi đều mang tính sư phạm trong sáng, khích lệ và thân thiện.

### 3.4 Module Trò chơi Trí tuệ Mini-Games (Mini-Games Hub Module)
- **7 Game Ngoại ngữ:** Memory Match (lật thẻ ghép cặp), Picture Guess (đoán tranh 4 lựa chọn), English Crossword (giải ô chữ), Word Scramble (ghép chữ cái xáo trộn), Magic Words (ma trận tìm từ), Flashcard Speed Run (lật thẻ tốc độ), Word Bubbles (nổ bong bóng từ vựng).
- **8 Game Toán học:** Đếm số nhanh, Tính nhanh, So sánh trái phải (điền dấu >, <, =), Math Crossword, Magic Number Path, Bảng cửu chương âm thanh (nhân 2 đến 9), Bong bóng toán học, Đấu trường Sudoku.
- **Đấu trường Sudoku Trí tuệ Đa người chơi:** Chế độ Luyện tập Đơn từ 4x4 đến 9x9 và Chế độ Đấu trường Tạo phòng / Nhập mã phòng để cùng giải đố trực tuyến tính giờ.
- **Cơ chế đánh giá Sao (1 - 3 Sao):** Đánh giá tỉ lệ chính xác ván chơi: 3 Sao (90-100%), 2 Sao (70-89%), 1 Sao (50-69%).
- **Hàng đợi lưu điểm ngoại tuyến (GameScoreSyncService):** Lưu điểm vào bộ nhớ máy khi ngắt kết nối mạng và tự động đồng bộ ngầm lên Supabase ngay khi có Internet.

### 3.5 Module Hồ sơ, Đua hạng & Đặt lịch tư vấn (Profile, Leaderboard & Advising)
- **Hồ sơ học sinh & Avatar Studio 3D Clay:** Cập nhật tên hiển thị, tùy chọn các nhân vật hoạt hình 3D Clay vui nhộn hoặc tải ảnh đại diện từ máy.
- **Bảng xếp hạng Bục vinh danh 3D Podium:** Tôn vinh Top 3 học sinh xuất sắc nhất hệ thống với vương miện Quán quân (Gold), Á quân (Silver), Quý quân (Bronze); bộ lọc theo Tất cả, Tháng, Năm và từng mini-game.
- **Đặt lịch tư vấn 1:1 với Giáo viên chuyên môn (Advising Booking):** Hỗ trợ phụ huynh chọn giáo viên Toán hoặc Tiếng Anh, đăng ký khung giờ rảnh và gửi câu hỏi trao đổi trực tiếp.

---

## 4. Thiết kế Cơ sở dữ liệu (Database Design)

### 4.1 Sơ đồ quan hệ thực thể (ERD)

```mermaid
erDiagram
    PROFILES ||--o{ GAME_SCORES : "1 học sinh sở hữu nhiều ván chơi"
    PROFILES ||--o{ DAILY_CHECKINS : "1 học sinh sở hữu nhiều lượt điểm danh"
    PROFILES ||--o{ ADVISING_BOOKINGS : "1 học sinh/phụ huynh đặt nhiều lịch hẹn"
    TOPICS ||--o{ VOCABULARIES : "1 chủ đề chứa nhiều từ vựng"

    PROFILES {
        uuid id PK
        varchar username
        text avatar_url
        int total_score
        timestamptz created_at
        timestamptz updated_at
    }

    GAME_SCORES {
        uuid id PK
        uuid user_id FK
        varchar game_name
        int score
        int stars
        timestamptz completed_at
    }

    DAILY_CHECKINS {
        uuid id PK
        uuid user_id FK
        date checkin_date
        int streak_count
    }

    ADVISING_BOOKINGS {
        uuid id PK
        uuid student_id FK
        uuid teacher_id
        varchar subject
        timestamptz scheduled_at
        varchar status
        text notes
    }

    TOPICS {
        uuid id PK
        varchar title
        varchar icon_key
        int order_index
    }

    VOCABULARIES {
        uuid id PK
        uuid topic_id FK
        varchar word
        varchar meaning
        varchar ipa
        text example
        text image_url
    }
```

Các quan hệ thực thể chính:
- `profiles (1) — (n) game_scores`: Một học sinh sở hữu nhiều bản ghi lịch sử ván chơi mini-game.
- `profiles (1) — (n) daily_checkins`: Một học sinh sở hữu nhiều bản ghi điểm danh hàng ngày.
- `profiles (1) — (n) advising_bookings`: Một học sinh/phụ huynh có thể tạo nhiều lịch hẹn tư vấn với giáo viên.
- `topics (1) — (n) vocabularies`: Một chủ đề bài học tiếng Anh chứa nhiều từ vựng và ví dụ minh họa.

### 4.2 Đặc tả các bảng dữ liệu chính

#### Bảng `profiles`
Quản lý thông tin tài khoản học sinh, ảnh đại diện và tổng điểm tích lũy.

| Cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `id` | UUID | Primary Key, References auth.users(id) | Định danh duy nhất của học sinh (khớp với Supabase Auth). |
| `username` | VARCHAR(100) | NOT NULL | Tên hiển thị của học sinh trên ứng dụng. |
| `avatar_url` | TEXT | NULLABLE | Đường dẫn ảnh đại diện (Cloud Storage hoặc local key). |
| `total_score` | INT | DEFAULT 0 | Tổng điểm thưởng tích lũy qua tất cả bài học và trò chơi. |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Thời điểm tạo hồ sơ học sinh. |
| `updated_at` | TIMESTAMPTZ | DEFAULT NOW() | Thời điểm cập nhật hồ sơ gần nhất. |

#### Bảng `game_scores`
Lưu trữ lịch sử kết quả, số điểm và số sao đạt được trong mỗi ván chơi mini-game.

| Cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `id` | UUID | Primary Key, DEFAULT gen_random_uuid() | Định danh duy nhất của bản ghi ván chơi. |
| `user_id` | UUID | Foreign Key → profiles(id) | Mã học sinh tham gia chơi ván game. |
| `game_name` | VARCHAR(50) | NOT NULL | Mã định danh trò chơi (`counting`, `math_ops`, `memory_match`...). |
| `score` | INT | NOT NULL, >= 0 | Điểm số đạt được trong ván chơi. |
| `stars` | INT | NOT NULL (0 đến 3) | Số lượng ngôi sao vàng đạt được (0: Chưa đạt, 1 - 3 Sao). |
| `completed_at` | TIMESTAMPTZ | DEFAULT NOW() | Thời điểm hoàn thành ván chơi. |

#### Bảng `daily_checkins`
Ghi nhận lịch sử điểm danh ngày và theo dõi chuỗi Streak.

| Cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `id` | UUID | Primary Key, DEFAULT gen_random_uuid() | Định danh duy nhất của lượt điểm danh. |
| `user_id` | UUID | Foreign Key → profiles(id) | Mã học sinh thực hiện điểm danh. |
| `checkin_date` | DATE | NOT NULL | Ngày điểm danh thực tế (YYYY-MM-DD). |
| `streak_count` | INT | DEFAULT 1 | Số ngày điểm danh liên tục không bị gián đoạn. |

#### Bảng `advising_bookings`
Quản lý thông tin đặt lịch hẹn tư vấn 1:1 giữa phụ huynh và giáo viên chuyên môn.

| Cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `id` | UUID | Primary Key, DEFAULT gen_random_uuid() | Định danh duy nhất của lượt đặt lịch tư vấn. |
| `student_id` | UUID | Foreign Key → profiles(id) | Mã học sinh cần được tư vấn. |
| `teacher_id` | UUID | NOT NULL | Mã giáo viên chuyên môn tiếp nhận buổi tư vấn. |
| `subject` | VARCHAR(50) | NOT NULL | Chuyên môn tư vấn (Toán học hoặc Tiếng Anh). |
| `scheduled_at` | TIMESTAMPTZ | NOT NULL | Thời gian hẹn tư vấn đã được xác nhận. |
| `status` | VARCHAR(20) | DEFAULT 'pending' | Trạng thái lịch hẹn (`pending`, `confirmed`, `completed`, `cancelled`). |
| `notes` | TEXT | NULLABLE | Nội dung ghi chú của phụ huynh gửi giáo viên. |

---

## 5. Yêu cầu giao diện (Interface Requirements)

### 5.1 Giao diện người dùng (Mobile App & Web Admin)

Ứng dụng di động HocZiTa bao gồm 28 màn hình chức năng chính, được tổ chức theo cấu trúc Floating Pill Navigation Dock 3 tab trung tâm (Học tập, Trò chơi, Tài khoản). Dưới đây là phân tích luồng thao tác chi tiết theo từng module:

#### a) Danh sách màn hình — Ứng dụng Mobile (28 màn hình), phân tích luồng theo từng module:

##### 3.1 Module Người dùng & Xác thực (7 màn hình)
| Màn hình | Luồng hoạt động |
| :--- | :--- |
| **Màn hình Khởi động (Splash Screen)** | Hiển thị logo HocZiTa phát sáng 1.8 giây, kiểm tra token phiên SharedPreferences; nếu hợp lệ chuyển Trang chủ, nếu chưa chuyển Onboarding. |
| **Màn hình Onboarding 1 (Giới thiệu)** | Trình chiếu triết lý "Học mà chơi, chơi mà học", hỗ trợ vuốt ngang chuyển bước. |
| **Màn hình Onboarding 2 (Toán thú vị)** | Minh họa phương pháp đếm táo và cộng trừ vui nhộn cho trẻ nhỏ. |
| **Màn hình Onboarding 3 (Ngoại ngữ 3D)** | Giới thiệu Flashcard 3D và nút "Bắt đầu ngay" chuyển sang Đăng nhập. |
| **Màn hình Đăng nhập (Login)** | Nhập Email, Mật khẩu, hiển thị thẻ tài khoản đã lưu (Saved Accounts), chuyển sang Đăng ký hoặc kích hoạt Offline Demo. |
| **Màn hình Đăng ký (Register)** | Nhập Username (>=3 ký tự), Email, Mật khẩu (>=6 ký tự) và xác nhận mật khẩu; gửi request tạo tài khoản qua Supabase Auth. |
| **Popup Chế độ Offline Demo** | Xuất hiện tự động khi mất mạng hoặc lỗi máy chủ 503; kích hoạt tài khoản `guest@hoczita.edu.vn`. |

##### 3.2 Module Học tập (5 màn hình)
| Màn hình | Luồng hoạt động |
| :--- | :--- |
| **Trang chủ Học tập (Learn Dashboard)** | Khung Header Cobalt Blue hiển thị lời chào, huy hiệu sao vàng, thẻ 7 ngày điểm danh và thẻ tiến độ học tập hôm nay. |
| **Bài học Đếm số Toán (Counting Lesson)** | Hiển thị đồ vật thân thuộc (quả táo, gấu bông, ô tô); bé đếm và chạm chọn số đáp án đúng, bung hiệu ứng sao vàng reo mừng. |
| **Bài học Thêm bớt (Math Ops Lesson)** | Trình bày phép tính cộng trừ kèm hình ảnh số lượng thêm/bớt trực quan trong phạm vi 100. |
| **Bảng chọn 12 Chủ đề Tiếng Anh** | Mở BottomSheet danh mục 12 chủ đề từ vựng (Animals, Colors, Fruits, School...) với icon 3D Clay. |
| **Màn hình Flashcard 3D Nâng cao** | Thẻ học 3D Flip Card lật mặt trước/sau, hiển thị phiên âm quốc tế IPA, ví dụ và nút loa phát âm chuẩn TTS. |

##### 3.3 Module Trợ lý học tập thông minh HocDi AI (2 màn hình)
| Màn hình | Luồng hoạt động |
| :--- | :--- |
| **Nút Biểu tượng Robot nổi (Floating Bot)** | Hiển thị tại góc màn hình học tập, chạm vào để mở nhanh bảng chat tương tác. |
| **Bảng Chat Trợ lý ảo HocDi AI (Chat Panel)** | Hiển thị lịch sử hội thoại, 3 Quick Chips (📖 Hỏi từ vựng, 🧮 Gợi ý giải toán, ✨ Lời động viên) và khung nhập câu hỏi tương tác sư phạm. |

##### 3.4 Module Trò chơi Trí tuệ Mini-Games (10 màn hình)
| Màn hình | Luồng hoạt động |
| :--- | :--- |
| **Kho Mini-Games (Game Tab Hub)** | Chuyển đổi linh hoạt giữa 2 Tab English Games và Tab Math Games. |
| **Game Lật thẻ Memory Match** | Lật tìm các cặp thẻ tương ứng giữa hình ảnh 3D Clay và từ vựng tiếng Anh. |
| **Game Đoán tranh Picture Guess** | Quan sát tranh ảnh 3D và chọn từ vựng đúng trong 4 đáp án theo thời gian giới hạn. |
| **Game Giải ô chữ English Crossword** | Điền từ vựng tiếng Anh vào các ô chữ hàng ngang và dọc theo gợi ý tranh vẽ. |
| **Game Xếp chữ Word Scramble** | Ghép các ký tự bị xáo trộn vị trí thành từ vựng hoàn chỉnh. |
| **Game Ma trận chữ Magic Words** | Tìm các từ vựng ẩn giấu trong bảng ma trận theo 3 cấp độ: Dễ, Vừa, Khó. |
| **Game So Sánh Trái Phải** | Đếm số lượng vật thể 2 bên và chạm chọn dấu `>`, `<`, `=` tương ứng. |
| **Game Bảng Cửu Chương Âm Thanh** | Rèn luyện bảng nhân từ 2 đến 9 kèm giọng đọc phát âm từng phép toán sống động. |
| **Game Sudoku Trí Tuệ (Đơn & Multiplayer)** | Chế độ luyện tập 6 cấp độ (4x4 đến 9x9) và phòng thi đấu trực tuyến tạo phòng/nhập mã phòng thi đấu tính giờ. |
| **Màn hình Kết quả ván chơi & Xếp hạng Sao** | Tổng kết điểm số, xếp hạng 1 - 3 Sao vàng và tự động đẩy điểm vào hàng đợi GameScoreSyncService. |

##### 3.5 Module Hồ sơ, Đua hạng & Đặt lịch tư vấn (4 màn hình)
| Màn hình | Luồng hoạt động |
| :--- | :--- |
| **Màn hình Hồ Sơ Cá Nhân (Profile Tab)** | Xem thông tin học sinh, ảnh đại diện, tổng điểm thưởng tích lũy và thứ hạng hiện tại. |
| **Studio Chỉnh sửa Hồ sơ & Avatar 3D Clay** | Cập nhật họ tên, chọn các mẫu avatar hoạt hình 3D Clay ngộ nghĩnh hoặc tải ảnh từ máy. |
| **Màn hình Đặt lịch Tư vấn 1:1 với Giáo viên** | Chọn giáo viên Toán/Tiếng Anh, chọn ngày giờ rảnh và nhập nội dung cần tư vấn. |
| **Bảng Xếp Hạng & Bục Vinh Danh 3D Podium** | Bục vinh danh Top 3 Quán quân, Á quân, Quý quân kèm bộ lọc Tất cả, Tháng này, Năm nay và từng trò chơi. |

#### b) Danh sách màn hình — Website quản trị / Supabase Dashboard (8 màn hình):

| STT | Màn hình Quản trị |
| :---: | :--- |
| **1** | Đăng nhập Quản trị viên (Admin Login) |
| **2** | Dashboard Tổng quan hệ thống (Số học sinh, lượt chơi game, điểm trung bình) |
| **3** | Quản lý Tài khoản học sinh (Profiles & Auth Users) |
| **4** | Quản lý Danh mục Khóa học Toán & Tiếng Anh |
| **5** | Quản lý Ngân hàng Từ vựng, Phiên âm IPA & Câu ví dụ |
| **6** | Quản lý Lịch hẹn Tư vấn 1:1 (Tiếp nhận & Xác nhận lịch) |
| **7** | Giám sát Bảng xếp hạng & Thống kê Mini-Games |
| **8** | Cấu hình Bảo mật RLS & Nhật ký Đồng bộ NKS Central API |

#### c) Bảng màu chủ đạo:

| Vai trò | Màu sắc | Mã HEX | Ứng dụng trong giao diện HocZiTa |
| :--- | :--- | :---: | :--- |
| **Primary (Chính)** | Cobalt Blue | `#0047AB` | Thanh Header Trang chủ, thanh điều hướng Dock, nút hành động chính. |
| **Primary Nhạt** | Soft Ice Blue | `#E0EDFF` | Nền các khối bài học, thẻ thông tin phụ, viền thẻ. |
| **Accent (Nổi bật)** | Amber Gold | `#FFB800` | Ngôi sao vàng thành tích, huy hiệu điểm danh, vương miện Top 1. |
| **Success (Thành công)** | Emerald Green | `#10B981` | Đáp án đúng, thông báo đăng ký/đăng nhập thành công, chuỗi ngày học. |
| **Error (Cảnh báo)** | Coral Red | `#EF4444` | Đáp án chưa đúng, thông báo lỗi xác thực, đồng hồ sắp hết giờ. |
| **Background** | Neutral Off-White | `#F8FAFC` | Nền toàn bộ ứng dụng, chống chói mắt cho trẻ nhỏ. |

#### d) Phông chữ quy chuẩn:

| Độ đậm (Weight) | Cỡ chữ đề nghị | Áp dụng cho thành phần giao diện |
| :--- | :---: | :--- |
| **Bold (700)** | 20 - 24 sp | Tiêu đề màn hình, tên bài học, điểm số to, thông báo chúc mừng. |
| **SemiBold (600)** | 16 - 18 sp | Nút bấm hành động (Pill Buttons), tên trò chơi, nhãn trường nhập liệu. |
| **Medium (500)** | 14 - 15 sp | Nội dung câu hỏi, câu ví dụ tiếng Anh, mục menu điều hướng. |
| **Regular (400)** | 13 - 14 sp | Đoạn văn hướng dẫn, giải nghĩa từ vựng, thông báo phụ. |

### 5.2 Giao diện phần mềm (API/Integration)
- **Supabase BaaS Client SDK:** Giao tiếp qua thư viện `supabase_flutter`, sử dụng PostgREST cho các truy vấn dữ liệu CRUD và WebSockets cho kênh Realtime (phòng chơi Sudoku, bảng xếp hạng).
- **Text-to-Speech Native Service:** Giao tiếp với Android TextToSpeech engine và iOS AVSpeechSynthesizer qua plugin `flutter_tts`, cấu hình ngôn ngữ en-US/vi-VN với tốc độ phát âm 0.45 chuẩn cho trẻ nhỏ.
- **Google ML Kit Vision SDK:** Tích hợp thư viện on-device text recognition xử lý nhận diện ký tự quang học phục vụ các trò chơi tương tác hình ảnh không cần gửi dữ liệu ra ngoài.
- **NKS Central Sync API:** Tích hợp giao thức HTTPS RESTful đồng bộ mật khẩu tài khoản (`account.nks.vn/api/nks/user/updatePass`) đảm bảo tính nhất quán trên toàn bộ hạ tầng dịch vụ NKS.

---

## 6. Yêu cầu phi chức năng (Non-functional Requirements)

### 6.1 Hiệu năng (Performance)
Hệ thống phải đáp ứng các chỉ tiêu hiệu năng nghiêm ngặt nhằm mang lại trải nghiệm mượt mà cho trẻ em:

| Mã yêu cầu | Tiêu chí kỹ thuật | Chỉ số mục tiêu |
| :--- | :--- | :--- |
| **NFR_PERF_01** | Độ trễ phản hồi cảm ứng (Input Latency) | < 50 mili-giây đối với mọi thao tác chạm/vuốt trên màn hình. |
| **NFR_PERF_02** | Tốc độ khung hình giao diện (Frame Rate) | Duy trì ổn định 60 fps và đạt 120 fps trên thiết bị có tần số quét cao. |
| **NFR_PERF_03** | Thời gian khởi động ứng dụng lạnh (Cold Start) | < 2.0 giây trên các thiết bị Android tầm trung. |
| **NFR_PERF_04** | Dung lượng bộ nhớ RAM chiếm dụng khi chạy | < 120 MB RAM trong toàn bộ quá trình học tập và chơi mini-game. |
| **NFR_PERF_05** | Dung lượng gói cài đặt ứng dụng (APK size) | < 45 MB giúp tải nhanh và tiết kiệm dung lượng lưu trữ trên máy. |

### 6.2 Độ tin cậy & Bảo mật (Reliability & Security)
- **Mã hóa mật khẩu:** 100% mật khẩu người dùng được băm một chiều an toàn bằng thuật toán bcrypt trên máy chủ Supabase Auth, tuyệt đối không lưu trữ plaintext.
- **Chính sách bảo mật hàng (Row Level Security - RLS):** Kích hoạt RLS trên toàn bộ các bảng cơ sở dữ liệu (`profiles`, `game_scores`, `daily_checkins`, `advising_bookings`); học sinh chỉ có quyền đọc/ghi dữ liệu của chính mình.
- **Chữ ký số JWT:** Phiên làm việc được chứng thực bằng JSON Web Token với cơ chế tự động refresh token ngầm.
- **Kiến trúc Offline-First:** Toàn bộ bài học và game hoạt động bình thường khi mất mạng Internet; tỷ lệ crash-free đạt trên 99.8%.

### 6.3 Khả năng mở rộng (Scalability)
- **Kiến trúc ProviderScope Riverpod:** Phân tách rõ ràng giữa tầng hiển thị (Views) và tầng dữ liệu (State/Repository), dễ dàng bổ sung các trò chơi mới hoặc chủ đề từ vựng mới mà không ảnh hưởng tới luồng cũ.
- **Mở rộng hạ tầng đám mây:** Cơ sở dữ liệu Supabase PostgreSQL có thể co dãn tài nguyên linh hoạt theo lưu lượng học sinh đồng thời.

### 6.4 Khả năng sử dụng (Usability)
- **Tối ưu cho trẻ nhỏ:** Nút bấm có kích thước tối thiểu 48px, hình dạng viên thuốc (Pill Shape) bo góc mềm mại, cỡ chữ to rõ ràng, hạn chế tối đa việc bắt trẻ phải đọc những đoạn văn bản dài.
- **Phản hồi trạng thái sinh động:** Âm thanh reo mừng khi làm đúng, hiệu ứng ngôi sao vàng bung nở và giọng đọc TTS hướng dẫn giúp học sinh luôn cảm thấy được khích lệ.

### 6.5 Khả năng bảo trì (Maintainability)
- **Tuân thủ chuẩn Effective Dart:** 100% mã nguồn tuân thủ coding convention của Dart/Flutter và quy chuẩn Sound Null-Safety.
- **Quản lý bộ nhớ nghiêm ngặt:** Tự động hủy lắng nghe (dispose) các controller, animation và audio player khi đóng màn hình, ngăn ngừa triệt để hiện tượng rò rỉ bộ nhớ (Memory Leak).

### 6.6 Khả năng tương thích (Compatibility)
- **Hệ điều hành di động:** Hỗ trợ đầy đủ Android 8.0 (API 26) trở lên và iOS 12.0 trở lên.
- **Tương thích đa tỉ lệ màn hình:** Tự động co dãn giao diện chuẩn xác trên các tỉ lệ màn hình di động phổ biến (16:9, 18:9, 19.5:9, 20:9) và máy tính bảng (Tablet) nhờ cơ chế LayoutBuilder & MediaQuery.

### 6.7 Quản trị dữ liệu & Đạo đức AI (Data Governance & Responsible AI)
- **Bảo vệ dữ liệu trẻ em:** Tuân thủ nghiêm ngặt Luật An toàn thông tin mạng và quy định về bảo vệ trẻ em trên môi trường mạng; không thu thập thông tin định danh cá nhân nhạy cảm của học sinh.
- **Kiểm duyệt nội dung AI:** Trợ lý HocDi AI được cấu hình prompt nghiêm ngặt, từ chối trả lời mọi nội dung nằm ngoài phạm vi học tập và phát triển tư duy lành mạnh của lứa tuổi học sinh lớp 1.

### 6.8 Giám sát & Vận hành (Observability)
- **Ghi log đồng bộ ngoại tuyến:** Ghi nhận chi tiết nhật ký đồng bộ điểm số từ `GameScoreSyncService` để phục vụ kiểm tra đối soát dữ liệu.
- **Giám sát chỉ số API:** Theo dõi thời gian phản hồi và tỷ lệ thành công của các lệnh gọi Supabase BaaS và NKS Central API trên dashboard giám sát vận hành.

---

## 7. Kết luận

Tài liệu Đặc tả Yêu cầu Phần mềm (SRS) này đặt nền móng kỹ thuật vững chắc cho toàn bộ quá trình phát triển, kiểm thử và nghiệm thu ứng dụng HocZiTa v1.0.0. Việc kết hợp chặt chẽ giữa các giải pháp công nghệ hiện đại (Flutter 3, Supabase BaaS, Riverpod 3, Text-to-Speech, HocDi AI) cùng triết lý giáo dục tương tác "Học mà chơi, chơi mà học" sẽ mang đến một môi trường rèn luyện học tập toàn diện, bổ ích và tràn đầy hứng thú cho các em học sinh lớp 1.

---

## 8. Phụ lục: Ma trận truy xuất nguồn gốc yêu cầu (Traceability Matrix)

Bảng ma trận truy xuất nguồn gốc đối chiếu giữa mã yêu cầu chức năng (FR), yêu cầu phi chức năng (NFR), mô-đun mã nguồn thực thi và các mã Test Case kiểm thử tự động trong dự án HocZiTa:

| Mã yêu cầu | Tên chức năng / Yêu cầu kỹ thuật | Mô-đun mã nguồn thực thi | Mã Test Case kiểm thử |
| :--- | :--- | :--- | :--- |
| **FR_AUTH_01** | Đăng ký tài khoản học sinh mới | `lib/features/auth/views/register_screen.dart` | TC_AUTH_14, TC_AUTH_15, TC_AUTH_16 |
| **FR_AUTH_02** | Đăng nhập hệ thống bằng email/mật khẩu | `lib/features/auth/views/login_screen.dart` | TC_AUTH_01 đến TC_AUTH_12 |
| **FR_AUTH_03** | Đăng nhập nhanh một chạm (Saved Accounts) | `lib/features/auth/views/login_screen.dart` | TC_AUTH_13 |
| **FR_AUTH_05** | Chế độ Demo Ngoại tuyến khi mất mạng | `lib/core/services/supabase_service.dart` | TC_AUTH_10, TC_AUTH_11 |
| **FR_AUTH_06** | Đổi mật khẩu và đồng bộ NKS API | `lib/features/profile/views/change_password_screen.dart` | TC_AUTH_17 đến TC_AUTH_22 |
| **FR_LEARN_01** | Bài học Đếm số Toán lớp 1 | `lib/features/learn/views/counting_lesson_screen.dart` | TC_LEARN_01 |
| **FR_LEARN_02** | Bài học Thêm bớt trong phạm vi 100 | `lib/features/learn/views/math_ops_lesson_screen.dart` | TC_LEARN_02 |
| **FR_LEARN_03** | Tiếng Anh 12 chủ đề từ vựng | `lib/features/learn/views/topic_selection_sheet.dart` | TC_LEARN_03 |
| **FR_LEARN_04** | Flashcard Tiếng Anh nâng cao IPA | `lib/features/learn/views/advanced_flashcard_screen.dart` | TC_LEARN_04 |
| **FR_LEARN_05** | Phát âm bản ngữ Text-to-Speech (TTS) | `lib/core/services/tts_service.dart` | TC_GAME_10 |
| **FR_LEARN_07** | Điểm danh nhận quà hàng ngày (Streak) | `lib/features/game/views/daily_checkin_game_screen.dart` | TC_GAME_11 |
| **FR_AI_01** | Trợ lý học tập thông minh HocDi AI | `lib/features/chat/views/chat_panel.dart` | TC_AI_01, TC_AI_02 |
| **FR_GAME_01** | 15 Mini-Games chia 2 tab Toán & English | `lib/features/game/views/game_tab.dart` | TC_GAME_01, TC_GAME_02 |
| **FR_GAME_02** | Đấu trường Sudoku Trí tuệ Đa người chơi | `lib/features/game/views/sudoku_lobby_screen.dart` | TC_GAME_09 |
| **FR_GAME_03** | Xếp hạng 1 - 3 Sao ván chơi | `lib/features/game/views/multiple_choice_game_screen.dart` | TC_GAME_03 đến TC_GAME_06 |
| **FR_GAME_04** | Hàng đợi lưu điểm offline tự động | `lib/core/services/game_score_sync_service.dart` | TC_GAME_07, TC_GAME_08 |
| **FR_PROF_01** | Quản lý hồ sơ và Avatar 3D Clay | `lib/features/profile/views/edit_profile_screen.dart` | TC_PROF_01 đến TC_PROF_04 |
| **FR_PROF_02** | Đặt lịch tư vấn 1:1 với Giáo viên | `lib/features/learn/views/advising_booking_screen.dart` | TC_PROF_05 |
| **FR_PROF_03** | Bảng xếp hạng bục vinh danh 3D Podium | `lib/features/profile/views/profile_tab.dart` | TC_PROF_06, TC_PROF_07 |
| **NFR_COM_01** | Tương thích đa tỉ lệ màn hình di động | Toàn bộ ứng dụng Flutter | TC_SYS_01 |
