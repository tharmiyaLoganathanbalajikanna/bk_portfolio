-- Give untouched installations the Modern Bento appearance while retaining the initial version.
with initial as (
  select state.draft
    from public.portfolio_state state
    join public.portfolio_versions version on version.id = state.published_id
   where state.id and state.revision = 1 and state.draft = version.content and version.reason = 'migration'
   for update of state
), redesigned as (
  insert into public.portfolio_versions(content, reason)
  select jsonb_set(jsonb_set(draft, '{theme}', '{"mode":"dark","primary":"#a9a2ff","secondary":"#8bdbff","accent":"#e6b5ff","background":"#0b0f20","surface":"#131a2e","card":"#192139","heading":"#f7f7ff","text":"#b7bed7","lightBackground":"#f5f8ff","lightSurface":"#e9effa","lightCard":"#ffffff","lightHeading":"#142139","lightText":"#384963","font":"original","fontScale":100,"headingScale":100,"headingWeight":"700","bodyWeight":"400","lineHeight":160,"button":"solid","radius":24,"shadow":true,"shadowIntensity":32,"spacing":76,"cardStyle":"glass","navbar":"glass","navPosition":"top","hero":"split","siteLayout":"bento","projectLayout":"bento","experienceLayout":"timeline","skillsLayout":"categorized","glowStart":"#4942a3","glowEnd":"#58337b","pattern":"grid","mobileColumns":1,"tabletColumns":2,"desktopColumns":3,"gradient":true,"animations":true,"duration":300,"logo":""}'::jsonb), '{sections}', (
    select jsonb_agg(section order by case section->>'id' when 'hero' then 0 when 'projects' then 1 else position + 2 end)
      from jsonb_array_elements(draft->'sections') with ordinality as entry(section, position)
  )), 'migration' from initial
  returning id, content
)
update public.portfolio_state state
   set draft = redesigned.content, published_id = redesigned.id, revision = state.revision + 1, draft_updated_at = now()
  from redesigned where state.id;
