# TÀI LIỆU KIẾN TRÚC HỆ THỐNG VÀ KẾ HOẠCH TRIỂN KHAI
## ĐỀ TÀI: XÂY DỰNG ỨNG DỤNG DI ĐỘNG HỖ TRỢ HỌC TẬP CÁ NHÂN HÓA (MÔN TOÁN LỚP 4 - 5: CHUYÊN ĐỀ PHÂN SỐ)

---

- **Cơ sở đào tạo:** Trường Đại học Thủ Dầu Một (TDMU)
- **Khoa / Ngành:** Công nghệ Thông tin / Lập trình Thiết bị Di động
- **Sinh viên thực hiện:** Nguyễn Văn Cường
- **Mã số sinh viên (MSSV):** `2224801030404`
- **Tên Package:** `vn.edu.tdmu.nguyenvancuong.canhanhoatoanhoc`
- **Đường dẫn dự án:** `C:\Personal\LapTrinhDiDong\CaNhanHoa_ToanHoc`
- **Nền tảng công nghệ:** Native Android (Java 17, Android SDK 36, Min SDK 24)

---

## MỤC LỤC
1. [TỔNG QUAN ĐỀ TÀI & MỤC TIÊU NGHIÊN CỨU](#1-tổng-quan-đề-tài--mục-tiêu-nghiên-cứu)
2. [KIẾN TRÚC HỆ THỐNG PHÂN TẦNG (LAYERED ARCHITECTURE)](#2-kiến-trúc-hệ-thống-phân-tầng-layered-architecture)
3. [MÔ HÌNH DỮ LIỆU & ĐỒ THỊ TRI THỨC (KNOWLEDGE GRAPH DAG)](#3-mô-hình-dữ-liệu--đồ-thị-tri-thức-knowledge-graph-dag)
4. [CHI TIẾT THUẬT TOÁN CÁ NHÂN HÓA & SƯ PHẠM](#4-chi-tiết-thuật-toán-cá-nhân-hóa--sư-phạm)
5. [LUỒNG TRẢI NGHIỆM NGƯỜI DÙNG (USER FLOW)](#5-luồng-trải-nghiệm-người-dùng-user-flow)
6. [NỘI DUNG ĐÃ TRIỂN KHAI VÀ KẾ HOẠCH MỞ RỘNG (ROADMAP)](#6-nội-dung-đã-triển-khai-và-kế-hoạch-mở-rộng-roadmap)
7. [KẾ HOẠCH KIỂM THỬ VÀ ĐẢM BẢO CHẤT LƯỢNG (QA PLAN)](#7-kế-hoạch-kiểm-thử-và-đảm-bảo-chất-lượng-qa-plan)

---

## 1. TỔNG QUAN ĐỀ TÀI & MỤC TIÊU NGHIÊN CỨU

### 1.1. Bối cảnh & Tính cấp thiết
Chuyên đề **Phân số và các phép tính** trong chương trình Toán lớp 4 và lớp 5 (theo Chương trình GDPT 2018) là bước chuyển trừu tượng quan trọng từ số tự nhiên sang tập số hữu tỉ. Học sinh lứa tuổi 9 - 11 thường mắc các sai lầm tư duy dai dẳng như: cộng cả tử với tử và mẫu với mẫu, nhầm lẫn giữa rút gọn và nhân phân số, quên nghịch đảo phân số khi làm phép chia. Các ứng dụng hiện tại chủ yếu là kho bài tập tĩnh, thiếu khả năng:
- Định lượng chính xác mức độ thành thạo thực tế của học sinh.
- Tự động thích ứng độ khó theo năng lực nhận thức.
- Giải thích nguyên nhân vì sao học sinh chọn sai (Distractor Misconceptions).
- Lặp lại ngắt quãng để củng cố trí nhớ dài hạn (Spaced Repetition).

### 1.2. Mục tiêu đề tài
Xây dựng ứng dụng di động hoàn chỉnh bằng công nghệ **Native Android (Java)** đáp ứng 2 nhóm yêu cầu cốt lõi:
1. **Hỗ trợ học tập:** Bài học ngắn (Micro-lessons 5-10 phút), bài giải mẫu chi tiết từng bước, hệ thống gợi ý phương pháp (Pedagogical Hints), phân tích lỗi sai tức thì.
2. **Cá nhân hóa thích ứng:** Kiểm tra chẩn đoán năng lực thích ứng (Adaptive Diagnostic Test), lộ trình học theo đồ thị tri thức (Knowledge Graph DAG), công thức cập nhật mức độ thành thạo (Mastery Calculator) và hàng đợi ôn tập thông minh (SM-2 Spaced Repetition).

---

## 2. KIẾN TRÚC HỆ THỐNG PHÂN TẦNG (LAYERED ARCHITECTURE)

Hệ thống được thiết kế theo mô hình phân tầng chặt chẽ (Clean Architecture principles), đảm bảo tính độc lập giữa giao diện hiển thị, xử lý nghiệp vụ/thuật toán và cơ chế lưu trữ dữ liệu.

```
+--------------------------------------------------------------------------+
|                        PRESENTATION LAYER (UI)                           |
|  - Activities: LoginActivity, MainActivity, AdaptiveTestActivity,        |
|                LessonDetailActivity                                      |
|  - Fragments:  LearningPathFragment, SpacedReviewFragment,               |
|                DashboardFragment, ProfileFragment                        |
|  - Custom Views / Spans: FractionSpan, MathFormatUtils                   |
|  - Dialogs:    MaterialAlertDialogBuilder (Material 3 - Extra Large 24dp)|
+--------------------------------------------------------------------------+
                                    │
                                    ▼
+--------------------------------------------------------------------------+
|                      BUSINESS & ALGORITHM LAYER                          |
|  - AdaptiveTestEngine: Thuật toán lựa chọn câu hỏi & điều chỉnh độ khó  |
|  - MasteryCalculator:  Tính độ thành thạo α = 0.15 & điều kiện mở DAG   |
|  - SpacedRepetitionSm2: Thuật toán giãn cách ôn tập SuperMemo-2          |
|  - MisconceptionAnalyzer: Ánh xạ và phân tích lỗi sai nhận thức          |
+--------------------------------------------------------------------------+
                                    │
                                    ▼
+--------------------------------------------------------------------------+
|                       DATA & REPOSITORY LAYER                            |
|  - DataRepository: Quản lý Singleton truy xuất dữ liệu                   |
|  - Local Storage:  SharedPreferences + Google Gson Serialization         |
|  - Seed Data:      SampleData (5 Skill nodes DAG, 10 Questions, Unicode) |
|  - Remote Gateway: Supabase Cloud Client (Database & Auth REST API)      |
+--------------------------------------------------------------------------+
```

### Chi tiết các tầng:
1. **Presentation Layer:**
   - Hoàn toàn tuân thủ chuẩn **Material Design 3**: Thẻ bài học bo góc 20dp, hộp thoại 24dp, các lựa chọn trắc nghiệm dạng thẻ đổi màu tương tác (`bg_option_card_selector.xml`).
   - Xử lý **Edge-to-Edge** an toàn (`ViewCompat.setOnApplyWindowInsetsListener`), tự động hạ thanh tiêu đề tránh camera nốt ruồi và status bar trên Android 15/16.
   - Bộ giải mã và hiển thị toán học `FractionSpan` vẽ phân số 2 tầng trực quan.
2. **Business / Algorithm Layer:**
   - Chứa toàn bộ các thuật toán cốt lõi, hoàn toàn độc lập với Android UI Framework, có thể chạy Unit Test độc lập và tái sử dụng.
3. **Data Layer:**
   - Triển khai **Repository Pattern** thông qua `DataRepository`, cung cấp API nhất quán cho toàn bộ tầng UI.

---

## 3. MÔ HÌNH DỮ LIỆU & ĐỒ THỊ TRI THỨC (KNOWLEDGE GRAPH DAG)

### 3.1. Đồ thị tri thức (Knowledge Graph DAG)
Các kỹ năng Toán phân số được liên kết theo đồ thị có hướng không chu trình. Để mở khóa bài học kế tiếp, học sinh phải đạt mức thành thạo tối thiểu $M \ge 0.60$ ($60\%$) ở tất cả các bài học tiên quyết:

```mermaid
graph TD
    S1["1. Khái niệm & Rút gọn phân số (SKILL_01)<br/><i>Mở mặc định</i>"]
    S2["2. Quy đồng mẫu số phân số (SKILL_02)<br/><i>Yêu cầu: SKILL_01 ≥ 60%</i>"]
    S3["3. Phép cộng & trừ phân số (SKILL_03)<br/><i>Yêu cầu: SKILL_02 ≥ 60%</i>"]
    S4["4. Phép nhân & chia phân số (SKILL_04)<br/><i>Yêu cầu: SKILL_02 ≥ 60%</i>"]
    S5["5. Giải toán có lời văn về phân số (SKILL_05)<br/><i>Yêu cầu: SKILL_03 & SKILL_04 ≥ 60%</i>"]

    S1 -->|Hoàn thành ≥ 60%| S2
    S2 -->|Hoàn thành ≥ 60%| S3
    S2 -->|Hoàn thành ≥ 60%| S4
    S3 -->|Cần cả 2 nhánh ≥ 60%| S5
    S4 -->|Cần cả 2 nhánh ≥ 60%| S5
```

### 3.2. Cấu trúc thực thể dữ liệu (Data Entities)

| Model | Thuộc tính chính | Mục đích |
|---|---|---|
| **Skill** | `id`, `title`, `description`, `prerequisiteIds`, `theorySummary`, `exampleProblem`, `exampleSolution`, `orderIndex` | Đại diện cho 1 node tri thức trong đồ thị DAG. |
| **Question** | `id`, `skillId`, `difficulty` ($1 \to 5$), `content`, `options`, `correctOptionId`, `stepByStepSolution`, `hint`, `distractorMisconceptions` | Câu hỏi kiểm tra/luyện tập kèm phân tích lỗi sai và lời giải. |
| **QuestionOption** | `id` (A/B/C/D), `text` | Các đáp án lựa chọn trắc nghiệm. |
| **UserMastery** | `studentId`, `skillId`, `masteryScore` ($[0.0, 1.0]$), `lastReviewedTimestamp` | Điểm thành thạo của học sinh theo từng kỹ năng. |
| **ReviewItem** | `questionId`, `intervalDays`, `repetitionCount`, `easeFactor`, `nextDueDate` | Thông số thuật toán SM-2 của câu hỏi trong hàng đợi ôn tập. |

---

## 4. CHI TIẾT THUẬT TOÁN CÁ NHÂN HÓA & SƯ PHẠM

### 4.1. Thuật toán đo lường mức độ thành thạo (Mastery Calculator)
Mức độ thành thạo $M \in [0.0, 1.0]$ phản ánh xác suất học sinh đã làm chủ kỹ năng.

- **Công thức cập nhật:**
  $$M_{t+1} = M_t + \alpha \times \Delta$$
  - Hệ số tốc độ tiếp thu: $\alpha = 0.15$
  - Khi làm **Đúng**:
    $$\Delta = \frac{Difficulty}{5} \times (1 - M_t) \times H$$
    *Trong đó:* $Difficulty \in \{1, 2, 3, 4, 5\}$. Nếu dùng Gợi ý (Hint), $H = 0.5$; không dùng Hint, $H = 1.0$.
  - Khi làm **Sai**:
    $$\Delta = -\frac{6 - Difficulty}{5} \times M_t$$
    *(Sai câu dễ cấp 1, 2 sẽ bị trừ điểm nặng hơn sai câu khó cấp 4, 5 để phát hiện sớm lỗ hổng nền tảng).*
- Giá trị $M_{t+1}$ luôn được chuẩn hóa trong đoạn $[0.0, 1.0]$.

### 4.2. Động cơ bài test chẩn đoán thích ứng (Adaptive Test Engine)
- Bắt đầu với câu hỏi độ khó trung bình ($Difficulty = 3$).
- Sau mỗi câu trả lời:
  - Nếu **Đúng**: $Difficulty_{next} = \min(5, Difficulty_{current} + 1)$
  - Nếu **Sai**: $Difficulty_{next} = \max(1, Difficulty_{current} - 1)$
- Hàm lựa chọn câu hỏi:
  $$Q^* = \arg\min_{Q \in Available} |Q.difficulty - Difficulty_{next}|$$
- Khi hoàn tất 8 câu, hệ thống tính toán năng lực khởi điểm và mở khóa các bài học tương ứng.

### 4.3. Phân tích lỗi sai nhận thức (Distractor Misconceptions)
Mỗi đáp án sai trong hệ thống không phải là số ngẫu nhiên mà đại diện cho một hiểu lầm toán học phổ biến:
- *Ví dụ:* Tính $\frac{2}{3} + \frac{1}{4}$:
  - Đáp án sai $\frac{3}{7}$: Lỗi cộng trực tiếp cả tử số và mẫu số.
  - Đáp án sai $\frac{3}{12}$: Chỉ cộng tử số nhưng nhân mẫu số.
  - Đáp án sai $\frac{11}{7}$: Quy đồng mẫu số nhưng mẫu số lại đem cộng.
- Hệ thống lập tức hiển thị thông điệp sư phạm giúp học sinh tự sửa sai ngay tại thời điểm vấp ngã.

### 4.4. Thuật toán lặp lại ngắt quãng SuperMemo-2 (SM-2)
Áp dụng cho các câu hỏi học sinh làm sai:
- Khoảng cách lặp lại:
  $$I(1) = 1 \text{ ngày}, \quad I(2) = 6 \text{ ngày}, \quad I(n) = I(n-1) \times EF$$
- Cập nhật hệ số dễ dàng (Ease Factor - $EF$):
  $$EF' = EF + (0.1 - (5 - q) \times (0.08 + (5 - q) \times 0.02))$$
  *(với $EF \ge 1.3$, $q$ là điểm đánh giá mức độ tự tin).*

---

## 5. LUỒNG TRẢI NGHIỆM NGƯỜI DÙNG (USER FLOW)

```mermaid
flowchart TD
    Start([Khởi động Ứng dụng]) --> Login[Màn hình Đăng nhập / Thông tin Học sinh]
    Login --> HasTest{Đã làm bài kiểm tra chẩn đoán?}

    HasTest -- Chưa --> AdaptiveTest[Bài Kiểm Tra Thích Ứng - 8 câu]
    AdaptiveTest --> ShowMisconception[Hiển thị lỗi nhận thức nếu chọn sai]
    ShowMisconception --> FinishTest[Báo cáo chẩn đoán năng lực ban đầu]
    FinishTest --> MainNav[Màn hình Chính - Bottom Navigation]

    HasTest -- Rồi --> MainNav

    MainNav --> Tab1[Tab 1: Lộ Trình Học DAG]
    MainNav --> Tab2[Tab 2: Ôn Tập Ngắt Quãng SM-2]
    MainNav --> Tab3[Tab 3: Bảng Tiến Độ & Năng Lực]
    MainNav --> Tab4[Tab 4: Hồ Sơ Cá Nhân]

    Tab1 --> ClickSkill{Kỹ năng đã mở khóa?}
    ClickSkill -- Chưa --> DialogLock[Hộp thoại yêu cầu hoàn thành bài tiên quyết]
    ClickSkill -- Rồi --> LessonDetail[Chi tiết Bài học]

    LessonDetail --> TabTheory[Tab Lý thuyết ngắn & Ví dụ mẫu]
    LessonDetail --> TabPractice[Tab Luyện tập trắc nghiệm]
    TabPractice --> SubmitAns[Kiểm tra đáp án & Cập nhật Mastery]
    SubmitAns --> UpdateReview[Nếu sai -> Tự động đưa vào Hàng đợi SM-2]

    Tab2 --> ReviewQueue[Luyện lại các câu sai theo chu kỳ SM-2]
    ReviewQueue --> CorrectReview[Làm đúng -> Giải phóng khỏi hàng đợi]
```

---

## 6. NỘI DUNG ĐÃ TRIỂN KHAI VÀ KẾ HOẠCH MỞ RỘNG (ROADMAP)

### 6.1. Các nội dung đã hoàn thành (100% Sẵn sàng)
- [x] **Cấu hình & Tối ưu dự án Native Android Java:** Cấu hình Gradle, SDK 36, Java 17, Google Gson, Material Design 3.
- [x] **Xử lý toàn diện Edge-to-Edge:** Tích hợp `ViewCompat.setOnApplyWindowInsetsListener` chống cấn camera và status bar trên Android 15+.
- [x] **Bộ vẽ phân số chuyên dụng (`FractionSpan` & `MathFormatUtils`):** Chuyển đổi toàn bộ phân số thành dạng hiển thị 2 tầng toán học trực quan trên câu hỏi, đáp án, bài giảng.
- [x] **Giao diện hiện đại Material 3:** Hộp thoại bo góc 24dp, các lựa chọn trắc nghiệm dạng thẻ đổi màu tương tác bo 16dp.
- [x] **Lõi 4 thuật toán cá nhân hóa:** `AdaptiveTestEngine`, `MasteryCalculator`, `SpacedRepetitionSm2`, `MisconceptionAnalyzer`.
- [x] **Màn hình hoàn chỉnh:** `LoginActivity`, `AdaptiveTestActivity`, `MainActivity`, `LessonDetailActivity`, `LearningPathFragment`, `SpacedReviewFragment`, `DashboardFragment`, `ProfileFragment`.
- [x] **Kiểm thử tự động:** Bộ 6 test cases JUnit đạt `BUILD SUCCESSFUL` 100%.

### 6.2. Các nội dung kế hoạch sẽ triển khai tiếp theo

#### Giai đoạn 1: Mở rộng Ngân hàng Đề & Chuyên đề Toán
- Bổ sung thêm 50 câu hỏi trắc nghiệm chất lượng cao cho đầy đủ 5 cấp độ khó từ nhận biết, thông hiểu đến vận dụng cao.
- Thiết kế thêm hình ảnh minh họa trực quan cho phân số (hình tròn chia phần, thanh chữ nhật tô màu) để học sinh trực quan hóa khái niệm.

#### Giai đoạn 2: Tối ưu Hóa Sư Phạm & Trải Nghiệm Học Tập
- Thêm hiệu ứng âm thanh khen ngợi nhẹ nhàng khi học sinh làm đúng (SoundPool không gây giật lag).
- Thiết kế tính năng **Báo cáo học tập gửi Email phụ huynh**: Tổng hợp thời lượng học tập, các kỹ năng yếu đã được củng cố và tiến độ đạt chuẩn GDPT 2018.

#### Giai đoạn 3: Tích hợp Đám Mây Supabase (Cloud Sync)
- Kết nối Supabase Postgres Database lưu trữ bảng điểm và đồng bộ trạng thái học tập giữa nhiều thiết bị.
- Hỗ trợ đăng nhập phụ huynh qua OTP hoặc Email Magic Link an toàn.

---

## 7. KẾ HOẠCH KIỂM THỬ VÀ ĐẢM BẢO CHẤT LƯỢNG (QA PLAN)

### 7.1. Kiểm thử Thuật toán (Unit Testing)
- Kiểm thử tăng/giảm điểm thành thạo của `MasteryCalculator` khi câu hỏi khó/dễ.
- Kiểm thử logic khóa/mở bài học dựa trên mốc thành thạo $60\%$.
- Kiểm thử chu kỳ SM-2 khi học sinh vượt qua hoặc làm hỏng câu ôn tập.
- **Lệnh thực thi:** `.\gradlew.bat testDebugUnitTest`

### 7.2. Kiểm thử Giao diện & Tương thích Thiết bị (UI/UX Compatibility)
- Kiểm thử trên các dòng màn hình khác nhau: màn hình giọt nước, nốt ruồi (Punch-hole), màn hình tỉ lệ 18:9, 19.5:9, 20:9.
- Kiểm thử độ nhạy cảm ứng của các Card lựa chọn đáp án trên thiết bị thật.

### 7.3. Tiêu chí Đánh giá Tốt nghiệp / Báo cáo Học phần
1. Ứng dụng chạy mượt mà, không crash, không trễ hình ảnh khi vẽ phân số.
2. Đáp ứng đầy đủ các tiêu chuẩn sư phạm tiểu học của Bộ Giáo dục và Đào tạo.
3. Mã nguồn chuẩn quy ước Java/Android của Google, cấu trúc rõ ràng, chú thích đầy đủ.
