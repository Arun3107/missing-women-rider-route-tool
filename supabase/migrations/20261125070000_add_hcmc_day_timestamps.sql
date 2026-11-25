alter table public.hcmc_day_tracker
  add column if not exists started_at timestamptz,
  add column if not exists ended_at timestamptz,
  add column if not exists start_recorded_at timestamptz,
  add column if not exists end_recorded_at timestamptz,
  add column if not exists start_override_updated_at timestamptz,
  add column if not exists end_override_updated_at timestamptz;

create or replace function public.start_hcmc_day(
  p_day integer,
  p_occurred_at timestamptz default now()
)
returns public.hcmc_day_tracker
language plpgsql
security definer
set search_path = ''
as $$
declare
  tracked_day public.hcmc_day_tracker;
begin
  if p_day < 1 or p_day > 12 then
    raise exception 'HCMC day must be between 1 and 12';
  end if;

  insert into public.hcmc_day_tracker (
    day,
    started_at,
    start_recorded_at
  )
  values (
    p_day,
    p_occurred_at,
    now()
  )
  on conflict (day) do update
  set
    started_at = coalesce(
      hcmc_day_tracker.started_at,
      excluded.started_at
    ),
    start_recorded_at = case
      when hcmc_day_tracker.started_at is null
        then excluded.start_recorded_at
      else hcmc_day_tracker.start_recorded_at
    end
  returning * into tracked_day;

  return tracked_day;
end;
$$;

create or replace function public.end_hcmc_day(
  p_day integer,
  p_occurred_at timestamptz default now()
)
returns public.hcmc_day_tracker
language plpgsql
security definer
set search_path = ''
as $$
declare
  tracked_day public.hcmc_day_tracker;
begin
  if p_day < 1 or p_day > 12 then
    raise exception 'HCMC day must be between 1 and 12';
  end if;

  select *
  into tracked_day
  from public.hcmc_day_tracker
  where day = p_day
  for update;

  if tracked_day.started_at is null then
    raise exception 'Start Day % before recording its end time', p_day;
  end if;

  if p_occurred_at < tracked_day.started_at then
    raise exception 'End time cannot be earlier than start time';
  end if;

  update public.hcmc_day_tracker
  set
    ended_at = coalesce(ended_at, p_occurred_at),
    end_recorded_at = case
      when ended_at is null then now()
      else end_recorded_at
    end
  where day = p_day
  returning * into tracked_day;

  return tracked_day;
end;
$$;

revoke all on function public.start_hcmc_day(integer, timestamptz)
  from public;
revoke all on function public.end_hcmc_day(integer, timestamptz)
  from public;

grant execute on function public.start_hcmc_day(integer, timestamptz)
  to anon, authenticated;
grant execute on function public.end_hcmc_day(integer, timestamptz)
  to anon, authenticated;
