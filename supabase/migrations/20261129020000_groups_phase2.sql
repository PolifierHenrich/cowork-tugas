-- =============================================================================
-- Fase 2: Grup, undangan, dan pencocokan kontak.
-- =============================================================================


-- 1) Privasi tabel users ------------------------------------------------------
-- Sebelumnya semua kolom (termasuk email & nomor HP) bisa dibaca pengguna lain.
-- Sekarang pengguna lain hanya bisa melihat id, nama, foto, dan "terakhir dilihat".
-- Profil lengkap milik sendiri dibaca lewat fungsi my_profile().
revoke select, insert, update, delete on public.users from authenticated;
grant select (id, name, avatar_url, last_seen_at) on public.users to authenticated;
grant update (name, avatar_url) on public.users to authenticated;

create function public.my_profile()
returns setof public.users
language sql stable security definer set search_path = public as $$
  select * from users where id = auth.uid();
$$;


-- 2) Warna grup ---------------------------------------------------------------
alter table public.groups
  add column color text not null default 'blue'
  check (color in ('blue', 'sky', 'peach', 'green', 'amber', 'red'));


-- 3) Yang diundang boleh melihat grupnya (nama, warna) sebelum menerima --------
create policy "groups: yang diundang bisa melihat" on public.groups
  for select to authenticated
  using (exists (
    select 1 from public.group_invites i
    where i.group_id = groups.id and i.invitee_id = auth.uid() and i.status = 'pending'
  ));


-- 4) Pencocokan kontak --------------------------------------------------------
-- Aplikasi mengirim daftar hash SHA-256 nomor HP dari kontak (bukan nomor mentah).
-- Fungsi ini mengembalikan pengguna terdaftar yang cocok dan menyimpannya ke contacts.
create function public.match_contacts(hashes text[])
returns table (id uuid, name text, avatar_url text)
language plpgsql security definer set search_path = public as $$
#variable_conflict use_column
begin
  if auth.uid() is null then
    raise exception 'Kamu harus login dulu';
  end if;
  if coalesce(array_length(hashes, 1), 0) > 5000 then
    raise exception 'Terlalu banyak kontak sekaligus';
  end if;

  insert into contacts (owner_id, contact_user_id)
  select auth.uid(), u.id
  from users u
  where u.phone_hash = any (hashes) and u.id <> auth.uid()
  on conflict do nothing;

  return query
  select u.id, u.name, u.avatar_url
  from users u
  where u.phone_hash = any (hashes) and u.id <> auth.uid()
  order by u.name;
end;
$$;


-- 5) Hak akses fungsi baru ----------------------------------------------------
revoke execute on function public.my_profile() from public, anon;
revoke execute on function public.match_contacts(text[]) from public, anon;
grant execute on function public.my_profile() to authenticated;
grant execute on function public.match_contacts(text[]) to authenticated;
