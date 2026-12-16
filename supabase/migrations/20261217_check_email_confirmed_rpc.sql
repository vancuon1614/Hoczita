-- RPC kiểm tra email đã được xác nhận (email_confirmed_at IS NOT NULL) trong auth.users
-- Phục vụ màn hình Đăng ký tự động chuyển sang màn hình Đăng nhập ngay khi người dùng
-- bấm liên kết xác nhận trong email Supabase.
-- Hardening theo security-review: SECURITY DEFINER + cố định search_path + validate input + chỉ trả boolean.

CREATE OR REPLACE FUNCTION public.check_email_confirmed(p_email text)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
DECLARE
  v_email text;
BEGIN
  v_email := lower(trim(coalesce(p_email, '')));

  IF v_email = '' OR length(v_email) > 254 OR v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' THEN
    RETURN false;
  END IF;

  RETURN EXISTS (
    SELECT 1
    FROM auth.users
    WHERE lower(email) = v_email
      AND email_confirmed_at IS NOT NULL
  );
END;
$$;

REVOKE ALL ON FUNCTION public.check_email_confirmed(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.check_email_confirmed(text) TO anon, authenticated;
