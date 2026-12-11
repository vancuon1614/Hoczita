-- Migration: Giới hạn quota chat AI hằng ngày (30 tin nhắn/ngày/người dùng)

create index if not exists idx_chat_history_profile_created_at
  on public.chat_history (profile_id, created_at);

create or replace function public.request_chat_quota(p_user_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_limit constant integer := 30;
  v_used integer := 0;
  v_remaining integer := 0;
begin
  if p_user_id is null then
    return jsonb_build_object(
      'allowed', false,
      'remaining', 0,
      'limit', v_limit
    );
  end if;

  select count(*)::integer
  into v_used
  from public.chat_history
  where profile_id = p_user_id
    and created_at >= date_trunc('day', now());

  v_remaining := greatest(v_limit - v_used, 0);

  return jsonb_build_object(
    'allowed', v_used < v_limit,
    'remaining', v_remaining,
    'limit', v_limit
  );
end;
$$;

revoke all on function public.request_chat_quota(uuid) from public, anon, authenticated;
grant execute on function public.request_chat_quota(uuid) to service_role;
