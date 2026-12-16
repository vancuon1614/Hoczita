-- RPC kiểm tra email đã tồn tại trong auth.users trước khi gọi auth.signUp()
-- Mục đích: ngăn Supabase gửi lại email xác nhận đăng ký cho tài khoản đã tồn tại
-- (bao gồm cả tài khoản đã xác nhận lẫn chưa xác nhận).
-- Hardening theo security-review: SECURITY DEFINER + cố định search_path + validate input + chỉ trả boolean.

CREATE OR REPLACE FUNCTION public.check_email_exists(p_email text)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
DECLARE
  v_email text;
BEGIN
  v_email := lower(trim(coalesce(p_email, '')));

  -- Validate input format & length (RFC 5321 max 254 chars)
  IF v_email = '' OR length(v_email) > 254 OR v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' THEN
    RETURN false;
  END IF;

  RETURN EXISTS (
    SELECT 1
    FROM auth.users
    WHERE lower(email) = v_email
  );
END;
$$;

REVOKE ALL ON FUNCTION public.check_email_exists(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.check_email_exists(text) TO anon, authenticated;
