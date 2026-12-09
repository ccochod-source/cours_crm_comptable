create table public.collecte_cabinets (
  source text primary key,
  secteur_index integer not null default 0 check (secteur_index >= 0),
  page integer not null default 1 check (page >= 1),
  derniere_collecte_le timestamptz
);
alter table public.collecte_cabinets enable row level security;
revoke all on public.collecte_cabinets from anon, authenticated;
insert into public.collecte_cabinets (source) values ('api_recherche_entreprises');
