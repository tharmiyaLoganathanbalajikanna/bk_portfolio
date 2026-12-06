create table public.portfolio_admins (
  user_id uuid primary key references auth.users(id) on delete cascade
);

create table public.portfolio_versions (
  id bigint generated always as identity primary key,
  content jsonb not null check (jsonb_typeof(content) = 'object'),
  created_at timestamptz not null default now(),
  author uuid references auth.users(id) on delete set null,
  reason text not null check (reason in ('migration', 'publish', 'restore')),
  restored_from bigint references public.portfolio_versions(id)
);

create table public.portfolio_state (
  id boolean primary key default true check (id),
  draft jsonb not null check (jsonb_typeof(draft) = 'object'),
  revision bigint not null default 1,
  draft_updated_at timestamptz not null default now(),
  published_id bigint not null references public.portfolio_versions(id)
);

create table public.portfolio_media (
  id uuid primary key,
  name text not null check (length(name) between 1 and 160),
  mime text not null check (mime in ('image/png','image/jpeg','image/webp','image/gif','image/x-icon','application/pdf')),
  size integer not null check (size between 1 and 4194304),
  created_at timestamptz not null default now(),
  deleting boolean not null default false
);

create table public.portfolio_enquiries (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(name) between 1 and 100),
  email text not null check (length(email) between 3 and 254),
  message text not null check (length(message) between 1 and 4000),
  created_at timestamptz not null default now(),
  read boolean not null default false
);

create table public.portfolio_contact_limits (
  bucket text not null,
  hour timestamptz not null,
  count integer not null,
  primary key (bucket, hour)
);

alter table public.portfolio_admins enable row level security;
alter table public.portfolio_versions enable row level security;
alter table public.portfolio_state enable row level security;
alter table public.portfolio_media enable row level security;
alter table public.portfolio_enquiries enable row level security;
alter table public.portfolio_contact_limits enable row level security;
revoke all on public.portfolio_admins, public.portfolio_versions, public.portfolio_state,
  public.portfolio_media, public.portfolio_enquiries, public.portfolio_contact_limits from public, anon, authenticated;
grant select on public.portfolio_admins, public.portfolio_versions, public.portfolio_state to service_role;
grant select, insert, delete on public.portfolio_media to service_role;
grant select, update, delete on public.portfolio_enquiries to service_role;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('portfolio-media', 'portfolio-media', false, 4194304,
  array['image/png','image/jpeg','image/webp','image/gif','image/x-icon','application/pdf']);

create function public.portfolio_change(
  expected_revision bigint, operation text, actor uuid, content jsonb default null,
  target_version bigint default null, media_refs jsonb default '[]'::jsonb
) returns public.portfolio_state
language plpgsql security definer set search_path = ''
as $$
declare
  state public.portfolio_state;
  version_id bigint;
begin
  if not exists (select 1 from public.portfolio_admins where user_id = actor) then
    raise sqlstate 'PT403' using message = 'Admin access is required.';
  end if;
  select * into strict state from public.portfolio_state where id for update;
  if state.revision <> expected_revision then
    raise sqlstate 'PT409' using message = 'Someone updated the draft. Reload before making more changes.';
  end if;
  version_id := state.published_id;
  if operation in ('save', 'publish') then
    if content is null or jsonb_typeof(content) <> 'object' or content->>'schemaVersion' <> '1' then
      raise sqlstate 'PT400' using message = 'Invalid portfolio content.';
    end if;
    if exists (
      select 1 from jsonb_to_recordset(media_refs) as ref(id uuid, kind text)
      left join public.portfolio_media media on media.id = ref.id and not media.deleting
      where media.id is null or (ref.kind = 'image' and media.mime not like 'image/%')
        or (ref.kind = 'pdf' and media.mime <> 'application/pdf')
    ) then
      raise sqlstate 'PT400' using message = 'A media attachment is missing or has the wrong file type.';
    end if;
  elsif operation in ('discard', 'restore') then
    select v.content into content from public.portfolio_versions v
      where v.id = case when operation = 'restore' then target_version else state.published_id end;
    if not found then raise sqlstate 'PT404' using message = 'The published version was not found.'; end if;
  else
    raise sqlstate 'PT400' using message = 'Invalid publishing operation.';
  end if;
  if operation in ('publish', 'restore') then
    insert into public.portfolio_versions(content, author, reason, restored_from)
    values (content, actor, operation, case when operation = 'restore' then target_version end)
    returning id into version_id;
  end if;
  update public.portfolio_state
    set draft = content, revision = revision + 1, published_id = version_id, draft_updated_at = now()
    where id returning * into state;
  return state;
end;
$$;

create function public.portfolio_remove_media(media_id uuid) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  media_url text := '/media/' || media_id::text;
  locator jsonpath := '$.** ? (@ == $url)';
begin
  perform 1 from public.portfolio_state where id for update;
  if exists (select 1 from public.portfolio_state where jsonb_path_exists(draft, locator, jsonb_build_object('url', media_url)))
    or exists (select 1 from public.portfolio_versions where jsonb_path_exists(content, locator, jsonb_build_object('url', media_url))) then
    raise sqlstate 'PT409' using message = 'This file is attached to a draft or a published version.';
  end if;
  update public.portfolio_media set deleting = true where id = media_id;
  if not found then raise sqlstate 'PT404' using message = 'The file was not found.'; end if;
end;
$$;

create function public.portfolio_submit_enquiry(bucket_key text, sender text, address text, body text) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  attempts integer;
begin
  delete from public.portfolio_contact_limits where hour < now() - interval '2 days';
  insert into public.portfolio_contact_limits as limits(bucket, hour, count)
  values (bucket_key, date_trunc('hour', now()), 1)
  on conflict (bucket, hour) do update set count = limits.count + 1 where limits.count < 5
  returning count into attempts;
  if attempts is null then raise sqlstate 'PT429' using message = 'Too many enquiries. Try again later.'; end if;
  insert into public.portfolio_enquiries(name, email, message) values (sender, address, body);
end;
$$;

revoke execute on function public.portfolio_change(bigint, text, uuid, jsonb, bigint, jsonb),
  public.portfolio_remove_media(uuid), public.portfolio_submit_enquiry(text, text, text, text) from public, anon, authenticated;
grant execute on function public.portfolio_change(bigint, text, uuid, jsonb, bigint, jsonb),
  public.portfolio_remove_media(uuid), public.portfolio_submit_enquiry(text, text, text, text) to service_role;
