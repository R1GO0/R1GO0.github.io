-- Run as the SQL editor's database owner. All test rows are rolled back.
begin;
set local role authenticated;
do $$
declare
  note_id bigint;
  changed bigint;
  owner_claims text := '{"role":"authenticated","iss":"https://example.test/one","sub":"test-a"}';
begin
  perform set_config('request.jwt.claims', owner_claims, true);
  insert into public.liveboard_notes (body, updated_at)
    values ('Liveboard test', 1) returning id into note_id;
  if not exists (select id from public.liveboard_notes where id = note_id and body = 'Liveboard test') then
    raise exception 'Owner cannot read the note';
  end if;
  begin
    insert into public.liveboard_notes (owner_id, body, updated_at) values ('test-b', 'Spoof', 1);
    raise exception 'Client can select an owner';
  exception when insufficient_privilege then null;
  end;
  begin
    insert into public.liveboard_notes (body, updated_at) values ('   ', 1);
    raise exception 'Whitespace-only note accepted';
  exception when check_violation then null;
  end;

  perform set_config('request.jwt.claims', '{"role":"authenticated","iss":"https://example.test/one","sub":"test-b"}', true);
  if exists (select id from public.liveboard_notes where id = note_id) then
    raise exception 'Another user can read this note';
  end if;
  update public.liveboard_notes set body = 'Not the owner' where id = note_id;
  get diagnostics changed = row_count;
  if changed <> 0 then raise exception 'Another user can edit this note'; end if;
  delete from public.liveboard_notes where id = note_id;
  get diagnostics changed = row_count;
  if changed <> 0 then raise exception 'Another user can delete this note'; end if;

  perform set_config('request.jwt.claims', '{"role":"authenticated","iss":"https://example.test/two","sub":"test-a"}', true);
  if exists (select id from public.liveboard_notes where id = note_id) then
    raise exception 'Same subject from another issuer can read this note';
  end if;
  perform set_config('request.jwt.claims', owner_claims, true);
  update public.liveboard_notes set body = 'Updated', updated_at = 2
    where id = note_id and updated_at = 1;
  if not found then raise exception 'Owner cannot edit the note'; end if;
  delete from public.liveboard_notes where id = note_id and body = 'Updated';
  if not found then raise exception 'Owner cannot delete the note'; end if;
end
$$;
set local role anon;
do $$
begin
  begin
    perform id from public.liveboard_notes limit 1;
    raise exception 'Anonymous read is allowed';
  exception when insufficient_privilege then null;
  end;
  begin
    insert into public.liveboard_notes (body, updated_at) values ('Anon', 1);
    raise exception 'Anonymous insert is allowed';
  exception when insufficient_privilege then null;
  end;
end
$$;
select 'Liveboard CRUD and access checks passed' as result;
rollback;
