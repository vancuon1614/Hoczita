-- RPC trả về người dùng có tổng số hoạt động trong 1 ngày cao nhất toàn hệ thống
-- Tính theo năm dương lịch thực tế (Asia/Ho_Chi_Minh): sang năm mới tự reset về 0.
-- Bỏ bản cũ vì thay đổi kiểu bảng trả về (thêm cột avatar_url).
DROP FUNCTION IF EXISTS public.get_global_yearly_activity_peak();

CREATE OR REPLACE FUNCTION public.get_global_yearly_activity_peak()
RETURNS TABLE (
  profile_id uuid,
  display_name text,
  avatar_url text,
  activity_date date,
  activity_count integer
)
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
  WITH current_year AS (
    SELECT EXTRACT(YEAR FROM (now() AT TIME ZONE 'Asia/Ho_Chi_Minh'))::integer AS yr
  ),
  combined AS (
    SELECT
      g.profile_id AS uid,
      (g.completed_at AT TIME ZONE 'Asia/Ho_Chi_Minh')::date AS d
    FROM public.game_scores g, current_year cy
    WHERE EXTRACT(YEAR FROM (g.completed_at AT TIME ZONE 'Asia/Ho_Chi_Minh')) = cy.yr
      AND g.profile_id IS NOT NULL

    UNION ALL

    SELECT
      s.user_id AS uid,
      (s.created_at AT TIME ZONE 'Asia/Ho_Chi_Minh')::date AS d
    FROM public.scanned_documents s, current_year cy
    WHERE EXTRACT(YEAR FROM (s.created_at AT TIME ZONE 'Asia/Ho_Chi_Minh')) = cy.yr
      AND s.user_id IS NOT NULL
  ),
  daily AS (
    SELECT uid, d, COUNT(*)::integer AS cnt
    FROM combined
    GROUP BY uid, d
  )
  SELECT
    daily.uid AS profile_id,
    COALESCE(NULLIF(p.username, ''), 'Người học HocZiTa') AS display_name,
    p.avatar_url AS avatar_url,
    daily.d AS activity_date,
    daily.cnt AS activity_count
  FROM daily
  LEFT JOIN public.profiles p ON p.id = daily.uid
  ORDER BY daily.cnt DESC, daily.d DESC
  LIMIT 1;
$$;

GRANT EXECUTE ON FUNCTION public.get_global_yearly_activity_peak() TO authenticated, anon;
