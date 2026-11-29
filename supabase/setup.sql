-- 단 한 사람을 위한 편지: Supabase 설정
-- 사용법: Supabase 대시보드 > SQL Editor에 이 파일 전체를 붙여 넣고,
--         맨 아래 '관리자 비밀번호' 자리를 바꾼 뒤 Run을 누르세요.
-- 여러 번 실행해도 안전합니다(비밀번호만 새 값으로 바뀜).

create extension if not exists pgcrypto with schema extensions;

-- 포스트잇: 누구나 읽기만 가능, 쓰기는 아래 함수로만
create table if not exists public.notes (
  id uuid primary key default gen_random_uuid(),
  name text not null default '' check (char_length(name) <= 20),
  body text not null check (char_length(body) between 1 and 1000),
  color text not null default 'yellow' check (color in ('yellow', 'pink', 'mint', 'sky', 'lav')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 포스트잇을 쓴 브라우저만 아는 열쇠(해시만 저장). 바깥에서는 읽을 수 없음
create table if not exists public.note_keys (
  note_id uuid primary key references public.notes(id) on delete cascade,
  key_hash text not null unique
);

-- 2페이지 편지 (한 줄만)
create table if not exists public.letter (
  id int primary key default 1 check (id = 1),
  to_name text not null default '' check (char_length(to_name) <= 40),
  body text not null default '' check (char_length(body) <= 20000),
  from_name text not null default '' check (char_length(from_name) <= 40),
  updated_at timestamptz not null default now()
);
insert into public.letter (id) values (1) on conflict (id) do nothing;

-- 관리자 비밀번호(bcrypt 해시). 바깥에서는 읽을 수 없음
create table if not exists public.admin_secret (
  id int primary key default 1 check (id = 1),
  pw_hash text not null
);

alter table public.notes enable row level security;
alter table public.note_keys enable row level security;
alter table public.letter enable row level security;
alter table public.admin_secret enable row level security;

drop policy if exists "notes are public" on public.notes;
create policy "notes are public" on public.notes for select to anon, authenticated using (true);
drop policy if exists "letter is public" on public.letter;
create policy "letter is public" on public.letter for select to anon, authenticated using (true);

revoke all on public.note_keys, public.admin_secret from anon, authenticated;
grant select on public.notes, public.letter to anon, authenticated;
revoke insert, update, delete, truncate on public.notes, public.letter from anon, authenticated;

-- 관리자 비밀번호 확인
create or replace function public.is_admin(p_password text)
returns boolean
language sql stable security definer
set search_path = public, extensions
as $$
  select exists (
    select 1 from admin_secret
    where pw_hash = crypt(coalesce(p_password, ''), pw_hash)
      -- 예시 비밀번호를 바꾸지 않았으면 아무도 관리자가 될 수 없음
      and pw_hash <> crypt('여기에-긴-비밀번호', pw_hash)
  );
$$;

-- 포스트잇 붙이기 / 같은 열쇠면 고치기
create or replace function public.post_note(p_key text, p_name text, p_body text, p_color text)
returns uuid
language plpgsql security definer
set search_path = public, extensions
as $$
declare
  h text;
  nid uuid;
begin
  if p_key is null or char_length(p_key) < 32 or char_length(p_key) > 200 then
    raise exception 'invalid key';
  end if;
  h := encode(digest(p_key, 'sha256'), 'hex');
  select note_id into nid from note_keys where key_hash = h;
  if nid is null then
    if (select count(*) from notes) >= 500 then
      raise exception 'board is full';
    end if;
    insert into notes (name, body, color)
      values (btrim(coalesce(p_name, '')), btrim(p_body), p_color)
      returning id into nid;
    insert into note_keys (note_id, key_hash) values (nid, h);
  else
    update notes
      set name = btrim(coalesce(p_name, '')), body = btrim(p_body), color = p_color, updated_at = now()
      where id = nid;
  end if;
  return nid;
end;
$$;

-- 포스트잇 떼기 (관리자만)
create or replace function public.delete_note(p_password text, p_id uuid)
returns void
language plpgsql security definer
set search_path = public, extensions
as $$
begin
  if not is_admin(p_password) then
    raise exception 'not admin';
  end if;
  delete from notes where id = p_id;
end;
$$;

-- 편지 저장 (관리자만)
create or replace function public.save_letter(p_password text, p_to text, p_body text, p_from text)
returns void
language plpgsql security definer
set search_path = public, extensions
as $$
begin
  if not is_admin(p_password) then
    raise exception 'not admin';
  end if;
  update letter
    set to_name = btrim(coalesce(p_to, '')), body = coalesce(p_body, ''),
        from_name = btrim(coalesce(p_from, '')), updated_at = now()
    where id = 1;
end;
$$;

revoke execute on function public.is_admin(text), public.post_note(text, text, text, text),
  public.delete_note(text, uuid), public.save_letter(text, text, text, text) from public;
grant execute on function public.is_admin(text), public.post_note(text, text, text, text),
  public.delete_note(text, uuid), public.save_letter(text, text, text, text) to anon, authenticated;

-- ▼ 관리자 비밀번호: '여기에-긴-비밀번호' 를 12자 이상 나만 아는 값으로 바꾸고 실행하세요.
insert into public.admin_secret (id, pw_hash)
values (1, extensions.crypt('여기에-긴-비밀번호', extensions.gen_salt('bf', 10)))
on conflict (id) do update set pw_hash = excluded.pw_hash;
