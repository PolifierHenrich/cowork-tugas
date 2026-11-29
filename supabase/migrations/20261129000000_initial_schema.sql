-- =============================================================================
-- Cowork Tugas: skema awal database
-- Diterjemahkan dari ERD (17 tabel) + Row Level Security (RLS).
-- Jalankan di Supabase: Dashboard > SQL Editor, atau `supabase db push`.
-- =============================================================================


-- =============================================================================
-- 1. AKUN & KONTAK
-- =============================================================================

create table public.users (
  id            uuid primary key references auth.users (id) on delete cascade,
  email         text not null unique,
  phone         text unique,
  phone_hash    text unique,              -- SHA-256 nomor HP, untuk mencocokkan kontak
  name          text not null,
  avatar_url    text,
  last_seen_at  timestamptz,
  created_at    timestamptz not null default now()
);

-- Hanya kontak yang SUDAH terdaftar di aplikasi yang disimpan.
create table public.contacts (
  owner_id         uuid not null references public.users (id) on delete cascade,
  contact_user_id  uuid not null references public.users (id) on delete cascade,
  saved_name       text,
  primary key (owner_id, contact_user_id),
  check (owner_id <> contact_user_id)
);

create table public.device_tokens (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references public.users (id) on delete cascade,
  token       text not null unique,
  platform    text not null check (platform in ('android', 'ios')),
  created_at  timestamptz not null default now()
);


-- =============================================================================
-- 2. GRUP
-- =============================================================================

create table public.groups (
  id           uuid primary key default gen_random_uuid(),
  name         text not null check (length(trim(name)) > 0),
  description  text,
  avatar_url   text,
  owner_id     uuid references public.users (id) on delete set null,
  -- Satu kode untuk link undangan sekaligus QR.
  invite_code  text not null unique
               default upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 8)),
  created_at   timestamptz not null default now()
);

create table public.group_members (
  group_id   uuid not null references public.groups (id) on delete cascade,
  user_id    uuid not null references public.users (id) on delete cascade,
  role       text not null default 'anggota' check (role in ('ketua', 'anggota')),
  joined_at  timestamptz not null default now(),
  primary key (group_id, user_id)
);

create table public.group_invites (
  id          uuid primary key default gen_random_uuid(),
  group_id    uuid not null references public.groups (id) on delete cascade,
  inviter_id  uuid references public.users (id) on delete set null,
  invitee_id  uuid not null references public.users (id) on delete cascade,
  status      text not null default 'pending'
              check (status in ('pending', 'accepted', 'declined')),
  created_at  timestamptz not null default now()
);

-- Satu undangan aktif per orang per grup.
create unique index group_invites_one_pending
  on public.group_invites (group_id, invitee_id)
  where status = 'pending';


-- =============================================================================
-- 3. CHAT (pribadi & grup memakai tabel yang sama)
-- =============================================================================

create table public.conversations (
  id          uuid primary key default gen_random_uuid(),
  type        text not null check (type in ('private', 'group')),
  group_id    uuid unique references public.groups (id) on delete cascade,
  created_at  timestamptz not null default now(),
  -- Chat grup wajib punya group_id, chat pribadi tidak boleh punya.
  check ((type = 'group') = (group_id is not null))
);

create table public.conversation_members (
  conversation_id  uuid not null references public.conversations (id) on delete cascade,
  user_id          uuid not null references public.users (id) on delete cascade,
  last_read_at     timestamptz,           -- untuk centang dibaca
  joined_at        timestamptz not null default now(),
  primary key (conversation_id, user_id)
);


-- =============================================================================
-- 4. TUGAS (forum)
-- =============================================================================

create table public.tasks (
  id            uuid primary key default gen_random_uuid(),
  group_id      uuid not null references public.groups (id) on delete cascade,
  created_by    uuid references public.users (id) on delete set null,
  title         text not null check (length(trim(title)) > 0),
  description   text,
  deadline      timestamptz,
  status        text not null default 'aktif' check (status in ('aktif', 'selesai')),
  completed_by  uuid references public.users (id) on delete set null,
  completed_at  timestamptz,
  created_at    timestamptz not null default now()
);

create table public.task_parts (
  id            uuid primary key default gen_random_uuid(),
  task_id       uuid not null references public.tasks (id) on delete cascade,
  title         text not null check (length(trim(title)) > 0),
  position      int not null default 0,   -- urutan tampilan
  assignee_id   uuid references public.users (id) on delete set null,  -- yang ditugaskan
  status        text not null default 'belum'
                check (status in ('belum', 'selesai', 'perlu_revisi')),
  completed_by  uuid references public.users (id) on delete set null,  -- yang menekan "Tandai selesai"
  completed_at  timestamptz,
  created_at    timestamptz not null default now()
);

-- Riwayat tombol "Oke" dan "Perlu revisi".
create table public.part_feedback (
  id          uuid primary key default gen_random_uuid(),
  part_id     uuid not null references public.task_parts (id) on delete cascade,
  user_id     uuid references public.users (id) on delete set null,
  type        text not null check (type in ('oke', 'revisi')),
  note        text,
  created_at  timestamptz not null default now(),
  -- Catatan wajib diisi kalau meminta revisi.
  check (type <> 'revisi' or length(trim(coalesce(note, ''))) > 0)
);

create table public.task_comments (
  id          uuid primary key default gen_random_uuid(),
  task_id     uuid not null references public.tasks (id) on delete cascade,
  user_id     uuid references public.users (id) on delete set null,
  content     text not null check (length(trim(content)) > 0),
  created_at  timestamptz not null default now()
);


-- =============================================================================
-- 5. FILE, PESAN, PANGGILAN, NOTIFIKASI
-- =============================================================================

create table public.files (
  id                uuid primary key default gen_random_uuid(),
  uploader_id       uuid references public.users (id) on delete set null,
  task_id           uuid references public.tasks (id) on delete cascade,
  part_id           uuid references public.task_parts (id) on delete cascade,
  name              text not null,
  storage_path      text not null,        -- path di Supabase Storage (bucket "files")
  size_bytes        bigint not null check (size_bytes >= 0),
  mime_type         text,
  replaces_file_id  uuid references public.files (id) on delete set null,  -- versi sebelumnya
  created_at        timestamptz not null default now()
);

create table public.messages (
  id               uuid primary key default gen_random_uuid(),
  conversation_id  uuid not null references public.conversations (id) on delete cascade,
  sender_id        uuid references public.users (id) on delete set null,  -- null = pesan sistem
  type             text not null default 'text'
                   check (type in ('text', 'image', 'file', 'system', 'call')),
  content          text,
  reply_to_id      uuid references public.messages (id) on delete set null,
  file_id          uuid references public.files (id) on delete set null,
  created_at       timestamptz not null default now()
);

create table public.calls (
  id               uuid primary key default gen_random_uuid(),
  conversation_id  uuid not null references public.conversations (id) on delete cascade,
  started_by       uuid references public.users (id) on delete set null,
  type             text not null check (type in ('voice', 'video')),
  started_at       timestamptz not null default now(),
  ended_at         timestamptz
);

create table public.call_participants (
  call_id    uuid not null references public.calls (id) on delete cascade,
  user_id    uuid not null references public.users (id) on delete cascade,
  joined_at  timestamptz not null default now(),
  left_at    timestamptz,
  primary key (call_id, user_id)
);

create table public.notifications (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references public.users (id) on delete cascade,   -- penerima
  actor_id    uuid references public.users (id) on delete set null,           -- pelaku
  type        text not null,            -- contoh: part_completed, revision_requested
  ref_type    text,                     -- contoh: task_part, task, call
  ref_id      uuid,
  is_read     boolean not null default false,
  created_at  timestamptz not null default now()
);


-- =============================================================================
-- 6. INDEX (mempercepat query yang paling sering dipakai)
-- =============================================================================

create index group_members_user_idx        on public.group_members (user_id);
create index conversation_members_user_idx on public.conversation_members (user_id);
create index messages_conversation_idx     on public.messages (conversation_id, created_at desc);
create index tasks_group_deadline_idx      on public.tasks (group_id, deadline);
create index task_parts_task_idx           on public.task_parts (task_id, position);
create index part_feedback_part_idx        on public.part_feedback (part_id, created_at);
create index task_comments_task_idx        on public.task_comments (task_id, created_at);
create index files_task_idx                on public.files (task_id);
create index notifications_user_idx        on public.notifications (user_id, is_read, created_at desc);


-- =============================================================================
-- 7. FUNGSI BANTUAN UNTUK RLS
-- security definer = dijalankan dengan hak pemilik, supaya tidak terjadi
-- rekursi RLS saat policy membaca tabel lain.
-- =============================================================================

create function public.is_group_member(gid uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from group_members where group_id = gid and user_id = auth.uid()
  );
$$;

create function public.is_group_leader(gid uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from group_members
    where group_id = gid and user_id = auth.uid() and role = 'ketua'
  );
$$;

create function public.is_conversation_member(cid uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from conversation_members
    where conversation_id = cid and user_id = auth.uid()
  );
$$;

create function public.group_id_of_task(tid uuid)
returns uuid language sql stable security definer set search_path = public as $$
  select group_id from tasks where id = tid;
$$;

create function public.group_id_of_part(pid uuid)
returns uuid language sql stable security definer set search_path = public as $$
  select t.group_id from task_parts p join tasks t on t.id = p.task_id where p.id = pid;
$$;


-- =============================================================================
-- 8. TRIGGER OTOMATIS
-- =============================================================================

-- Saat akun dibuat di Supabase Auth, buat juga profilnya di public.users.
create function public.handle_new_auth_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into users (id, email, name)
  values (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data ->> 'name', split_part(new.email, '@', 1))
  );
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_auth_user();

-- Saat grup dibuat: buat chat grupnya, lalu jadikan pembuat sebagai ketua.
create function public.handle_new_group()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into conversations (type, group_id) values ('group', new.id);
  if new.owner_id is not null then
    insert into group_members (group_id, user_id, role) values (new.id, new.owner_id, 'ketua');
  end if;
  return new;
end;
$$;

create trigger on_group_created
  after insert on public.groups
  for each row execute function public.handle_new_group();

-- Anggota grup otomatis ikut / keluar dari chat grupnya.
create function public.sync_group_conversation_members()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    insert into conversation_members (conversation_id, user_id)
    select c.id, new.user_id from conversations c where c.group_id = new.group_id
    on conflict do nothing;
    return new;
  else
    delete from conversation_members cm
    using conversations c
    where c.group_id = old.group_id
      and cm.conversation_id = c.id
      and cm.user_id = old.user_id;
    return old;
  end if;
end;
$$;

create trigger on_group_member_changed
  after insert or delete on public.group_members
  for each row execute function public.sync_group_conversation_members();


-- =============================================================================
-- 9. FUNGSI RPC (dipanggil dari aplikasi Flutter)
-- =============================================================================

-- Gabung grup lewat link atau scan QR.
create function public.join_group_by_code(code text)
returns uuid language plpgsql security definer set search_path = public as $$
declare
  gid uuid;
begin
  if auth.uid() is null then
    raise exception 'Kamu harus login dulu';
  end if;

  select id into gid from groups where invite_code = upper(trim(code));
  if gid is null then
    raise exception 'Kode undangan tidak ditemukan';
  end if;

  insert into group_members (group_id, user_id) values (gid, auth.uid())
  on conflict do nothing;
  return gid;
end;
$$;

-- Terima atau tolak undangan dari kontak.
create function public.respond_to_invite(invite_id uuid, accept boolean)
returns void language plpgsql security definer set search_path = public as $$
declare
  inv group_invites%rowtype;
begin
  select * into inv from group_invites
  where id = invite_id and invitee_id = auth.uid() and status = 'pending';
  if not found then
    raise exception 'Undangan tidak ditemukan';
  end if;

  update group_invites
  set status = case when accept then 'accepted' else 'declined' end
  where id = invite_id;

  if accept then
    insert into group_members (group_id, user_id) values (inv.group_id, auth.uid())
    on conflict do nothing;
  end if;
end;
$$;

-- Buka chat pribadi dengan seseorang (dibuat jika belum ada).
create function public.get_or_create_private_conversation(other_user uuid)
returns uuid language plpgsql security definer set search_path = public as $$
declare
  cid uuid;
begin
  if auth.uid() is null or other_user = auth.uid() then
    raise exception 'Pengguna tidak valid';
  end if;

  select c.id into cid
  from conversations c
  join conversation_members a on a.conversation_id = c.id and a.user_id = auth.uid()
  join conversation_members b on b.conversation_id = c.id and b.user_id = other_user
  where c.type = 'private'
  limit 1;

  if cid is null then
    insert into conversations (type) values ('private') returning id into cid;
    insert into conversation_members (conversation_id, user_id)
    values (cid, auth.uid()), (cid, other_user);
  end if;
  return cid;
end;
$$;


-- =============================================================================
-- 10. ROW LEVEL SECURITY
-- Prinsip: pengguna hanya bisa melihat data dari grup / chat yang ia ikuti.
-- =============================================================================

alter table public.users                enable row level security;
alter table public.contacts             enable row level security;
alter table public.device_tokens        enable row level security;
alter table public.groups               enable row level security;
alter table public.group_members        enable row level security;
alter table public.group_invites        enable row level security;
alter table public.conversations        enable row level security;
alter table public.conversation_members enable row level security;
alter table public.tasks                enable row level security;
alter table public.task_parts           enable row level security;
alter table public.part_feedback        enable row level security;
alter table public.task_comments        enable row level security;
alter table public.files                enable row level security;
alter table public.messages             enable row level security;
alter table public.calls                enable row level security;
alter table public.call_participants    enable row level security;
alter table public.notifications        enable row level security;

-- users: profil (nama, foto) boleh dilihat pengguna lain; hanya bisa mengubah milik sendiri.
create policy "users: lihat profil" on public.users
  for select to authenticated using (true);
create policy "users: ubah profil sendiri" on public.users
  for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

-- contacts & device_tokens: hanya milik sendiri.
create policy "contacts: milik sendiri" on public.contacts
  for all to authenticated using (owner_id = auth.uid()) with check (owner_id = auth.uid());
create policy "device_tokens: milik sendiri" on public.device_tokens
  for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

-- groups
create policy "groups: anggota bisa melihat" on public.groups
  -- owner_id dicek juga supaya insert(...).select() langsung bisa membaca grup barunya.
  for select to authenticated using (owner_id = auth.uid() or public.is_group_member(id));
create policy "groups: siapa pun bisa membuat" on public.groups
  for insert to authenticated with check (owner_id = auth.uid());
create policy "groups: ketua bisa mengubah" on public.groups
  for update to authenticated using (public.is_group_leader(id));
create policy "groups: ketua bisa menghapus" on public.groups
  for delete to authenticated using (public.is_group_leader(id));

-- group_members (tambah anggota hanya lewat trigger / RPC)
create policy "group_members: anggota bisa melihat" on public.group_members
  for select to authenticated using (public.is_group_member(group_id));
create policy "group_members: ketua mengubah peran" on public.group_members
  for update to authenticated using (public.is_group_leader(group_id));
create policy "group_members: keluar sendiri atau dikeluarkan ketua" on public.group_members
  for delete to authenticated
  using (user_id = auth.uid() or public.is_group_leader(group_id));

-- group_invites
create policy "group_invites: pengundang & yang diundang bisa melihat" on public.group_invites
  for select to authenticated using (inviter_id = auth.uid() or invitee_id = auth.uid());
create policy "group_invites: anggota bisa mengundang" on public.group_invites
  for insert to authenticated
  with check (inviter_id = auth.uid() and public.is_group_member(group_id));

-- conversations & conversation_members (dibuat lewat trigger / RPC)
create policy "conversations: peserta bisa melihat" on public.conversations
  for select to authenticated using (public.is_conversation_member(id));
create policy "conversation_members: peserta bisa melihat" on public.conversation_members
  for select to authenticated using (public.is_conversation_member(conversation_id));
create policy "conversation_members: perbarui status baca sendiri" on public.conversation_members
  for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

-- messages (pesan sistem hanya dibuat oleh server)
create policy "messages: peserta bisa membaca" on public.messages
  for select to authenticated using (public.is_conversation_member(conversation_id));
create policy "messages: peserta bisa mengirim" on public.messages
  for insert to authenticated
  with check (
    sender_id = auth.uid()
    and type <> 'system'
    and public.is_conversation_member(conversation_id)
  );

-- tasks: semua anggota grup boleh membuat & mengubah tugas.
create policy "tasks: anggota bisa melihat" on public.tasks
  for select to authenticated using (public.is_group_member(group_id));
create policy "tasks: anggota bisa membuat" on public.tasks
  for insert to authenticated
  with check (created_by = auth.uid() and public.is_group_member(group_id));
create policy "tasks: anggota bisa mengubah" on public.tasks
  for update to authenticated using (public.is_group_member(group_id));
create policy "tasks: pembuat atau ketua bisa menghapus" on public.tasks
  for delete to authenticated
  using (created_by = auth.uid() or public.is_group_leader(group_id));

-- task_parts: siapa pun di grup boleh "Tandai selesai" bagian mana pun.
create policy "task_parts: anggota bisa mengelola" on public.task_parts
  for all to authenticated
  using (public.is_group_member(public.group_id_of_task(task_id)))
  with check (public.is_group_member(public.group_id_of_task(task_id)));

-- part_feedback
create policy "part_feedback: anggota bisa melihat" on public.part_feedback
  for select to authenticated using (public.is_group_member(public.group_id_of_part(part_id)));
create policy "part_feedback: anggota bisa memberi feedback" on public.part_feedback
  for insert to authenticated
  with check (user_id = auth.uid() and public.is_group_member(public.group_id_of_part(part_id)));

-- task_comments
create policy "task_comments: anggota bisa melihat" on public.task_comments
  for select to authenticated using (public.is_group_member(public.group_id_of_task(task_id)));
create policy "task_comments: anggota bisa berkomentar" on public.task_comments
  for insert to authenticated
  with check (user_id = auth.uid() and public.is_group_member(public.group_id_of_task(task_id)));
create policy "task_comments: ubah komentar sendiri" on public.task_comments
  for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "task_comments: hapus komentar sendiri" on public.task_comments
  for delete to authenticated using (user_id = auth.uid());

-- files: pengunggah, anggota grup tugasnya, atau peserta chat tempat file dikirim.
create policy "files: yang berhak bisa melihat" on public.files
  for select to authenticated
  using (
    uploader_id = auth.uid()
    or (task_id is not null and public.is_group_member(public.group_id_of_task(task_id)))
    or exists (
      select 1 from public.messages m
      where m.file_id = files.id and public.is_conversation_member(m.conversation_id)
    )
  );
create policy "files: unggah sebagai diri sendiri" on public.files
  for insert to authenticated
  with check (
    uploader_id = auth.uid()
    and (task_id is null or public.is_group_member(public.group_id_of_task(task_id)))
  );

-- calls & call_participants
create policy "calls: peserta chat bisa melihat" on public.calls
  for select to authenticated using (public.is_conversation_member(conversation_id));
create policy "calls: peserta chat bisa memulai" on public.calls
  for insert to authenticated
  with check (started_by = auth.uid() and public.is_conversation_member(conversation_id));
create policy "calls: peserta chat bisa mengakhiri" on public.calls
  for update to authenticated using (public.is_conversation_member(conversation_id));

create policy "call_participants: peserta chat bisa melihat" on public.call_participants
  for select to authenticated
  using (exists (
    select 1 from public.calls c
    where c.id = call_id and public.is_conversation_member(c.conversation_id)
  ));
create policy "call_participants: ikut sebagai diri sendiri" on public.call_participants
  for insert to authenticated
  with check (user_id = auth.uid() and exists (
    select 1 from public.calls c
    where c.id = call_id and public.is_conversation_member(c.conversation_id)
  ));
create policy "call_participants: perbarui diri sendiri" on public.call_participants
  for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

-- notifications: dibuat oleh server, pengguna hanya membaca & menandai dibaca.
create policy "notifications: milik sendiri" on public.notifications
  for select to authenticated using (user_id = auth.uid());
create policy "notifications: tandai dibaca" on public.notifications
  for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());


-- =============================================================================
-- 11. HAK AKSES DATA API
-- Akses diberikan eksplisit (bukan otomatis): hanya pengguna yang sudah login
-- ("authenticated") yang boleh memakai tabel & fungsi. Pengunjung tanpa login
-- ("anon") tidak diberi akses sama sekali. Baris mana yang boleh dilihat
-- tetap diatur oleh RLS di atas.
-- =============================================================================

grant usage on schema public to authenticated, service_role;

grant select, insert, update, delete on all tables in schema public to authenticated;
grant all on all tables in schema public to service_role;   -- untuk Edge Functions di server

revoke execute on all functions in schema public from public, anon;
grant execute on all functions in schema public to authenticated, service_role;


-- =============================================================================
-- 12. REALTIME & STORAGE
-- =============================================================================

-- Tabel yang perubahannya dikirim langsung ke aplikasi (tanpa refresh).
alter publication supabase_realtime add table
  public.messages,
  public.tasks,
  public.task_parts,
  public.part_feedback,
  public.task_comments,
  public.notifications;

-- Bucket privat untuk semua file tugas & chat.
-- Policy akses storage ditambahkan di Fase 3 (fitur file).
insert into storage.buckets (id, name, public)
values ('files', 'files', false)
on conflict (id) do nothing;
