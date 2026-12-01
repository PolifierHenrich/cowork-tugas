-- =============================================================================
-- Stiker di chat (gaya Discord). Isi pesan stiker = kode stiker, misalnya "gas".
-- =============================================================================

alter table public.messages drop constraint messages_type_check;
alter table public.messages add constraint messages_type_check
  check (type in ('text', 'image', 'file', 'system', 'call', 'task', 'sticker'));

-- Pratinjau di daftar chat: "Stiker" alih-alih kode stiker.
create or replace function public.my_conversations()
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
    lm.type,
    case when lm.type = 'sticker' then 'Stiker' else lm.content end,
    lsu.name, lm.deleted_at is not null,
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

notify pgrst, 'reload schema';
