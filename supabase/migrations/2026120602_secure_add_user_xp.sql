-- Migration: Bảo mật RPC add_user_xp — kiểm tra auth.uid(), chặn phiên rỗng, giới hạn quyền thực thi

CREATE OR REPLACE FUNCTION public.add_user_xp(p_user_id uuid, p_amount integer)
RETURNS TABLE(xp integer, level integer)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_new_xp integer;
  v_new_level integer;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  IF p_user_id IS NULL OR p_user_id <> v_uid THEN
    RAISE EXCEPTION 'Cannot modify XP for another user' USING ERRCODE = '42501';
  END IF;

  IF p_amount IS NULL OR p_amount <= 0 THEN
    SELECT p.xp, p.level INTO v_new_xp, v_new_level
    FROM public.profiles p
    WHERE p.id = v_uid;
    RETURN QUERY SELECT COALESCE(v_new_xp, 0), COALESCE(v_new_level, 1);
    RETURN;
  END IF;

  UPDATE public.profiles
  SET
    xp = COALESCE(public.profiles.xp, 0) + p_amount,
    level = FLOOR((COALESCE(public.profiles.xp, 0) + p_amount) / 100.0)::integer + 1
  WHERE id = v_uid
  RETURNING public.profiles.xp, public.profiles.level INTO v_new_xp, v_new_level;

  RETURN QUERY SELECT COALESCE(v_new_xp, 0), COALESCE(v_new_level, 1);
END;
$$;

REVOKE ALL ON FUNCTION public.add_user_xp(uuid, integer) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.add_user_xp(uuid, integer) TO authenticated;
