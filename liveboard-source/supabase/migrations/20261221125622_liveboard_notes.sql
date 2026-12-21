-- Firebase subjects are strings, Supabase subjects are UUIDs.
-- The verified issuer and subject together identify one account.
create table public.liveboard_notes (
  id bigint generated always as identity primary key,
  owner_issuer text not null default (auth.jwt() ->> 'iss') check (owner_issuer <> ''),
  owner_id text not null default (auth.jwt() ->> 'sub') check (owner_id <> ''),
  body text not null check (char_length(body) between 1 and 2000 and body ~ '[^[:space:]]'),
  updated_at bigint not null check (updated_at between 0 and 8640000000000000)
);

alter table public.liveboard_notes enable row level security;
revoke all on public.liveboard_notes from public, anon, authenticated;
grant select (id, body, updated_at), insert (body, updated_at),
      update (body, updated_at), delete
  on public.liveboard_notes to authenticated;

create policy "Only the owner can manage a Liveboard note"
  on public.liveboard_notes for all to authenticated
  using (
    owner_issuer = (select auth.jwt() ->> 'iss')
    and owner_id = (select auth.jwt() ->> 'sub')
  )
  with check (
    owner_issuer = (select auth.jwt() ->> 'iss')
    and owner_id = (select auth.jwt() ->> 'sub')
  );

create index liveboard_notes_owner_updated_idx
  on public.liveboard_notes (owner_issuer, owner_id, updated_at desc, id desc);
