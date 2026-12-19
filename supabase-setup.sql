-- شغّله مرة واحدة في Supabase: SQL Editor -> New query -> Run
create table if not exists records(
  ws   text   not null,            -- كود المجموعة (سري)
  id   text   not null,
  u    bigint not null,            -- وقت آخر تعديل (من الجهاز)
  srv  bigint not null default 0,  -- وقت وصوله للسيرفر (للمزامنة)
  data jsonb  not null,
  primary key (ws, id)
);
create index if not exists records_ws_srv on records (ws, srv);

create or replace function set_srv() returns trigger language plpgsql as $$
begin new.srv := (extract(epoch from clock_timestamp())*1000000)::bigint; return new; end $$;
drop trigger if exists t_srv on records;
create trigger t_srv before insert or update on records for each row execute function set_srv();

-- كل جهاز يشوف ويكتب صفوف كود المجموعة بتاعه بس
alter table records enable row level security;
drop policy if exists ws_access on records;
create policy ws_access on records for all to anon
  using      (ws = coalesce(current_setting('request.headers', true)::json->>'x-ws',''))
  with check (ws = coalesce(current_setting('request.headers', true)::json->>'x-ws',''));
