-- T-73: LOCAL migration only. Review and approve before applying to Production.
-- reward_catalog is authoritative online; the bundled Dart catalog is an offline
-- mirror. reward_shop_economy_test checks seed price/quantity/unlock parity.
begin;

create table if not exists public.reward_catalog (
  id text primary key,
  name text not null,
  description text not null,
  kind text not null check (kind in ('hint', 'title')),
  symbol text not null,
  price integer not null check (price > 0),
  quantity integer not null check (quantity > 0),
  minimum_streak integer not null default 0 check (minimum_streak >= 0),
  sort_order integer not null default 0,
  enabled boolean not null default true,
  check (kind <> 'title' or quantity = 1)
);

insert into public.reward_catalog
  (id, name, description, price, quantity, kind, symbol, minimum_streak, sort_order)
values
  ('math_hint', 'Gợi ý giải Toán (x3)', 'Gợi mở từng bước để bạn tự tìm ra lời giải.', 30, 3, 'hint', 'math', 0, 1),
  ('vocabulary_hint', 'Gợi ý từ vựng (x5)', 'Khám phá chữ cái đầu và gợi ý nghĩa của từ.', 45, 5, 'hint', 'vocabulary', 0, 2),
  ('skip_question', 'Lượt bỏ qua câu hỏi (x2)', 'Tiếp tục lượt học khi gặp một câu cần ôn thêm.', 60, 2, 'hint', 'skip', 0, 3),
  ('little_mathematician', 'Nhà Toán Học Nhí', 'Một huy hiệu dành cho niềm yêu thích những con số.', 120, 1, 'title', 'trophy', 0, 4),
  ('word_collector', 'Nhà Sưu Tập Từ Vựng', 'Thêm sắc màu ngôn ngữ bên cạnh tên của bạn.', 150, 1, 'title', 'collection', 0, 5),
  ('streak_warrior', 'Chiến Binh Chuỗi Ngày', 'Mang tinh thần học tập bền bỉ vào hồ sơ của bạn.', 200, 1, 'title', 'streak', 7, 6),
  ('number_wizard', 'Phù Thủy Con Số', 'Một chút phép màu cho hành trình khám phá Toán học.', 180, 1, 'title', 'math', 0, 7),
  ('alphabet_friend', 'Người Bạn Chữ Cái', 'Người bạn nhỏ trên hành trình làm quen Tiếng Anh.', 100, 1, 'title', 'alphabet', 0, 8),
  ('diligent_star', 'Ngôi Sao Chăm Chỉ', 'Một ngôi sao nhỏ làm sáng hồ sơ học tập của bạn.', 160, 1, 'title', 'star', 0, 9)
on conflict (id) do nothing;

alter table public.profiles
  add column if not exists reward_points integer not null default 0
    check (reward_points >= 0),
  add column if not exists active_title_id text references public.reward_catalog(id);

create table if not exists public.user_reward_inventory (
  user_id uuid not null references public.profiles(id) on delete cascade,
  offer_id text not null references public.reward_catalog(id),
  quantity integer not null check (quantity > 0),
  acquired_at timestamptz not null default now(),
  primary key (user_id, offer_id)
);
create table if not exists public.reward_ledger (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  idempotency_key text not null check (length(idempotency_key) between 1 and 200),
  source text not null check (source in ('mini_game', 'ocr_document', 'ocr_cards',
    'daily_goal', 'checkin', 'streak_milestone', 'redemption')),
  delta integer not null,
  balance_after integer not null check (balance_after >= 0),
  offer_id text references public.reward_catalog(id),
  reward_day date not null default ((now() at time zone 'Asia/Ho_Chi_Minh')::date),
  created_at timestamptz not null default now(),
  unique (user_id, idempotency_key),
  check ((source = 'redemption' and delta < 0 and offer_id is not null)
      or (source <> 'redemption' and delta >= 0 and offer_id is null))
);
create index if not exists reward_ledger_daily_budget
  on public.reward_ledger(user_id, reward_day, source);

alter table public.reward_catalog enable row level security;
alter table public.user_reward_inventory enable row level security;
alter table public.reward_ledger enable row level security;
revoke all on public.reward_catalog, public.user_reward_inventory,
  public.reward_ledger from public, anon, authenticated;
grant select on public.reward_catalog, public.user_reward_inventory,
  public.reward_ledger to authenticated;
grant all on public.reward_catalog, public.user_reward_inventory,
  public.reward_ledger to service_role;
grant usage, select on sequence public.reward_ledger_id_seq to service_role;
create policy reward_catalog_read on public.reward_catalog for select
  to authenticated using (enabled);
create policy reward_inventory_owner on public.user_reward_inventory for select
  to authenticated using (user_id = (select auth.uid()));
create policy reward_ledger_owner on public.reward_ledger for select
  to authenticated using (user_id = (select auth.uid()));

-- Existing profile UPDATE policies allow owners to edit personal details. This
-- invoker trigger protects only the two privileged wallet columns, preserving
-- those policies for all unrelated profile fields. Never use a client-set GUC
-- as an authorization bypass. Definer RPCs run as the trusted migration owner.
create or replace function public.protect_reward_profile_columns()
returns trigger language plpgsql set search_path = '' as $$
begin
  if current_user not in ('postgres', 'supabase_admin', 'service_role') then
    if tg_op = 'INSERT' then
      if new.reward_points <> 0 or new.active_title_id is not null then
        raise exception 'Wallet columns are server managed' using errcode = '42501';
      end if;
    elsif new.reward_points is distinct from old.reward_points
        or new.active_title_id is distinct from old.active_title_id then
      raise exception 'Wallet columns are server managed' using errcode = '42501';
    end if;
  end if;
  return new;
end;
$$;
create trigger protect_reward_profile_columns
  before insert or update on public.profiles
  for each row execute function public.protect_reward_profile_columns();

create or replace function public.reward_shop_streak(p_user_id uuid)
returns integer language plpgsql stable security definer set search_path = '' as $$
declare
  v_day date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
  v_streak integer := 0;
begin
  if not exists (select 1 from public.daily_checkins
    where profile_id = p_user_id and checkin_date = v_day) then
    v_day := v_day - 1;
  end if;
  while exists (select 1 from public.daily_checkins
    where profile_id = p_user_id and checkin_date = v_day) loop
    v_streak := v_streak + 1;
    v_day := v_day - 1;
  end loop;
  return v_streak;
end;
$$;

create or replace function public.reward_shop_snapshot(p_user_id uuid)
returns jsonb language sql volatile security definer set search_path = '' as $$
  select jsonb_build_object(
    'user_id', p.id, 'balance', p.reward_points,
    'active_title_id', p.active_title_id,
    'streak', public.reward_shop_streak(p.id),
    'inventory', coalesce((select jsonb_object_agg(i.offer_id, i.quantity)
      from public.user_reward_inventory i where i.user_id = p.id), '{}'::jsonb),
    'offers', coalesce((select jsonb_agg(to_jsonb(c) order by c.sort_order)
      from public.reward_catalog c where c.enabled), '[]'::jsonb))
  from public.profiles p where p.id = p_user_id;
$$;
revoke all on function public.reward_shop_streak(uuid),
  public.reward_shop_snapshot(uuid) from public, anon, authenticated;

-- TRUSTED SERVER ONLY. Future faucet hooks must validate the learning event
-- before invoking this RPC. No amount argument and no client self-grant API.
create or replace function public.grant_reward_points(
  p_user_id uuid, p_source text, p_event_id text, p_stars integer default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_day date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
  v_key text;
  v_balance integer;
  v_points integer;
  v_cap integer;
  v_used integer;
  v_streak integer;
  v_existing public.reward_ledger%rowtype;
begin
  if coalesce(auth.role(), '') <> 'service_role' then
    raise exception 'Trusted backend required' using errcode = '42501';
  end if;
  if p_source is null or p_source not in ('mini_game', 'ocr_document', 'ocr_cards',
      'daily_goal', 'checkin', 'streak_milestone')
      or p_event_id is null or length(trim(p_event_id)) not between 1 and 128 then
    raise exception 'Invalid reward event' using errcode = '22023';
  end if;
  select reward_points into v_balance from public.profiles
    where id = p_user_id for update;
  if not found then raise exception 'Unknown wallet' using errcode = '22023'; end if;
  v_key := p_source || ':' || case when p_source in
    ('daily_goal', 'checkin', 'streak_milestone') then v_day::text else p_event_id end;
  select * into v_existing from public.reward_ledger
    where user_id = p_user_id and idempotency_key = v_key;
  if found then
    return jsonb_build_object('status', 'duplicate', 'awarded_points', 0,
      'state', public.reward_shop_snapshot(p_user_id));
  end if;
  if p_source = 'mini_game' then
    if p_stars is null or p_stars not between 1 and 3 then
      raise exception 'Invalid stars' using errcode = '22023';
    end if;
    v_points := p_stars; v_cap := 15;
  elsif p_source in ('ocr_document', 'ocr_cards') then
    v_points := case p_source when 'ocr_document' then 3 else 2 end; v_cap := 10;
  elsif p_source = 'daily_goal' then v_points := 5; v_cap := 5;
  elsif p_source = 'checkin' then v_points := 2; v_cap := 2;
  else v_points := 5; v_cap := 5;
  end if;
  v_streak := public.reward_shop_streak(p_user_id);
  if p_source in ('checkin', 'streak_milestone') and
    (not exists (select 1 from public.daily_checkins where profile_id = p_user_id
      and checkin_date = v_day) or (p_source = 'streak_milestone'
      and (v_streak < 7 or v_streak % 7 <> 0))) then
    return jsonb_build_object('status', 'locked', 'awarded_points', 0,
      'state', public.reward_shop_snapshot(p_user_id));
  end if;
  select coalesce(sum(l.delta), 0)::integer into v_used from public.reward_ledger l
    where l.user_id = p_user_id and l.reward_day = v_day and l.delta > 0
    and case when p_source in ('ocr_document', 'ocr_cards')
      then l.source in ('ocr_document', 'ocr_cards') else l.source = p_source end;
  v_points := least(v_points, greatest(0, v_cap - v_used));
  v_balance := v_balance + v_points;
  update public.profiles set reward_points = v_balance where id = p_user_id;
  insert into public.reward_ledger(user_id, idempotency_key, source, delta, balance_after)
    values (p_user_id, v_key, p_source, v_points, v_balance);
  -- The milestone has a separate unique ledger key, shared with explicit calls.
  if p_source = 'checkin' and v_streak >= 7 and v_streak % 7 = 0 then
    if not exists (select 1 from public.reward_ledger where user_id = p_user_id
      and idempotency_key = 'streak_milestone:' || v_day::text) then
      v_balance := v_balance + 5;
      update public.profiles set reward_points = v_balance where id = p_user_id;
      insert into public.reward_ledger(user_id, idempotency_key, source, delta, balance_after)
        values (p_user_id, 'streak_milestone:' || v_day::text,
          'streak_milestone', 5, v_balance);
      v_points := v_points + 5;
    end if;
  end if;
  return jsonb_build_object('status', case when v_points = 0 then 'dailyCap' else 'success' end,
    'awarded_points', v_points, 'state', public.reward_shop_snapshot(p_user_id));
end;
$$;
revoke all on function public.grant_reward_points(uuid, text, text, integer)
  from public, anon, authenticated;
grant execute on function public.grant_reward_points(uuid, text, text, integer)
  to service_role;

create or replace function public.redeem_reward_offer(p_offer_id text, p_idempotency_key text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_user uuid := auth.uid();
  v_balance integer;
  v_offer public.reward_catalog%rowtype;
  v_existing public.reward_ledger%rowtype;
  v_status text := 'success';
begin
  if v_user is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  if p_idempotency_key is null or length(trim(p_idempotency_key)) not between 1 and 200 then
    raise exception 'Invalid transaction key' using errcode = '22023';
  end if;
  select reward_points into v_balance from public.profiles where id = v_user for update;
  if not found then raise exception 'Unknown wallet' using errcode = '22023'; end if;
  select * into v_existing from public.reward_ledger
    where user_id = v_user and idempotency_key = p_idempotency_key;
  if found then
    if v_existing.source <> 'redemption' or v_existing.offer_id is distinct from p_offer_id then
      raise exception 'Transaction key conflict' using errcode = '22023';
    end if;
    return jsonb_build_object('status', 'duplicate', 'state', public.reward_shop_snapshot(v_user));
  end if;
  select * into v_offer from public.reward_catalog where id = p_offer_id and enabled for share;
  if not found then v_status := 'invalidOffer';
  elsif v_offer.kind = 'title' and exists (select 1 from public.user_reward_inventory
      where user_id = v_user and offer_id = p_offer_id) then v_status := 'alreadyOwned';
  elsif public.reward_shop_streak(v_user) < v_offer.minimum_streak then v_status := 'locked';
  elsif v_balance < v_offer.price then v_status := 'insufficientPoints';
  else
    v_balance := v_balance - v_offer.price;
    insert into public.user_reward_inventory(user_id, offer_id, quantity)
      values (v_user, p_offer_id, v_offer.quantity)
      on conflict (user_id, offer_id) do update
        set quantity = public.user_reward_inventory.quantity + excluded.quantity;
    update public.profiles set reward_points = v_balance,
      active_title_id = case when v_offer.kind = 'title' then p_offer_id else active_title_id end
      where id = v_user;
    insert into public.reward_ledger(user_id, idempotency_key, source, delta, balance_after, offer_id)
      values (v_user, p_idempotency_key, 'redemption', -v_offer.price, v_balance, p_offer_id);
  end if;
  return jsonb_build_object('status', v_status, 'state', public.reward_shop_snapshot(v_user));
end;
$$;

create or replace function public.equip_reward_title(p_offer_id text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_user uuid := auth.uid(); v_status text := 'success';
begin
  if v_user is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  perform 1 from public.profiles where id = v_user for update;
  if not found then raise exception 'Unknown wallet' using errcode = '22023'; end if;
  if not exists (select 1 from public.user_reward_inventory i
      join public.reward_catalog c on c.id = i.offer_id
      where i.user_id = v_user and i.offer_id = p_offer_id and c.kind = 'title' and i.quantity > 0) then
    v_status := 'notOwned';
  else
    -- Owned titles remain usable even after a broken streak; no loss pressure.
    update public.profiles set active_title_id = p_offer_id where id = v_user;
  end if;
  return jsonb_build_object('status', v_status, 'state', public.reward_shop_snapshot(v_user));
end;
$$;
revoke all on function public.redeem_reward_offer(text, text),
  public.equip_reward_title(text) from public, anon;
grant execute on function public.redeem_reward_offer(text, text),
  public.equip_reward_title(text) to authenticated;
commit;
