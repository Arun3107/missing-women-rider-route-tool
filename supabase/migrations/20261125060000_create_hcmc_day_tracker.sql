-- Keep HCMC day progress isolated from the existing Delhi/Bangalore tracker.
create table if not exists public.hcmc_day_tracker
  (like public.day_tracker including all);

alter table public.hcmc_day_tracker enable row level security;

grant select, insert, update on table public.hcmc_day_tracker
  to anon, authenticated;

do $$
declare
  tracker_sequence text;
begin
  tracker_sequence := pg_get_serial_sequence(
    'public.hcmc_day_tracker',
    'id'
  );

  if tracker_sequence is not null then
    execute format(
      'grant usage, select on sequence %s to anon, authenticated',
      tracker_sequence
    );
  end if;
end
$$;

drop policy if exists "HCMC tracker read access"
  on public.hcmc_day_tracker;
create policy "HCMC tracker read access"
  on public.hcmc_day_tracker
  for select
  to anon, authenticated
  using (true);

drop policy if exists "HCMC tracker insert access"
  on public.hcmc_day_tracker;
create policy "HCMC tracker insert access"
  on public.hcmc_day_tracker
  for insert
  to anon, authenticated
  with check (true);

drop policy if exists "HCMC tracker update access"
  on public.hcmc_day_tracker;
create policy "HCMC tracker update access"
  on public.hcmc_day_tracker
  for update
  to anon, authenticated
  using (true)
  with check (true);
