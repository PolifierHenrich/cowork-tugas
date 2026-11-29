-- =============================================================================
-- Fase 3: Tugas (forum), bagian tugas, Oke / Perlu revisi, tugas selesai.
-- Aksi penting dibuat sebagai fungsi supaya aturannya dijaga di database
-- dan setiap aksi berjalan atomik (berhasil semua atau batal semua).
-- =============================================================================


-- 1) Membuat tugas beserta bagian-bagiannya sekaligus.
--    p_parts: [{"title": "Bab 1", "assignee_id": "<uuid atau null>"}, ...]
create function public.create_task(
  gid uuid,
  p_title text,
  p_description text,
  p_deadline timestamptz,
  p_parts jsonb
)
returns uuid
language plpgsql security definer set search_path = public as $$
declare
  tid uuid;
  part jsonb;
  pos int := 0;
  assignee uuid;
begin
  if not is_group_member(gid) then
    raise exception 'Kamu bukan anggota grup ini';
  end if;
  if length(trim(coalesce(p_title, ''))) = 0 then
    raise exception 'Judul tugas wajib diisi';
  end if;

  insert into tasks (group_id, created_by, title, description, deadline)
  values (gid, auth.uid(), trim(p_title), nullif(trim(coalesce(p_description, '')), ''), p_deadline)
  returning id into tid;

  for part in select * from jsonb_array_elements(coalesce(p_parts, '[]'::jsonb)) loop
    continue when length(trim(coalesce(part ->> 'title', ''))) = 0;
    assignee := nullif(part ->> 'assignee_id', '')::uuid;
    if assignee is not null and not exists (
      select 1 from group_members where group_id = gid and user_id = assignee
    ) then
      raise exception 'Penanggung jawab bagian harus anggota grup';
    end if;
    insert into task_parts (task_id, title, position, assignee_id)
    values (tid, trim(part ->> 'title'), pos, assignee);
    pos := pos + 1;
  end loop;

  return tid;
end;
$$;


-- 2) "Tandai selesai" — siapa pun di grup boleh, dan tercatat siapa yang menekan.
create function public.complete_part(pid uuid)
returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_group_member(group_id_of_part(pid)) then
    raise exception 'Kamu bukan anggota grup ini';
  end if;
  update task_parts
  set status = 'selesai', completed_by = auth.uid(), completed_at = now()
  where id = pid;
end;
$$;


-- 3) Tanggapan atas bagian yang sudah selesai: Oke, atau Perlu revisi (catatan wajib).
--    Yang menandai selesai tidak boleh menilai pekerjaannya sendiri.
create function public.review_part(pid uuid, approve boolean, p_note text)
returns void
language plpgsql security definer set search_path = public as $$
declare
  p task_parts%rowtype;
begin
  select * into p from task_parts where id = pid;
  if not found then
    raise exception 'Bagian tugas tidak ditemukan';
  end if;
  if not is_group_member(group_id_of_part(pid)) then
    raise exception 'Kamu bukan anggota grup ini';
  end if;
  if p.status <> 'selesai' then
    raise exception 'Bagian ini belum ditandai selesai';
  end if;
  if p.completed_by = auth.uid() then
    raise exception 'Kamu tidak bisa menilai pekerjaanmu sendiri';
  end if;
  if not approve and length(trim(coalesce(p_note, ''))) = 0 then
    raise exception 'Catatan revisi wajib diisi';
  end if;

  insert into part_feedback (part_id, user_id, type, note)
  values (pid, auth.uid(), case when approve then 'oke' else 'revisi' end, nullif(trim(coalesce(p_note, '')), ''));

  if not approve then
    update task_parts set status = 'perlu_revisi' where id = pid;
    -- Tugas yang sudah ditandai selesai otomatis aktif lagi.
    update tasks set status = 'aktif', completed_by = null, completed_at = null where id = p.task_id;
  end if;
end;
$$;


-- 4) "Tugas selesai" (centang hijau besar) dan "Buka kembali".
create function public.set_task_done(tid uuid, done boolean)
returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_group_member(group_id_of_task(tid)) then
    raise exception 'Kamu bukan anggota grup ini';
  end if;
  update tasks
  set status       = case when done then 'selesai' else 'aktif' end,
      completed_by = case when done then auth.uid() end,
      completed_at = case when done then now() end
  where id = tid;
end;
$$;


-- 5) Hak akses
revoke execute on function public.create_task(uuid, text, text, timestamptz, jsonb) from public, anon;
revoke execute on function public.complete_part(uuid) from public, anon;
revoke execute on function public.review_part(uuid, boolean, text) from public, anon;
revoke execute on function public.set_task_done(uuid, boolean) from public, anon;
grant execute on function public.create_task(uuid, text, text, timestamptz, jsonb) to authenticated;
grant execute on function public.complete_part(uuid) to authenticated;
grant execute on function public.review_part(uuid, boolean, text) to authenticated;
grant execute on function public.set_task_done(uuid, boolean) to authenticated;
