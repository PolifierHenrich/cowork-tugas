-- =============================================================================
-- Fase 4a: Chat (gaya WhatsApp × Discord)
--   - pesan bertipe "task" (kartu tugas di chat) & kolom event untuk pesan sistem
--   - reaksi emoji
--   - hapus pesan sendiri
--   - pesan sistem otomatis dari aktivitas tugas
--   - daftar percakapan + jumlah belum dibaca
-- =============================================================================


-- 1) Kolom tambahan di messages ------------------------------------------------
alter table public.messages drop constraint messages_type_check;
alter table public.messages add constraint messages_type_check
  check (type in ('text', 'image', 'file', 'system', 'call', 'task'));
alter table public.messages add column task_id uuid references public.tasks (id) on delete set null;
alter table public.messages add column event text;          -- jenis pesan sistem, mis. part_done
alter table public.messages add column deleted_at timestamptz;


-- 2) Reaksi emoji (gaya Discord) -------------------------------------------------
create table public.message_reactions (
  message_id  uuid not null references public.messages (id) on delete cascade,
  user_id     uuid not null references public.users (id) on delete cascade,
  emoji       text not null check (char_length(emoji) between 1 and 16),
  created_at  timestamptz not null default now(),
  primary key (message_id, user_id, emoji)
);

create function public.conversation_of_message(mid uuid)
returns uuid language sql stable security definer set search_path = public as $$
  select conversation_id from messages where id = mid;
$$;

alter table public.message_reactions enable row level security;
grant select, insert, delete on public.message_reactions to authenticated;
grant all on public.message_reactions to service_role;

create policy "reactions: peserta bisa melihat" on public.message_reactions
  for select to authenticated using (public.is_conversation_member(public.conversation_of_message(message_id)));
create policy "reactions: peserta bisa bereaksi" on public.message_reactions
  for insert to authenticated
  with check (user_id = auth.uid() and public.is_conversation_member(public.conversation_of_message(message_id)));
create policy "reactions: hapus reaksi sendiri" on public.message_reactions
  for delete to authenticated using (user_id = auth.uid());


-- 3) Hapus pesan sendiri (isi dikosongkan, jejaknya tetap ada) -----------------
create function public.delete_message(mid uuid)
returns void language plpgsql security definer set search_path = public as $$
begin
  update messages
  set content = null, deleted_at = now()
  where id = mid and sender_id = auth.uid() and deleted_at is null;
  if not found then
    raise exception 'Kamu hanya bisa menghapus pesanmu sendiri';
  end if;
end;
$$;


-- 4) Pesan sistem otomatis dari aktivitas tugas --------------------------------
create function public.post_group_message(gid uuid, p_type text, p_event text, p_content text, p_task uuid)
returns void language sql security definer set search_path = public as $$
  insert into messages (conversation_id, sender_id, type, event, content, task_id)
  select c.id, case when p_type = 'task' then auth.uid() end, p_type, p_event, p_content, p_task
  from conversations c
  where c.group_id = gid;
$$;

create function public.actor_name()
returns text language sql stable security definer set search_path = public as $$
  select coalesce((select name from users where id = auth.uid()), 'Seseorang');
$$;

-- Tugas baru → kartu tugas di chat grup.
create function public.on_task_created()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  perform post_group_message(new.group_id, 'task', 'task_created', new.title, new.id);
  return new;
end;
$$;
create trigger after_task_created after insert on public.tasks
  for each row execute function public.on_task_created();

-- Tugas selesai / dibuka kembali.
create function public.on_task_status_changed()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.status = 'selesai' and old.status <> 'selesai' then
    perform post_group_message(new.group_id, 'system', 'task_done',
      actor_name() || ' menandai tugas "' || new.title || '" selesai 🎉', new.id);
  elsif new.status = 'aktif' and old.status = 'selesai' and auth.uid() is not null then
    perform post_group_message(new.group_id, 'system', 'task_reopened',
      actor_name() || ' membuka kembali tugas "' || new.title || '"', new.id);
  end if;
  return new;
end;
$$;
create trigger after_task_status_changed after update of status on public.tasks
  for each row execute function public.on_task_status_changed();

-- Bagian ditandai selesai.
create function public.on_part_status_changed()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  t tasks%rowtype;
begin
  if new.status = 'selesai' and old.status <> 'selesai' then
    select * into t from tasks where id = new.task_id;
    perform post_group_message(t.group_id, 'system', 'part_done',
      actor_name() || ' menyelesaikan ' || new.title || ' · ' || t.title, t.id);
  end if;
  return new;
end;
$$;
create trigger after_part_status_changed after update of status on public.task_parts
  for each row execute function public.on_part_status_changed();

-- Permintaan revisi.
create function public.on_part_feedback()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  p task_parts%rowtype;
  t tasks%rowtype;
begin
  if new.type = 'revisi' then
    select * into p from task_parts where id = new.part_id;
    select * into t from tasks where id = p.task_id;
    perform post_group_message(t.group_id, 'system', 'revision',
      actor_name() || ' meminta revisi ' || p.title || ': "' || coalesce(new.note, '') || '"', t.id);
  end if;
  return new;
end;
$$;
create trigger after_part_feedback after insert on public.part_feedback
  for each row execute function public.on_part_feedback();


-- 5) Daftar percakapan + pesan terakhir + jumlah belum dibaca -------------------
create function public.my_conversations()
returns table (
  id uuid, type text, group_id uuid, title text, color text, other_user_id uuid,
  last_type text, last_content text, last_sender text, last_deleted boolean,
  last_at timestamptz, unread bigint
)
language sql stable security definer set search_path = public as $$
  select
    c.id, c.type, c.group_id,
    coalesce(g.name, ou.name, 'Percakapan') as title,
    g.color,
    ou.id as other_user_id,
    lm.type, lm.content, lsu.name, lm.deleted_at is not null,
    coalesce(lm.created_at, c.created_at) as last_at,
    (select count(*) from messages m2
      where m2.conversation_id = c.id
        and m2.created_at > coalesce(me.last_read_at, '-infinity'::timestamptz)
        and m2.sender_id is distinct from auth.uid()) as unread
  from conversation_members me
  join conversations c on c.id = me.conversation_id
  left join groups g on g.id = c.group_id
  left join lateral (
    select u.id, u.name from conversation_members om join users u on u.id = om.user_id
    where om.conversation_id = c.id and om.user_id <> auth.uid() limit 1
  ) ou on c.type = 'private'
  left join lateral (
    select * from messages m where m.conversation_id = c.id order by m.created_at desc limit 1
  ) lm on true
  left join users lsu on lsu.id = lm.sender_id
  where me.user_id = auth.uid()
  order by coalesce(lm.created_at, c.created_at) desc;
$$;


-- 6) Chat pribadi hanya dengan orang yang satu grup / ada di kontak ------------
create or replace function public.get_or_create_private_conversation(other_user uuid)
returns uuid language plpgsql security definer set search_path = public as $$
declare
  cid uuid;
begin
  if auth.uid() is null or other_user = auth.uid() then
    raise exception 'Pengguna tidak valid';
  end if;
  if not exists (
    select 1 from group_members a join group_members b on a.group_id = b.group_id
    where a.user_id = auth.uid() and b.user_id = other_user
  ) and not exists (
    select 1 from contacts where owner_id = auth.uid() and contact_user_id = other_user
  ) then
    raise exception 'Kamu hanya bisa chat dengan teman satu grup atau kontakmu';
  end if;

  select c.id into cid
  from conversations c
  join conversation_members a on a.conversation_id = c.id and a.user_id = auth.uid()
  join conversation_members b on b.conversation_id = c.id and b.user_id = other_user
  where c.type = 'private'
  limit 1;

  if cid is null then
    insert into conversations (type) values ('private') returning id into cid;
    insert into conversation_members (conversation_id, user_id) values (cid, auth.uid()), (cid, other_user);
  end if;
  return cid;
end;
$$;


-- 7) Hak akses & realtime -------------------------------------------------------
revoke execute on function public.conversation_of_message(uuid) from public, anon;
revoke execute on function public.delete_message(uuid) from public, anon;
revoke execute on function public.my_conversations() from public, anon;
revoke execute on function public.post_group_message(uuid, text, text, text, uuid) from public, anon, authenticated;
revoke execute on function public.actor_name() from public, anon, authenticated;
revoke execute on function public.on_task_created() from public, anon, authenticated;
revoke execute on function public.on_task_status_changed() from public, anon, authenticated;
revoke execute on function public.on_part_status_changed() from public, anon, authenticated;
revoke execute on function public.on_part_feedback() from public, anon, authenticated;
grant execute on function public.conversation_of_message(uuid) to authenticated;
grant execute on function public.delete_message(uuid) to authenticated;
grant execute on function public.my_conversations() to authenticated;

alter publication supabase_realtime add table public.message_reactions, public.conversation_members;


-- 8) Minta Data API (PostgREST) memuat ulang skema supaya tabel & relasi baru
--    (message_reactions, messages.task_id) langsung dikenali.
notify pgrst, 'reload schema';
