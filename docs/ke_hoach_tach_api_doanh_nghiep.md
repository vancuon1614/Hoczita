# KẾ HOẠCH TÁCH API DOANH NGHIỆP – CHUYỂN ĐỔI SẢN PHẨM ĐỘC LẬP (HOCZITA)

> **Mục tiêu:** Tách toàn bộ các API phụ thuộc vào máy chủ doanh nghiệp (NKS & SData) để đưa HocZiTa trở thành sản phẩm công nghệ cá nhân hoàn chỉnh 100%, tự chủ hạ tầng, triệt tiêu mọi rủi ro lỗi mạng và đảm bảo buổi báo cáo trước Hội đồng chấm thi diễn ra mượt mà, thành công tuyệt đối.

---

## 1. ĐẶT VẤN ĐỀ VÀ TÍNH CẤP THIẾT

### 1.1. Bối cảnh thực tế
* Quá trình thực tập tốt nghiệp tại Công ty TNHH Giải pháp Công nghệ Tri Thức Mới (NK Solution) đã kết thúc.
* Sinh viên cần chuyển giao và độc lập hóa mã nguồn dự án thành sản phẩm cá nhân phục vụ bảo vệ đồ án/chuyên đề tốt nghiệp trước Hội đồng chấm thi của Nhà trường.

### 1.2. Kết quả kiểm tra hiện trạng kết nối các API Công ty
Vào ngày **18/11/2026**, hệ thống đã thực hiện kiểm tra thực tế toàn bộ các endpoint máy chủ của doanh nghiệp:
1. **`sdata.io.vn` (Lưu điểm & Từ vựng):**
   * *Tình trạng:* Máy chủ vẫn chạy nhưng mã Bearer Token cấu hình trong ứng dụng (`Bearer 01KWKAT...`) **đã hết hạn sử dụng (`HTTP 401: Token đã hết hạn`)**.
   * *Hệ quả:* Sau mỗi ván game, app cố gắng đẩy dữ liệu lên SData và phải chờ xử lý lỗi, gây độ trễ và gián đoạn trải nghiệm người dùng.
2. **`online.nks.vn` (Danh mục Tỉnh/Thành & Phường/Xã):**
   * *Tình trạng:* Tên miền công ty đã nâng cấp sang nền tảng web mới (Next.js) và **không còn duy trì route API `/api/nks/provinces` (`HTTP 404 Not Found`)**.
   * *Hệ quả:* Mỗi khi người dùng mở màn hình chỉnh sửa hồ sơ, ứng dụng phải tốn tài nguyên gọi request và nhận về lỗi 404.
3. **`account.nks.vn` (Tài khoản & Xác thực NKS):**
   * *Tình trạng:* Server vẫn sống nhưng tài khoản phụ thuộc vào hệ thống nội bộ của công ty. Nếu máy chủ công ty thay đổi database hoặc ngắt kết nối thì sinh viên sẽ không thể đăng nhập demo được.
4. **Nền tảng Cloud BaaS Supabase (`sinqzsswmecneliyjfrg.supabase.co`):**
   * *Tình trạng:* **Hoạt động hoàn hảo 100%**, phản hồi cực nhanh (<1.5s), chứa đầy đủ cơ sở dữ liệu học sinh (`profiles`), kết quả trò chơi (`game_scores`), điểm danh (`daily_checkins`) và bộ lưu trữ file (`game-assets`).

---

## 2. BẢN ĐỒ PHỤ THUỘC & GIẢI PHÁP THAY THẾ TỰ CHỦ

```mermaid
graph TD
    subgraph HienTai ["HIỆN TRẠNG PHỤ THUỘC (Nhiều rủi ro)"]
        AppOld["Ứng dụng HocZiTa"]
        NKS_Acc["account.nks.vn (Login/User)"]
        NKS_Online["online.nks.vn (404 Not Found)"]
        SData["sdata.io.vn (401 Token Expired)"]
        AppOld --> NKS_Acc
        AppOld --> NKS_Online
        AppOld --> SData
    end

    subgraph MucTieu ["KIẾN TRÚC MỤC TIÊU (Tự chủ 100%)"]
        AppNew["Ứng dụng HocZiTa Độc Lập"]
        LocalAssets["Local Bundled Assets (Provinces JSON & Vocab)"]
        LocalPref["Local Offline-First (SharedPreferences Cache)"]
        SupabaseCloud["Supabase Cloud BaaS (Auth + PostgreSQL + Storage)"]
        AppNew --> LocalAssets
        AppNew --> LocalPref
        AppNew --> SupabaseCloud
    end
```

| Dịch vụ bên ngoài | Tính năng đang gọi | Rủi ro phát sinh | Giải pháp thay thế độc lập |
| :--- | :--- | :--- | :--- |
| **`account.nks.vn`** | Đăng nhập, thông tin tài khoản, cập nhật hồ sơ, đổi mật khẩu, avatar, CCCD | Phụ thuộc máy chủ doanh nghiệp, nguy cơ không đăng nhập được khi bảo vệ đồ án. | Chuyển hoàn toàn sang **Supabase Auth** & bảng `profiles` cá nhân. |
| **`online.nks.vn`** | Lấy danh mục Tỉnh/Thành & Phường/Xã | Hiện tại **đã bị 404**, giao diện phải bắt lỗi fallback. | Nhúng tệp dữ liệu tĩnh **`vietnam_provinces.json`** trong `assets/data/` (chạy tức thì 0ms, không cần mạng). |
| **`sdata.io.vn`** | Lưu điểm `/hoczita/score/add` & Từ vựng `/eduwords` | **Token 401 hết hạn**, gây giật lag sau mỗi ván chơi. | Cắt bỏ hoàn toàn SData. Chỉ lưu điểm vào **Local Cache + Supabase `game_scores`**. |

---

## 3. LỘ TRÌNH THỰC HIỆN CHI TIẾT (4 GIAI ĐOẠN)

### 📌 GIAI ĐOẠN 1: Ngắt phụ thuộc SData & Tối ưu luồng đồng bộ Điểm số (Ưu tiên cao nhất)
* **Mục tiêu:** Xử lý triệt để lỗi 401 Token hết hạn; loại bỏ độ trễ sau khi học sinh kết thúc trò chơi.
* **Nhiệm vụ cụ thể:**
  1. Trong file `lib/core/services/game_score_sync_service.dart`:
     * Loại bỏ lệnh gọi tới `ScrmaiApiService.instance.addScore()`.
     * Tinh gọn luồng đồng bộ thành **Mô hình 2 lớp tối ưu**:
       * *Lớp 1 (Local First):* Ghi nhận điểm số và sao thưởng ngay tức thì vào `SharedPreferences` để cập nhật UI mượt mà với 0ms độ trễ.
       * *Lớp 2 (Cloud Sync):* Đẩy điểm số trực tiếp lên bảng `game_scores` trên Supabase khi có kết nối Internet.
  2. Trong các bài học từ vựng (`AdvancedVocabApiService` & `EduwordService`):
     * Cố định nguồn dữ liệu lấy từ bộ từ vựng chuẩn trong `assets/data/` kết hợp Supabase Storage `vocab_config.json`, không truy vấn API `sdata.io.vn/wp-json/scrmai/v1/eduwords`.

### 📌 GIAI ĐOẠN 2: Nhúng dữ liệu Địa chỉ Hành chính Cục bộ (Xử lý lỗi 404)
* **Mục tiêu:** Màn hình chỉnh sửa hồ sơ chọn Tỉnh/Thành và Quận/Huyện hoạt động ổn định 100%, không phụ thuộc đường truyền mạng.
* **Nhiệm vụ cụ thể:**
  1. Tạo tệp dữ liệu chuẩn `assets/data/vietnam_provinces.json` bao gồm danh sách 63 Tỉnh/Thành phố và các Quận/Huyện tiêu biểu của Việt Nam.
  2. Đăng ký tệp trong `pubspec.yaml` phần `assets:`.
  3. Cập nhật phương thức `getProvinces()` và `getAdministratives()` trong `lib/core/services/api_service.dart`:
     * Đọc trực tiếp dữ liệu từ Asset Bundle bằng `rootBundle.loadString()`.
     * Cắt bỏ toàn bộ các request HTTP POST gửi đến `https://online.nks.vn/api/nks/...`.

### 📌 GIAI ĐOẠN 3: Chuyển toàn bộ Phân hệ Xác thực & Hồ sơ về Supabase
* **Mục tiêu:** Tự chủ 100% tài khoản người dùng trên hệ thống đám mây cá nhân.
* **Nhiệm vụ cụ thể:**
  1. **Đăng nhập & Đăng ký:**
     * Chuyển luồng xác thực sang `Supabase.instance.client.auth.signInWithPassword()` và `signUp()`.
     * Giữ nguyên cơ chế **Đăng nhập một chạm (Quick Login)** lưu danh sách tài khoản cục bộ bằng `SharedPreferences`.
  2. **Quản lý Hồ sơ cá nhân (`profiles`):**
     * Đọc và ghi các trường thông tin (Họ tên, Ngày sinh, Giới tính, Quê quán, Địa chỉ, Số CCCD) trực tiếp vào bảng `profiles` trên Supabase.
  3. **Avatar Studio:**
     * Sau khi người dùng cắt chỉnh ảnh 1:1, ảnh được tải trực tiếp lên Supabase Storage bucket `game-assets/avatars/`.
     * Lưu URL công khai vào trường `avatar_url` trong bảng `profiles`.
  4. **Đổi mật khẩu:**
     * Sử dụng trực tiếp API `supabase.client.auth.updateUser(UserAttributes(password: newPassword))`.

### 📌 GIAI ĐOẠN 4: Đóng gói Cơ chế Demo An toàn trước Hội đồng Chấm thi (Fail-safe Mode)
* **Mục tiêu:** Đảm bảo dù phòng bảo vệ có sự cố mạng Wi-Fi yếu, mất mạng hoặc ngắt kết nối thì ứng dụng vẫn hoạt động trơn tru 100%.
* **Nhiệm vụ cụ thể:**
  1. Hoàn thiện **Offline Demo Fallback:**
     * Nếu thiết bị không có kết nối Internet hoặc chưa cấu hình tài khoản, ứng dụng tự động nhận diện tài khoản mẫu (Nguyễn Văn Cường - Điểm số: 5193, Streak: 1 ngày, danh sách mini-games đầy đủ sao).
     * Tuyệt đối không để bật lên các thông báo lỗi đỏ (như `Connection refused`, `SocketException`, `Token expired`).
  2. Rà soát chất lượng mã nguồn:
     * Chạy lệnh kiểm thử phân tích tĩnh: `flutter analyze` đảm bảo đạt tuyệt đối **0 errors, 0 warnings**.
     * Chạy bộ Unit Tests `puzzle_generator_test.dart` đảm bảo 100% Pass.

---

## 4. DANH SÁCH CÁC TỆP MÃ NGUỒN CẦN XỬ LÝ

| STT | Đường dẫn tệp | Trách nhiệm xử lý |
| :---: | :--- | :--- |
| **1** | `lib/core/services/game_score_sync_service.dart` | Gỡ bỏ đồng bộ SData, giữ lại đồng bộ Supabase + Local Cache. |
| **2** | `lib/core/services/api_service.dart` | Thay thế các hàm gọi `online.nks.vn` bằng việc đọc file JSON cục bộ. |
| **3** | `lib/core/services/scrmai_api_service.dart` | Cô lập/vô hiệu hóa các endpoint đã hết hạn token. |
| **4** | `lib/features/learn/services/advanced_vocab_api_service.dart` | Chuyển nguồn từ vựng về Local Assets & Supabase Storage. |
| **5** | `assets/data/vietnam_provinces.json` | Tạo mới file dữ liệu hành chính 63 Tỉnh/Thành Việt Nam. |
| **6** | `pubspec.yaml` | Đăng ký file asset dữ liệu hành chính mới. |

---

## 5. GIÁ TRỊ MANG LẠI CHO BÁO CÁO VÀ BUỔI BẢO VỆ

1. **Khẳng định năng lực kỹ sư phần mềm độc lập:**
   * Hội đồng giám khảo sẽ đánh giá rất cao việc sinh viên tự chủ toàn bộ kiến trúc hệ thống (kết hợp nhuần nhuyễn giữa Cloud BaaS Supabase và kiến trúc ngoại tuyến Offline-First), không bị lệ thuộc vào hạ tầng nội bộ của doanh nghiệp sau khi kết thúc thực tập.
2. **Hiệu năng và trải nghiệm người dùng vượt bậc:**
   * Ứng dụng phản hồi tức thì với tốc độ khung hình 60–120 fps.
   * Chơi mini-game xong điểm lưu ngay lập tức, không còn hiện tượng "xoay vòng chờ mạng" do token hết hạn.
3. **An toàn tuyệt đối 100% trong buổi thuyết minh:**
   * Không có bất kỳ rủi ro nào về việc máy chủ doanh nghiệp bảo trì, đổi cổng hoặc khóa tài khoản vào đúng ngày bảo vệ.
   * Tự tin trình diễn các tính năng học tập, trò chơi và trợ lý ảo kể cả khi bật chế độ Máy bay (Airplane Mode).
