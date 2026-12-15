-- Supabase → SQL Editor → вставити й виконати
create table profiles(id uuid primary key references auth.users on delete cascade, name text not null, created_at timestamptz default now());
create table posts(id bigint generated always as identity primary key, user_id uuid not null default auth.uid() references profiles(id) on delete cascade, title text, caption text, hue int default 230, expires_at timestamptz, created_at timestamptz default now());
create table likes(post_id bigint references posts on delete cascade, user_id uuid default auth.uid() references profiles(id) on delete cascade, primary key(post_id,user_id));
create table messages(id bigint generated always as identity primary key, sender uuid not null default auth.uid() references profiles(id) on delete cascade, receiver uuid not null references profiles(id) on delete cascade, body text not null check (length(body)<=4000), created_at timestamptz default now());
alter table profiles enable row level security; alter table posts enable row level security; alter table likes enable row level security; alter table messages enable row level security;
create policy "p_read" on profiles for select to authenticated using (true);
create policy "p_upd" on profiles for update to authenticated using (id=auth.uid());
create policy "po_read" on posts for select to authenticated using (expires_at is null or expires_at>now());
create policy "po_ins" on posts for insert to authenticated with check (user_id=auth.uid());
create policy "po_del" on posts for delete to authenticated using (user_id=auth.uid());
create policy "l_read" on likes for select to authenticated using (true);
create policy "l_ins" on likes for insert to authenticated with check (user_id=auth.uid());
create policy "l_del" on likes for delete to authenticated using (user_id=auth.uid());
create policy "m_read" on messages for select to authenticated using (sender=auth.uid() or receiver=auth.uid());
create policy "m_ins" on messages for insert to authenticated with check (sender=auth.uid());
create function handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$
begin if coalesce(new.raw_user_meta_data->>'invite','') is distinct from (select code from app_config limit 1) then raise exception 'invalid invite'; end if; insert into profiles(id,name) values (new.id, coalesce(new.raw_user_meta_data->>'name', split_part(new.email,'@',1))); return new; end $$;
create trigger on_signup after insert on auth.users for each row execute function handle_new_user();
alter publication supabase_realtime add table messages;
create table app_config(code text not null);
alter table app_config enable row level security;
create table stories(id bigint generated always as identity primary key, user_id uuid not null default auth.uid() references profiles(id) on delete cascade, text text not null check (length(text)<=80), hue int default 230, created_at timestamptz default now(), expires_at timestamptz default now()+interval '24 hours');
alter table stories enable row level security;
create policy "s_read" on stories for select to authenticated using (expires_at>now());
create policy "s_ins" on stories for insert to authenticated with check (user_id=auth.uid());
create policy "s_del" on stories for delete to authenticated using (user_id=auth.uid());
-- ВАЖЛИВО: придумайте секретний код і виконайте ОКРЕМИМ запитом (без нього ніхто не зареєструється):
-- insert into app_config(code) values ('ВАШ-СЕКРЕТНИЙ-КОД');
