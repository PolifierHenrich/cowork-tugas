-- =============================================================================
-- Fase 1: sinkronkan email & nomor HP dari Supabase Auth ke public.users.
--
-- Nomor HP baru masuk ke auth.users setelah OTP berhasil diverifikasi.
-- Saat itu kita simpan juga phone_hash = SHA-256 dari digit nomor
-- (contoh: "6281234567890"), yang nanti dipakai untuk mencocokkan kontak
-- tanpa mengirim nomor mentah ke server.
-- =============================================================================

create function public.handle_auth_user_updated()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  digits text := nullif(regexp_replace(coalesce(new.phone, ''), '\D', '', 'g'), '');
begin
  update users
  set
    email      = new.email,
    phone      = case when digits is null then null else '+' || digits end,
    phone_hash = case when digits is null then null
                      else encode(sha256(convert_to(digits, 'UTF8')), 'hex') end
  where id = new.id;
  return new;
end;
$$;

create trigger on_auth_user_updated
  after update of email, phone on auth.users
  for each row execute function public.handle_auth_user_updated();

-- Trigger function tidak perlu dipanggil langsung lewat API.
revoke execute on function public.handle_auth_user_updated() from public, anon, authenticated;
