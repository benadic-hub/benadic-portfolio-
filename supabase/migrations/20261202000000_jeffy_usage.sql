-- Usage counter for the Jeffy AI edge function (daily rate limits).
create table if not exists public.jeffy_usage (
  visitor text not null,
  day date not null,
  hits integer not null default 0,
  primary key (visitor, day)
);

-- Only the edge function (service role) touches this table.
alter table public.jeffy_usage enable row level security;
revoke all on public.jeffy_usage from anon, authenticated;

-- Adds one question for a visitor today and returns their count.
create or replace function public.jeffy_hit(p_visitor text, p_day date)
returns integer
language sql
security definer
set search_path = public
as $$
  insert into public.jeffy_usage (visitor, day, hits)
  values (p_visitor, p_day, 1)
  on conflict (visitor, day) do update set hits = jeffy_usage.hits + 1
  returning hits;
$$;

-- Total questions across the whole site today.
create or replace function public.jeffy_day_total(p_day date)
returns integer
language sql
security definer
set search_path = public
as $$
  select coalesce(sum(hits), 0)::integer from public.jeffy_usage where day = p_day;
$$;

revoke execute on function public.jeffy_hit(text, date) from public, anon, authenticated;
revoke execute on function public.jeffy_day_total(date) from public, anon, authenticated;
