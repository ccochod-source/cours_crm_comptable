create table public.crm_members (
  user_id uuid primary key references auth.users (id) on delete cascade
);

create table public.cabinets (
  id uuid primary key default gen_random_uuid(),
  nom text not null check (length(btrim(nom)) > 0),
  siren text unique check (siren ~ '^[0-9]{9}$'),
  site_web text,
  ville text,
  effectif_estime integer check (effectif_estime >= 0),
  source_entree text,
  responsable_id uuid references public.crm_members (user_id) on delete set null,
  statut_notation text not null default 'a_noter'
    check (statut_notation in ('a_noter', 'en_cours', 'note', 'erreur')),
  cree_le timestamptz not null default now()
);

create table public.contacts (
  id uuid primary key default gen_random_uuid(),
  cabinet_id uuid not null references public.cabinets (id) on delete restrict,
  nom text not null check (length(btrim(nom)) > 0),
  fonction text,
  email_professionnel text,
  telephone_professionnel text,
  dernier_echange_le timestamptz
);

create unique index contacts_cabinet_email_unique
  on public.contacts (cabinet_id, lower(btrim(email_professionnel)))
  where email_professionnel is not null;
create index contacts_cabinet_id_idx on public.contacts (cabinet_id);

-- Chaque niveau vaut 0 (faible), 1 (plausible), 2 (fort), ou NULL (inconnu).
create domain public.crm_niveau as smallint check (value between 0 and 2);

create table public.evaluations (
  id uuid primary key default gen_random_uuid(),
  cabinet_id uuid not null references public.cabinets (id) on delete restrict,
  version_grille smallint not null default 1 check (version_grille = 1),
  reference_execution text not null,
  besoin_metier public.crm_niveau,
  adequation_dust public.crm_niveau,
  decideur_identifiable public.crm_niveau,
  preparation_numerique public.crm_niveau,
  capacite_pilote public.crm_niveau,
  justifications jsonb not null default '{}'::jsonb check (jsonb_typeof(justifications) = 'object'),
  evalue_le timestamptz not null default now(),
  score numeric(4,1) generated always as (
    15 * coalesce(besoin_metier, 0)
    + 12.5 * coalesce(adequation_dust, 0)
    + 10 * coalesce(decideur_identifiable, 0)
    + 7.5 * coalesce(preparation_numerique, 0)
    + 5 * coalesce(capacite_pilote, 0)
  ) stored,
  points_evalues smallint generated always as (
    case when besoin_metier is null then 0 else 30 end
    + case when adequation_dust is null then 0 else 25 end
    + case when decideur_identifiable is null then 0 else 20 end
    + case when preparation_numerique is null then 0 else 15 end
    + case when capacite_pilote is null then 0 else 10 end
  ) stored,
  unique (cabinet_id, reference_execution)
);

create index evaluations_cabinet_date_idx on public.evaluations (cabinet_id, evalue_le desc);
create index cabinets_a_noter_idx on public.cabinets (cree_le) where statut_notation = 'a_noter';

create table public.opportunites (
  id uuid primary key default gen_random_uuid(),
  cabinet_id uuid not null references public.cabinets (id) on delete restrict,
  responsable_id uuid references public.crm_members (user_id) on delete set null,
  offre text not null check (length(btrim(offre)) > 0),
  etape text not null default 'contacte'
    check (etape in ('contacte', 'qualifie', 'demo', 'proposition', 'signe', 'perdu')),
  montant_eur numeric(12,2) check (montant_eur >= 0),
  prochaine_action text,
  prochaine_action_le date,
  date_signature date,
  motif_perte text,
  meddic_metrics text,
  meddic_economic_buyer text,
  meddic_decision_criteria text,
  meddic_decision_process text,
  meddic_identify_pain text,
  meddic_champion text,
  cree_le timestamptz not null default now(),
  check ((etape = 'signe') = (date_signature is not null))
);

create index opportunites_cabinet_id_idx on public.opportunites (cabinet_id);

-- L'équipe partage un CRM. L'appartenance est provisionnée côté administrateur.
alter table public.crm_members enable row level security;
revoke all on public.crm_members from anon, authenticated;
grant select on public.crm_members to authenticated;
create policy crm_members_lire_son_inscription
  on public.crm_members for select to authenticated
  using (user_id = (select auth.uid()));

do $$
declare
  nom_table text;
begin
  foreach nom_table in array array['cabinets', 'contacts', 'evaluations', 'opportunites']
  loop
    execute format('alter table public.%I enable row level security', nom_table);
    execute format('revoke all on public.%I from anon, authenticated', nom_table);
    execute format('grant select, insert, update on public.%I to authenticated', nom_table);
    execute format('grant select, insert, update on public.%I to service_role', nom_table);
    execute format(
      'create policy crm_membres_acces on public.%I for all to authenticated
       using (exists (select 1 from public.crm_members where user_id = (select auth.uid())))
       with check (exists (select 1 from public.crm_members where user_id = (select auth.uid())))',
      nom_table
    );
  end loop;
end
$$;
