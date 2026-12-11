# USER GUIDE
# HOCZITA APP
### Tài liệu Hướng dẫn Sử dụng Hệ thống Người dùng (User System)
**User System**

**APK Download:** [https://drive.google.com/drive/folders/1Tl3Sa3v8Ia5FlsC9rcrTLUWPzrynYlPf?usp=drive_link](https://drive.google.com/drive/folders/1Tl3Sa3v8Ia5FlsC9rcrTLUWPzrynYlPf?usp=drive_link)

| Biểu tượng | Thông tin liên hệ đơn vị phát triển |
| :---: | :--- |
| <img src="../ImageFolder/nks_icon.png" width="100"/> | **NKS**<br>[a] 222 Le Van Sy St., Ward 14, Dist. 3, HCMC<br>[t/f] (+84) 932.030.958<br>[w] http://www.nks.com.vn<br>[e] info@nks.com.vn |

| Role | Email | Password |
| :--- | :--- | :--- |
| **User (Học sinh)** | `hocsinh@gmail.com` | `12345678` |
| **User (Phụ huynh)** | `cuongnguyen@gmail.com` | `12345678` |
| **Guest (Offline Demo)** | `guest@hoczita.edu.vn` | *(Đăng nhập tự động không cần mật khẩu)* |

---

## CHƯƠNG 1: KHỞI ĐỘNG, CHUỖI ONBOARDING, XÁC THỰC & CHẾ ĐỘ OFFLINE DEMO

Chương này hướng dẫn người dùng mới làm quen với ứng dụng HocZiTa, chuỗi màn hình Onboarding giới thiệu phương pháp học tập kết hợp trò chơi sinh động, quy trình đăng ký/đăng nhập tài khoản học sinh, tính năng ghi nhớ tài khoản thông minh một chạm và chế độ cứu cánh Offline Demo khi gặp sự cố mạng hoặc máy chủ.

### 1.1. Màn hình Khởi động (Splash) & Chuỗi Onboarding khám phá (Bước 1 – Bước 3)

| <img src="../ImageFolder/Designer.png" width="180"/> | <img src="../ImageFolder/mathcount.gif" width="180"/> | <img src="../ImageFolder/flashcard.gif" width="180"/> |
| :---: | :---: | :---: |
| **Hình 1.1: Màn hình Chào mừng (Splash)** | **Hình 1.2: Onboarding Bước 2: Toán học thú vị** | **Hình 1.3: Onboarding Bước 3: Ngoại ngữ 3D** |

•  **Hình 1.1 – Màn hình Khởi động & Onboarding Bước 1 (Học Mà Chơi, Chơi Mà Học):** Khi mở ứng dụng lần đầu, màn hình hiển thị logo HocZiTa phát sáng nổi bật trong 1.8 giây, sau đó chuyển sang màn hình Onboarding đầu tiên giới thiệu triết lý giáo dục tương tác đa giác quan, giúp trẻ vừa tiếp thu kiến thức vừa giải trí nhẹ nhàng.  
•  **Hình 1.2 – Onboarding Bước 2 (Toán Lớp 1 Thú Vị):** Giới thiệu trực quan về phương pháp đếm đồ vật quen thuộc (quả táo, gấu bông, ngôi sao) và các phép tính thêm bớt trong phạm vi 100, tạo nền tảng tư duy số học tự nhiên và vững chắc cho học sinh.  
•  **Hình 1.3 – Onboarding Bước 3 (Chinh Phục Ngoại Ngữ):** Minh họa tính năng Flashcard 3D sinh động, phát âm chuẩn bản ngữ qua bộ đọc Text-to-Speech (TTS) và kho trò chơi lật thẻ phản xạ tốc độ cao. Người dùng có thể vuốt ngang qua trái hoặc bấm nút "Bắt đầu ngay" để chuyển sang màn hình Xác thực.

### 1.2. Đăng ký tài khoản, Đăng nhập một chạm & Chế độ cứu cánh Offline Demo

| <img src="../ImageFolder/hzt.png" width="180"/> | <img src="../ImageFolder/store_mini_games.gif" width="180"/> | <img src="../ImageFolder/nks_icon.png" width="180"/> |
| :---: | :---: | :---: |
| **Hình 1.4: Tạo tài khoản học sinh mới** | **Hình 1.5: Đăng nhập & Saved Accounts** | **Hình 1.6: Hộp thoại kích hoạt Chế độ Offline** |

•  **Hình 1.4 – Màn hình Tạo tài khoản mới (Đăng ký):** Chạm vào dòng chữ "Đăng ký ngay" tại màn hình Đăng nhập. Nhập đầy đủ 4 trường: Tên người dùng (Username >= 3 ký tự), Địa chỉ Email, Mật khẩu (>= 6 ký tự) và Xác nhận mật khẩu. Nhấn "Đăng ký" để hoàn tất. Hệ thống gửi thư kích hoạt qua Supabase Auth và hiển thị thanh thông báo xanh chúc mừng.  
•  **Hình 1.5 – Màn hình Đăng nhập & Tính năng Đăng nhập nhanh một chạm (Saved Accounts):** Nhập Email và Mật khẩu rồi bấm "Đăng nhập". Nhấn biểu tượng Con mắt để kiểm tra mật khẩu. Sau lần đăng nhập đầu tiên, ứng dụng tự động lưu trữ thông tin (Avatar, Tên, Email); ở các lần tiếp theo màn hình hiển thị sẵn Thẻ tài khoản chào đón buổi sáng/chiều/tối, bé chỉ cần nhập mật khẩu hoặc nhấn đổi tài khoản một chạm.  
•  **Hình 1.6 – Chế độ Khách (Guest Mode) & Chế độ Demo Ngoại tuyến (Offline Demo Fallback):** Khi thiết bị mất kết nối mạng hoặc máy chủ Supabase báo bảo trì (503), ứng dụng tự động hiển thị popup cứu cánh. Nhấn nút "Chế độ Offline" để kích hoạt ngay tài khoản khách ngoại tuyến (`guest@hoczita.edu.vn`), giúp trẻ không bị gián đoạn giờ học và chơi.

---

## CHƯƠNG 2: TRANG CHỦ HỌC TẬP & KHO BÀI HỌC TOÁN - TIẾNG ANH (TAB HỌC TẬP)

Sau khi đăng nhập thành công, người dùng được đưa tới màn hình Trang chủ Học tập (Learn Dashboard) – trung tâm điều phối việc rèn luyện hàng ngày với Header Cobalt Blue đặc trưng, thanh điểm danh chuỗi ngày học và kho bài học Toán học - Tiếng Anh tương tác trực quan.

### 2.1. Tổng quan Giao diện Trang chủ Học tập & Chuỗi ngày Điểm danh (Streak)

| <img src="../ImageFolder/Designer.png" width="220"/> | <img src="../ImageFolder/mathcount.gif" width="220"/> |
| :---: | :---: |
| **Hình 2.1: Giao diện Trang chủ Học tập (Learn Dashboard)** | **Hình 2.2: Thẻ Điểm danh ngày & Nhận quà Kim Cương** |

•  **Hình 2.1 – Màn hình Trang chủ Học tập (Tab "Học tập"):** Bao gồm các phân khu chức năng chính:  
  ◦  **Khung Header Cobalt Blue & Huy hiệu Sao:** Hiển thị lời chào cá nhân hóa theo buổi ("Chào buổi sáng, Cuong Nguyen! 👋"), ảnh đại diện 3D và huy hiệu Điểm tích lũy vàng sáng.  
  ◦  **Thẻ Điểm danh ngày (Week Check-in):** Theo dõi chuỗi 7 ngày rèn luyện trong tuần với biểu tượng kim cương sáng rõ.  
  ◦  **Thẻ Tiến độ rèn luyện hôm nay:** Thanh tiến độ trực quan hiển thị phần trăm câu hỏi Toán và Tiếng Anh đã hoàn thành trong ngày.  
  ◦  **Thanh điều hướng nổi (Floating Pill Navigation Dock):** Bao gồm 3 tab cố định ở chân màn hình: Học tập, Trò chơi, Tài khoản với hiệu ứng Gradient Pill mềm mại.  
•  **Hình 2.2 – Thẻ Điểm danh nhận quà hàng ngày (Daily Check-in Streak):** Mỗi ngày mở app và chạm vào thẻ điểm danh, hệ thống tự động cộng thưởng +10 Kim cương 💎 và duy trì chuỗi Streak rèn luyện bền vững.

### 2.2. Khóa học Toán học Lớp 1 & Tiếng Anh 12 Chủ đề Cơ bản & Nâng cao

| <img src="../ImageFolder/thembotvuinhon.gif" width="220"/> | <img src="../ImageFolder/flashcard.gif" width="220"/> |
| :---: | :---: |
| **Hình 2.3: Bài học Đếm số & Thêm bớt trong phạm vi 100** | **Hình 2.4: Khóa học Tiếng Anh & Flashcard 3D IPA** |

•  **Hình 2.3 – Khóa học Toán học lớp 1 (Đếm số & Thêm bớt):** Bao gồm 2 học phần cốt lõi:  
  ◦  **Bài học Đếm số (Counting Lesson):** Màn hình xuất hiện các đồ vật thân thuộc (quả táo, chú gấu, ngôi sao, ô tô). Bé đếm số lượng và chạm vào đáp án đúng bên dưới kèm âm thanh reo mừng và hiệu ứng bung sao vàng.  
  ◦  **Bài học Thêm bớt (Math Ops Lesson):** Cung cấp phép tính cộng trừ từ phạm vi 10, 20 đến 100 với hình ảnh minh họa số lượng tăng/giảm trực quan giúp hình thành tư duy toán logic.  
•  **Hình 2.4 – Khóa học Tiếng Anh (Cơ bản & Nâng cao):** Được thiết kế 2 tầng học tập:  
  ◦  **Cơ bản (12 Chủ đề Từ vựng):** Động vật (Animals), Màu sắc (Colors), Hoa quả (Fruits), Gia đình (Family), Số đếm (Numbers), Trường học (School)... kèm hình ảnh 3D Clay rực rỡ và cơ chế không lặp thẻ trong một chu kỳ.  
  ◦  **Nâng cao (Flashcard 3D IPA & TTS):** Lọc theo phân tầng trình độ CEFR (A1–B2), chạm vào thẻ để lật mặt sau (3D Flip Card), xem phiên âm chuẩn quốc tế IPA, giải nghĩa và câu ví dụ; chạm Loa để nghe giọng đọc TTS.

### 2.3. Quét Tài Liệu OCR, Tạo Flashcard Cá Nhân & Thống Kê Tiến Độ Học Tập

•  **Quét Tài Liệu Học Tập (OCR):** Từ tab Học tập, mở màn hình Quét tài liệu để chụp ảnh từ camera hoặc chọn từ thư viện. Ứng dụng tự động tiền xử lý ảnh (`OcrPreprocessor`: chuyển xám, tăng tương phản, xoay chỉnh hướng) rồi nhận dạng văn bản hệ chữ Latin trực tiếp trên thiết bị (Google ML Kit). Người học có thể hiệu đính lại chữ, nghe phát âm (TTS), hỏi trợ lý AI hoặc lưu vào **Kho tài liệu cá nhân** (nhận `+15 XP`).  
•  **Tạo Flashcard & Ôn Tập Từ Tài Liệu:** Mở tài liệu đã lưu → chọn **Tạo Flashcard** để trích xuất danh sách từ gợi ý, nhập nghĩa tiếng Việt (hỗ trợ sửa/xoá/ghi chú thẻ, nhận `+10 XP`) và chuyển ngay sang 3 chế độ ôn tập (Lật thẻ, Ghép cặp từ–nghĩa, Sắp xếp chữ cái; hoàn thành nhận `+20 XP`).  
•  **Bảng Thống Kê Tiến Độ (`LearningDashboardScreen`):** Chạm biểu tượng Thống kê ngay trên thanh tiêu đề tab Học tập để xem tổng XP, cấp độ, số tài liệu OCR, số flashcard, số sao trung bình, chuỗi ngày điểm danh liên tiếp và biểu đồ hoạt động 7 ngày gần nhất. Toàn bộ dữ liệu đệm trên thiết bị được cô lập riêng theo từng tài khoản.

---

## CHƯƠNG 3: TRỢ LÝ HỌC TẬP THÔNG MINH HOCDI AI (AI COMPANION)

HocDi AI là trợ lý học tập sư phạm ảo hoạt động 24/7, luôn đồng hành giải đáp thắc mắc, hướng dẫn tư duy toán học và cổ vũ tinh thần cho học sinh nhỏ tuổi bằng ngôn từ gần gũi, ấm áp.

| <img src="../ImageFolder/Designer.png" width="300"/> |
| :---: |
| **Hình 3.1: Giao diện Trợ lý ảo Học tập HocDi AI (Global Chat Panel)** |

•  **Hình 3.1 – Màn hình Trợ lý ảo HocDi AI (Tab Học tập hoặc Biểu tượng nổi):** Bao gồm các tiện ích tương tác nổi bật:  
  ◦  **Biểu tượng robot nổi toàn cục:** Nút robot HocDi luôn sẵn sàng hỗ trợ tại mọi màn hình học tập chính mà không làm gián đoạn bài học.  
  ◦  **Gợi ý câu hỏi nhanh (Quick Chips):** Cung cấp 3 nút bấm tiện lợi: 📖 Hỏi từ vựng (giải nghĩa từ kèm ví dụ), 🧮 Gợi ý giải toán (hướng dẫn tư duy đếm số mà không giải bài hộ), ✨ Lời động viên (tiếp thêm năng lượng học tập tích cực).  
  ◦  **Tương tác hội thoại sư phạm & Hạn mức sử dụng:** Khung nhập nội dung thân thiện, AI phản hồi tức thì với giọng văn phù hợp học sinh. Yêu cầu gửi lên máy chủ được xác thực bằng phiên đăng nhập (JWT) và áp dụng hạn mức **tối đa 30 tin nhắn/ngày/người dùng** để bảo đảm ổn định dịch vụ; khi mất mạng vẫn hỗ trợ tra cứu từ vựng và tính toán cơ bản cục bộ.

---

## CHƯƠNG 4: KHO TRÒ CHƠI TRÍ TUỆ MINI-GAMES & ĐẤU TRƯỜNG SUDOKU (TAB TRÒ CHƠI)

Hệ thống Mini-games phong phú với 15 trò chơi rèn luyện phản xạ ngôn ngữ và tư duy logic toán học, tích hợp cơ chế đấu trường Sudoku trực tuyến và hàng đợi lưu điểm ngoại tuyến tự động.

### 4.1. Nhóm Trò chơi Ngoại ngữ (English Games)

| <img src="../ImageFolder/memorymatch.gif" width="180"/> | <img src="../ImageFolder/pictureguess.gif" width="180"/> | <img src="../ImageFolder/crossword.gif" width="180"/> |
| :---: | :---: | :---: |
| **Hình 4.1: Game Memory Match** | **Hình 4.2: Game Picture Guess** | **Hình 4.3: Game English Crossword** |

| <img src="../ImageFolder/wordscramble.webp" width="220"/> | <img src="../ImageFolder/magic_word.gif" width="220"/> |
| :---: | :---: |
| **Hình 4.4: Game Word Scramble** | **Hình 4.5: Game Magic Words** |

•  **Hình 4.1 – Memory Match (Lật thẻ ghép cặp):** Trò chơi lật tìm các cặp thẻ tương ứng giữa từ tiếng Anh và hình ảnh 3D Clay, giúp củng cố trí nhớ không gian và từ vựng.  
•  **Hình 4.2 – Picture Guess (Đoán tranh 4 lựa chọn):** Quan sát tranh ảnh gợi ý (tự động hiển thị biểu tượng dự phòng khi mất mạng) và chọn từ vựng đúng trong 4 phương án.  
•  **Hình 4.3 – English Crossword (Giải ô chữ tiếng Anh):** Trò chơi giải ô chữ theo hàng ngang và dọc dựa trên hình ảnh tranh vẽ trực quan.  
•  **Hình 4.4 – Word Scramble (Ghép chữ cái xáo trộn):** Chạm/ghép các chữ cái bị đảo lộn vị trí để tạo thành từ vựng tiếng Anh chính xác (hỗ trợ từ dài 3–10 chữ cái, không lộ đúng/sai giữa ván mà tổng kết chi tiết ở cuối ván).  
•  **Hình 4.5 – Magic Words (Ma trận tìm từ vựng):** Truy tìm các từ vựng ẩn giấu trong bảng ma trận chữ cái theo 3 cấp độ hiển thị bằng nhãn văn bản chuẩn (đạt tương phản WCAG 2.1 AA).  
•  **Trò chơi bổ trợ khác:** Bao gồm Flashcard Speed Run (lật thẻ tốc độ 10 câu).

### 4.2. Nhóm Trò chơi Toán học & Đấu trường Sudoku Trí tuệ Đa người chơi

| <img src="../ImageFolder/sosanhtraiphai.gif" width="180"/> | <img src="../ImageFolder/Multiplication.webp" width="180"/> | <img src="../ImageFolder/sudoku.webp" width="180"/> |
| :---: | :---: | :---: |
| **Hình 4.6: Game So Sánh Trái Phải** | **Hình 4.7: Bảng Cửu Chương Âm Thanh** | **Hình 4.8: Đấu trường Sudoku Online** |

•  **Hình 4.6 – So Sánh Trái Phải & Tính Nhanh:** So sánh số lượng đồ vật hai bên để điền dấu `>`, `<`, `=` hoặc giải nhanh 10 phép tính cộng trừ theo đồng hồ đếm xuôi tổng thời gian (`MM:SS`).  
•  **Hình 4.7 – Bảng Cửu Chương Âm Thanh & Bong Bóng Toán Học:** Luyện tập bảng nhân từ 2 đến 9 kèm giọng đọc phát âm từng phép tính sống động và trò chơi chạm nổ bong bóng kết quả đúng.  
•  **Hình 4.8 – Sudoku Trí Tuệ:** Rèn luyện tư duy logic theo các cấp độ từ Dễ đến Khó (giao diện chọn chế độ đạt chuẩn tương phản WCAG 2.1 AA), tích hợp nút bật/tắt âm thanh (`GameSoundToggleButton`) và đồng bộ điểm tự động qua `GameScoreSyncService` cả khi online lẫn offline.  
•  **Cơ chế tính thời gian, chấm điểm chống lạm phát & Tự kết thúc ván (`ADR-07`, `ADR-08`):**  
  ◦  Các mini-game dạng 10 câu hỏi sử dụng **đồng hồ đếm xuôi tổng thời gian (`MM:SS`)**, không tiết lộ đúng/sai giữa chừng mà báo cáo đối chiếu toàn bộ 10 câu ở màn hình **Tổng kết cuối ván**.  
  ◦  **Thang điểm vừa phải chống lạm phát (`35–60 điểm/ván`):** `3–5 điểm/câu` tùy mức độ khó, cộng thêm điểm thưởng tốc độ (`+5` đến `+10 điểm`) chỉ khi làm đúng từ `6/10` câu trở lên trong thời gian chuẩn (`parTime`).  
  ◦  **Chấm sao (`0–3 sao`):** `3 sao` (`>= 9` câu đúng trong `<= 1.2 × parTime`), `2 sao` (`>= 7` câu đúng hoặc `>= 9` câu quá giờ), `1 sao` (`>= 4` câu đúng), `0 sao` (`< 4` câu đúng).  
  ◦  **Tự kết thúc khi treo `>= 10 phút` & Quy đổi XP (`ADR-06`, `ADR-08`):** Nếu người chơi không tương tác liên tục từ 10 phút trở lên, ván chơi tự động kết thúc an toàn, lưu các câu đã hoàn thành (`speedBonus = 0`) và thông báo lý do. Hoàn thành mini-game qua `GameScoreSyncService` đồng thời cộng XP tích luỹ theo số sao (`1 sao = +10 XP`, `2 sao = +15 XP`, `3 sao = +25 XP`, bài học Toán `+10 XP`); khi mất mạng, dữ liệu được lưu đệm cục bộ và tự động đồng bộ lên Supabase khi có kết nối trở lại.

---

## CHƯƠNG 5: HỒ SƠ HỌC SINH, AVATAR 3D CLAY & BẢNG XẾP HẠNG PODIUM (TAB TÀI KHOẢN)

Chương này hướng dẫn quản lý thông tin học sinh, chọn Avatar 3D Clay ngộ nghĩnh và tra cứu bảng xếp hạng vinh danh Top học sinh xuất sắc.

### 5.1. Hồ sơ cá nhân & Studio Avatar 3D Clay

| <img src="../ImageFolder/Designer.png" width="220"/> |
| :---: |
| **Hình 5.1: Màn hình Hồ sơ & Avatar Studio 3D Clay** |

•  **Hình 5.1 – Màn hình Hồ Sơ Cá Nhân & Studio Avatar 3D Clay:** Theo dõi Họ tên, Email, Cấp độ (`Lv.X`) kèm thanh tiến độ XP hợp nhất (`ADR-06`), Tổng điểm tích lũy và Thứ hạng hiện tại. Nhấn "Chỉnh sửa hồ sơ" để cập nhật tên mới hoặc chọn Avatar 3D Clay trong bộ sưu tập hay tải ảnh đại diện từ máy.

### 5.2. Bảng xếp hạng Bục vinh danh 3D Podium & Đổi mật khẩu tài khoản

| <img src="../ImageFolder/Designer.png" width="220"/> | <img src="../ImageFolder/nks_icon.png" width="220"/> |
| :---: | :---: |
| **Hình 5.3: Bục vinh danh Top 3 Podium & BXH** | **Hình 5.4: Màn hình Đổi mật khẩu đồng bộ NKS API** |

•  **Hình 5.3 – Bảng Xếp Hạng Thành Viên & Bục Vinh Danh 3D Podium:** Vinh danh 3 học sinh có điểm số rèn luyện cao nhất hệ thống với vương miện Quán quân (Gold), Á quân (Silver), Quý quân (Bronze). Bộ lọc linh hoạt theo Tất cả thời gian, Tháng này, Năm nay và lọc theo từng mini-game yêu thích.  
•  **Hình 5.4 – Màn hình Đổi Mật Khẩu:** Vào Chi tiết hồ sơ -> Đổi mật khẩu. Nhập mật khẩu hiện tại, nhập mật khẩu mới (tối thiểu 6 ký tự, không chứa khoảng trắng đầu/cuối). Hệ thống cập nhật trực tiếp qua Supabase Auth.

---

## CHƯƠNG 6: HƯỚNG DẪN XỬ LÝ SỰ CỐ, CÀI ĐẶT THIẾT BỊ & THÔNG TIN HỖ TRỢ

Bảng tổng hợp xử lý các tình huống lỗi thường gặp, yêu cầu cấu hình thiết bị di động, bảng thuật ngữ và thông tin hỗ trợ kỹ thuật NKS.

### 6.1. Bảng tổng hợp các thông báo lỗi xác thực và cách xử lý

| Tình huống thực tế | Thông báo CHÍNH XÁC của ứng dụng | Vị trí hiển thị | Hướng dẫn xử lý cho người dùng |
| :--- | :--- | :--- | :--- |
| **Để trống Email** | Vui lòng nhập địa chỉ email | Dưới ô Email (Đỏ) | Nhập địa chỉ email hợp lệ của bạn. |
| **Email sai định dạng** | Email không hợp lệ (ví dụ: hocsinh@domain.com) | Dưới ô Email (Đỏ) | Kiểm tra ký tự @ và tên miền .com. |
| **Để trống Mật khẩu** | Vui lòng nhập mật khẩu | Dưới ô Mật khẩu | Nhập mật khẩu tài khoản. |
| **Mật khẩu < 6 ký tự** | Mật khẩu phải dài ít nhất 6 ký tự | Dưới ô Mật khẩu | Nhập mật khẩu từ 6 ký tự trở lên. |
| **Mật khẩu chứa khoảng trắng** | Mật khẩu không được bắt đầu hoặc kết thúc bằng khoảng trắng | Dưới ô Mật khẩu | Xóa khoảng trắng thừa ở đầu hoặc cuối. |
| **Tài khoản không tồn tại / Sai pass** | Tài khoản không tồn tại trong hệ thống, vui lòng tạo mới. | Hộp thoại Popup | Kiểm tra lại chính xác email/mật khẩu hoặc đăng ký mới. |
| **Chưa kích hoạt email** | Tài khoản đã được tạo nhưng chưa xác nhận Email... | Hộp thoại Popup | Mở hộp thư Gmail/Email đã đăng ký và nhấn link kích hoạt. |
| **Mất mạng / Lỗi máy chủ (503)** | Không có kết nối mạng hoặc máy chủ hiện đang bảo trì (503)... | Hộp thoại Popup | Bấm chọn "Chế độ Offline" để kích hoạt demo ngoại tuyến. |

### 6.2. Cấu hình thiết bị đề nghị & Bảng thuật ngữ

| Thành phần | Cấu hình tối thiểu | Cấu hình đề nghị |
| :--- | :--- | :--- |
| **Hệ điều hành (Android-only)** | Android 8.0 (Oreo - API 26) trở lên | Android 11.0 / 12.0 / 13.0 / 14.0+ *(không hỗ trợ iOS theo ADR-10; tự động thoát an toàn khi không tương tác `>= 15 phút` theo ADR-09)* |
| **Bộ xử lý (CPU)** | Quad-core 1.5 GHz | Octa-core 2.0 GHz trở lên |
| **Bộ nhớ RAM** | 2.0 GB RAM | 3.0 GB – 4.0 GB RAM trở lên |
| **Dung lượng trống** | 150 MB bộ nhớ khả dụng | 300 MB bộ nhớ khả dụng |
| **Màn hình** | Độ phân giải HD (720 x 1280), 16:9 | Full HD+ (1080 x 2400), 20:9 |
| **Kết nối mạng** | Wi-Fi / 3G / 4G hoặc sử dụng Offline | Wi-Fi băng thông rộng ổn định |
| **Âm thanh** | Loa ngoài hoặc tai nghe hoạt động tốt | Loa âm thanh nổi (Stereo) |

### Kênh thông tin hỗ trợ kỹ thuật:
•  **Đơn vị phát triển:** Công ty Cổ phần NKS (NKS Company).  
•  **Email hỗ trợ kỹ thuật:** `support@nks.com.vn` hoặc `cuongnv.dev@hoczita.edu.vn`.  
•  **Hotline chăm sóc khách hàng:** (+84) 932.030.958 (Giờ hành chính từ 8:00 đến 17:30).
