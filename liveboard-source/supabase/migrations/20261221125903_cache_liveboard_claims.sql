-- Cache the verified token once per statement, including for large lists.
alter policy "Only the owner can manage a Liveboard note"
  on public.liveboard_notes
  using (
    owner_issuer = ((select auth.jwt()) ->> 'iss')
    and owner_id = ((select auth.jwt()) ->> 'sub')
  )
  with check (
    owner_issuer = ((select auth.jwt()) ->> 'iss')
    and owner_id = ((select auth.jwt()) ->> 'sub')
  );
