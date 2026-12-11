# Logic Chiếc Cân Toán Học

Tài liệu này ghi lại các quy tắc đã thống nhất cho mini-game Chiếc Cân Toán Học trong HocZiTa.

## 1. Mục tiêu trò chơi

Người chơi nhìn hai bên cân, cộng giá trị các thẻ ở mỗi bên rồi chọn Bên trái, Bên phải hoặc Bằng nhau.

Nội dung và hướng dẫn dùng tiếng Việt. Tên game trên màn hình phải được in đậm.

## 2. Sinh dữ liệu câu hỏi

- Mỗi ván có 10 câu.
- Mỗi bên có ngẫu nhiên từ 1 đến 4 thẻ.
- Giá trị mỗi thẻ là số nguyên từ 1 đến 299.
- Hai bên được sinh độc lập.
- Mỗi bên được sắp theo thứ tự tăng dần hoặc giảm dần.
- Không để thẻ trong cùng một bên xuất hiện theo thứ tự lộn xộn.
- Icon được chọn từ nhóm táo, sách và ngôi sao.
- Một câu có thể dùng cùng một loại icon ở cả hai bên để người chơi tập trung vào giá trị số.

### Quy tắc giá trị theo số lượng thẻ

- Nếu một bên có 1 hoặc 2 thẻ, các giá trị được sinh trong khoảng 1 đến 299.
- Nếu một bên có 3 thẻ, đúng 1 thẻ có giá trị từ 101 đến 199. Các thẻ còn lại nhỏ hơn 100.
- Nếu một bên có 4 thẻ, đúng 2 thẻ có giá trị từ 101 đến 199. Hai thẻ còn lại nhỏ hơn 100.
- Với bên có 4 thẻ, ít nhất một cặp thẻ nhỏ phải có tổng là số tròn chục, ví dụ 37 + 43 = 80.

## 3. Cách tính đáp án

Tính tổng riêng cho từng bên. Nếu tổng trái lớn hơn tổng phải, đáp án là Bên trái. Nếu tổng phải lớn hơn tổng trái, đáp án là Bên phải. Nếu hai tổng bằng nhau, đáp án là Bằng nhau.

Cán cân nghiêng theo tổng giá trị sau khi người chơi chọn. Câu trả lời và phép tính được lưu để hiển thị ở báo cáo cuối ván.

## 4. Tính điểm trong ứng dụng

Chiếc Cân Toán Học dùng nhóm tính điểm trung bình của mini-game dạng 10 câu:

- Đúng mỗi câu được 4 điểm.
- 10 câu có điểm cơ bản tối đa 40 điểm.
- Có thể nhận thêm speed bonus tối đa 8 điểm.
- Speed bonus chỉ được cộng khi đúng ít nhất 6 câu và hoàn thành trong 60 giây.
- Điểm tối đa một ván là 48 điểm.
- Trả lời sai hoặc bỏ qua câu được 0 điểm.
- Mỗi câu chỉ được ghi nhận một lần.

### Mức sao

- 3 sao khi đúng ít nhất 9 câu và thời gian không vượt quá 72 giây.
- 2 sao khi đúng ít nhất 7 câu, hoặc đúng ít nhất 9 câu nhưng vượt thời gian chuẩn.
- 1 sao khi đúng từ 4 đến 6 câu.
- 0 sao khi đúng dưới 4 câu.

Điểm game và sao game được lưu riêng. Điểm không thay thế XP chung của ứng dụng.

## 5. Luồng chơi

1. Mở game, bắt đầu câu 1 và timer đếm xuôi.
2. Hiển thị hai đĩa cân và các thẻ có giá trị.
3. Người chơi chọn trái, phải hoặc bằng nhau.
4. Khóa lựa chọn, tính tổng hai bên và ghi nhận đúng hoặc sai.
5. Hiển thị câu tiếp theo.
6. Sau câu 10, kết thúc ván và hiển thị điểm, sao, thời gian và kết quả từng câu.
7. Nút chơi lại tạo bộ 10 câu mới.

Báo cáo chi tiết đúng hoặc sai được tập trung ở màn hình tổng kết cuối ván.

## 6. Giao diện và giới hạn bố cục

- Giữ khung cân hiện có, không kéo giãn hoặc biến dạng khung.
- Các thẻ được xếp chồng lên nhau 25% chiều cao thẻ.
- Chữ trên thẻ dùng cỡ 16 px ở bản HTML tham chiếu.
- Nhóm thẻ phải giữ vừa đĩa cân với tối đa 4 thẻ mỗi bên.
- Dấu hỏi ở ô hướng dẫn được đổi thành dấu chấm than !. Logic điểm và nội dung hướng dẫn có thể cập nhật sau.
- Icon chỉ minh họa. Giá trị số trên thẻ mới là dữ liệu dùng để tính.

## 7. Timer và kết thúc ván

- Timer đếm xuôi từ câu đầu đến câu cuối.
- Khi người chơi tạm dừng hoặc mở hộp thoại thoát, timer không được tiếp tục tính sai thời gian.
- Nếu không có tương tác trong 10 phút, game tự kết thúc.
- Khi tự kết thúc, các câu chưa làm tính là chưa trả lời và không nhận điểm.
- Speed bonus bằng 0 khi tự kết thúc vì không tương tác.

## 8. Mã nguồn liên quan

- Sinh câu hỏi: lib/features/game/constants/game_content.dart
- Dữ liệu câu hỏi: lib/features/game/models/game_question.dart
- Màn hình chơi và giao diện cân: lib/features/game/views/multiple_choice_game_screen.dart
- Công thức điểm và sao: lib/features/game/utils/game_rating_logic.dart
- Mẫu HTML tham chiếu: docs/chiecantoanhoc.html

## 9. Trạng thái triển khai

Các quy tắc giới hạn số thẻ, giá trị thẻ, thứ tự thẻ, cặp số tròn chục, icon, dấu ! và tên game in đậm đã được ghi nhận để triển khai trong ứng dụng. Cần kiểm tra trực quan trên thiết bị thật sau khi tích hợp hoàn chỉnh.
