# Báo cáo từ dev2 (2026-12-16)

- **Đã fix luồng đăng ký trùng email vẫn gửi email xác nhận:**
  1. Tạo và đã push migration `supabase/migrations/20261216_check_email_exists_rpc.sql` (`check_email_exists`, `SECURITY DEFINER`, `SET search_path = public, auth`, validate email, chỉ trả `boolean`).
  2. Cập nhật `lib/core/services/supabase_service.dart`: gọi RPC `check_email_exists` trước `client.auth.signUp()` + fallback kiểm tra `isDuplicateSignUpUser(response.user)` (`identities == []`).
  3. Thêm `test/signup_duplicate_email_test.dart`: `dart analyze` 0 issues, `flutter test --no-pub test/signup_duplicate_email_test.dart` 2/2 pass.
- **Đề xuất:** `lead` (T2) giao `uiux` (T3) kiểm thử lại luồng signup (email đã confirm, email chưa confirm, email mới).
