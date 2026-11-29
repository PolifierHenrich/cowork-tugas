-- =============================================================================
-- Aturan: setiap grup punya TEPAT SATU ketua.
-- Dijaga di level database supaya tidak mungkin terjadi 2 ketua atau 0 ketua,
-- apa pun yang dilakukan aplikasi.
-- =============================================================================


-- 1) Paling banyak satu ketua per grup.
create unique index group_members_one_leader
  on public.group_members (group_id)
  where role = 'ketua';


-- 2) Peran tidak boleh diubah langsung dari aplikasi; harus lewat transfer_leadership().
drop policy "group_members: ketua mengubah peran" on public.group_members;
revoke update on public.group_members from authenticated;


-- 3) Serah jabatan ketua dalam SATU langkah (atomik: berhasil semua atau batal semua).
create function public.transfer_leadership(gid uuid, new_leader uuid)
returns void
language plpgsql security definer set search_path = public as $$
begin
  if not exists (
    select 1 from group_members where group_id = gid and user_id = auth.uid() and role = 'ketua'
  ) then
    raise exception 'Hanya ketua yang bisa menyerahkan jabatan ketua';
  end if;
  if new_leader = auth.uid() then
    raise exception 'Kamu sudah menjadi ketua';
  end if;
  if not exists (select 1 from group_members where group_id = gid and user_id = new_leader) then
    raise exception 'Pengguna ini bukan anggota grup';
  end if;

  -- Turunkan dulu ketua lama, baru naikkan ketua baru (supaya indeks unik tidak bentrok).
  update group_members set role = 'anggota' where group_id = gid and user_id = auth.uid();
  update group_members set role = 'ketua'   where group_id = gid and user_id = new_leader;
end;
$$;

revoke execute on function public.transfer_leadership(uuid, uuid) from public, anon;
grant execute on function public.transfer_leadership(uuid, uuid) to authenticated;


-- 4) Ketua tidak bisa keluar / dikeluarkan selama masih ada anggota lain.
--    (Boleh kalau grupnya sedang dihapus, atau akun ketua sedang dihapus.)
create function public.guard_leader_leaving()
returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if old.role = 'ketua'
     and exists (select 1 from groups where id = old.group_id)
     and exists (select 1 from users where id = old.user_id)
     and exists (select 1 from group_members where group_id = old.group_id and user_id <> old.user_id)
  then
    raise exception 'Tunjuk ketua baru dulu sebelum keluar dari grup';
  end if;
  return old;
end;
$$;

create trigger before_group_member_removed
  before delete on public.group_members
  for each row execute function public.guard_leader_leaving();

revoke execute on function public.guard_leader_leaving() from public, anon, authenticated;
