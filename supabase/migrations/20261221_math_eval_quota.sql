-- Local only. Apply with approval before deploying math-evaluate.
-- No prompts or student work stored; ten attempts per UTC day/user.
create table if not exists public.math_eval_daily_usage (
  user_id uuid not null references auth.users(id) on delete cascade,
  usage_date date not null,
  request_count integer not null check (request_count between 1 and 10),
  primary key (user_id, usage_date)
);
alter table public.math_eval_daily_usage enable row level security;
revoke all on public.math_eval_daily_usage from public, anon, authenticated;

create or replace function public.request_math_eval_quota(p_user_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  accepted integer;
begin
  if p_user_id is null then return jsonb_build_object('allowed', false); end if;
  insert into public.math_eval_daily_usage(user_id, usage_date, request_count)
  values (p_user_id, (now() at time zone 'utc')::date, 1)
  on conflict (user_id, usage_date) do update
  set request_count = math_eval_daily_usage.request_count + 1
  where math_eval_daily_usage.request_count < 10
  returning request_count into accepted;
  return jsonb_build_object('allowed', accepted is not null);
end;
$$;
revoke all on function public.request_math_eval_quota(uuid) from public, anon, authenticated;
grant execute on function public.request_math_eval_quota(uuid) to service_role;
