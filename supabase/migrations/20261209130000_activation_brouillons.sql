-- Activation commerciale : leads à activer et brouillons de messages.
-- Proposition du 2026-12-09, non appliquée. À relire avant `supabase db push`.

-- 1. Les cabinets à activer : dernière évaluation >= 70, adéquation Dust non faible,
--    pas d'opportunité en cours, avec le meilleur contact connu.
create view public.v_leads_a_activer
with (security_invoker = true) as
with derniere_evaluation as (
  select distinct on (cabinet_id) *
  from public.evaluations
  order by cabinet_id, evalue_le desc
),
meilleur_contact as (
  select distinct on (cabinet_id) *
  from public.contacts
  order by cabinet_id,
    (email_professionnel is null),
    (telephone_professionnel is null),
    nom
)
select
  c.id as cabinet_id,
  c.nom as cabinet,
  c.siren,
  c.ville,
  c.site_web,
  c.donnees_officielles,
  ct.id as contact_id,
  ct.nom as contact_nom,
  ct.fonction as contact_fonction,
  ct.email_professionnel,
  ct.telephone_professionnel,
  ct.url_source as contact_source,
  e.id as evaluation_id,
  e.score,
  e.points_evalues,
  e.besoin_metier,
  e.adequation_dust,
  e.decideur_identifiable,
  e.preparation_numerique,
  e.capacite_pilote,
  e.justifications,
  case
    when e.score > 90 then 'N3'
    when e.score > 80 then 'N2'
    else 'N1'
  end as niveau,
  (e.points_evalues < 70) as a_verifier,
  (ct.email_professionnel is not null) as email_disponible
from public.cabinets c
join derniere_evaluation e on e.cabinet_id = c.id
left join meilleur_contact ct on ct.cabinet_id = c.id
where e.score >= 70
  and e.adequation_dust is distinct from 0
  and not exists (
    select 1 from public.opportunites o
    where o.cabinet_id = c.id and o.etape <> 'perdu'
  );

grant select on public.v_leads_a_activer to authenticated, service_role;

-- 2. Les brouillons générés (un par message de séquence). Rien n'est envoyé depuis cette table,
--    et un message ne peut passer en valide ou envoyé qu'avec une date de validation par un associé.
create table public.brouillons_activation (
  id uuid primary key default gen_random_uuid(),
  cabinet_id uuid not null references public.cabinets (id) on delete restrict,
  contact_id uuid references public.contacts (id) on delete set null,
  evaluation_id uuid references public.evaluations (id) on delete set null,
  niveau text not null check (niveau in ('N1', 'N2', 'N3')),
  etape text not null check (length(btrim(etape)) > 0),
  canal text not null check (canal in ('email', 'linkedin_note', 'linkedin_message', 'appel', 'video', 'courrier')),
  objet text,
  corps text not null check (length(btrim(corps)) > 0),
  source_principale text,
  statut text not null default 'brouillon'
    check (statut in ('brouillon', 'valide', 'envoye_fictif', 'envoye', 'abandonne')),
  genere_par text,
  valide_par uuid references public.crm_members (user_id) on delete set null,
  valide_le timestamptz,
  cree_le timestamptz not null default now(),
  -- Règle : rien ne part sans validation humaine.
  check (statut not in ('valide', 'envoye', 'envoye_fictif') or valide_le is not null),
  unique (cabinet_id, evaluation_id, etape, canal)
);

create index brouillons_activation_cabinet_idx on public.brouillons_activation (cabinet_id);

alter table public.brouillons_activation enable row level security;
revoke all on public.brouillons_activation from anon, authenticated;
grant select, insert, update on public.brouillons_activation to authenticated, service_role;
create policy crm_membres_acces on public.brouillons_activation for all to authenticated
  using (exists (select 1 from public.crm_members where user_id = (select auth.uid())))
  with check (exists (select 1 from public.crm_members where user_id = (select auth.uid())));
