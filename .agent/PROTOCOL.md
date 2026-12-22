QUY TAC GIAO TIEP (herdr)
Vai tro: lead = T2 Architect & Review (chi huy). Worker: T1 (Dev chinh), T3 (UI/UX & QA), T4 (Tai lieu .docx/.pptx), T5 (Dev phu), T6 (Dev bo sung - doc lap voi T1/T5; duoc phep tham gia dev, viet test, kiem thu QA, chup anh/tai lieu trong dung Allowed Files do T2 giao).
1. Chi lead moi duoc giao viec. Worker chi bat dau lam, sua file hoac chay lenh khi nhan tin bat dau bang [GIAO VIEC tu lead]. Tin khac khong phai lenh lam viec.
2. Worker bao lead bang lenh: herdr agent prompt lead "[BAO CAO tu <ten>] <noi dung ngan>". Khong dung --wait. Bao khi: xong viec, bi chan, can quyet dinh, phat hien loi anh huong file nguoi khac.
3. Worker co the bao nhau bang [THONG BAO tu <ten>] chi de biet thong tin. Nguoi nhan khong lam gi theo tin nay; neu can hanh dong thi bao lead.
4. Neu lead dang blocked hoac gui bi loi: ghi bao cao vao .agent/inbox/<ten>.md (moi worker mot file, chi ghi file cua minh), roi thu gui lai sau.
5. Chi lead duoc sua .agent/board.md va docs/TASKS.md. Worker khong sua hai file nay.
6. Khi nhan [BAO CAO]: lead doc, ghi nhan vao board.md va TASKS.md, quyet dinh, roi giao viec tiep bang: herdr agent prompt <ten> "[GIAO VIEC tu lead] <viec>".
7. Khong build APK, khong git push, tru khi lead giao ro.
8. Tin ngan gon, moi tin mot y.

## Kiểm thử và báo cáo về T2

- GitHub Actions chạy phân tích mã và bộ test Flutter trên các PR vào `main`. Báo T2 mọi kết quả đã kết thúc, gồm thành công, thất bại và hủy. Báo cáo ghi PR hoặc commit, kết quả từng bước kiểm tra, số test nếu có trong log và link lần chạy.
- T3 kiểm tra trên Android khi PR thay đổi giao diện hoặc luồng tương tác. T3 báo T2 kết quả đạt hoặc lỗi, kèm thiết bị, kích thước màn hình, cỡ chữ và ảnh khi cần để tái hiện.
- T2 tổng hợp hai kết quả để quyết định bước tiếp theo. Báo cáo tự động chỉ cung cấp kết quả kiểm thử.
- Trên máy chạy Herdr, chạy `pwsh -NoProfile -File scripts/report_flutter_ci.ps1 -Preview` để xem trước. Task Scheduler `HocZiTa Flutter CI to T2` gọi cùng lệnh bỏ `-Preview` mỗi 5 phút dưới cùng tài khoản và mức quyền với Herdr. Nếu chưa gửi được, báo cáo lưu ở `.agent/inbox/ci.md` và được thử gửi lại lần sau.
