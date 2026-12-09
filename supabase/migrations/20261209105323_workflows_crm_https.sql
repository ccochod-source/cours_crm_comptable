grant select, update on public.collecte_cabinets to service_role;

create function public.crm_page_paris()
returns table (page integer)
language sql stable set search_path = '' as $$
  select c.page from public.collecte_cabinets c
  where c.source = 'api_recherche_entreprises_paris';
$$;

create function public.crm_importer_page_paris(p_page integer, p_page_suivante integer, p_cabinets jsonb)
returns table (page_traitee boolean, cabinets_ajoutes integer)
language sql set search_path = '' as $$
  with progression as (
    update public.collecte_cabinets
    set page = p_page_suivante, derniere_collecte_le = now()
    where source = 'api_recherche_entreprises_paris' and page = p_page
    returning source
  ), nouveaux as (
    insert into public.cabinets (nom, siren, ville, source_entree)
    select lead.nom, lead.siren, lead.ville, lead.source
    from progression cross join jsonb_to_recordset(p_cabinets) as lead(nom text, siren text, ville text, source text)
    on conflict (siren) do nothing
    returning id
  )
  select exists(select 1 from progression), (select count(*)::int from nouveaux);
$$;

create function public.crm_prochain_cabinet()
returns table (id uuid, nom text, siren text, ville text, site_web text, url_source_notation text, extrait_source_notation text, revision text)
language sql stable set search_path = '' as $$
  select c.id, c.nom, c.siren, c.ville, c.site_web, c.url_source_notation, c.extrait_source_notation, c.xmin::text
  from public.cabinets c where c.statut_notation = 'a_noter'
  order by c.cree_le,c.id limit 1;
$$;

create function public.crm_enregistrer_evaluation(
  p_id uuid, p_revision text, p_statut text, p_execution text, p_evaluation jsonb
)
returns table (id uuid, statut text, score numeric, points_evalues smallint)
language sql set search_path = '' as $$
  with cabinet as (
    update public.cabinets set statut_notation = p_statut
    where cabinets.id = p_id and xmin::text = p_revision and statut_notation = 'a_noter'
      and p_statut in ('note','erreur')
    returning cabinets.id
  ), resultat as (
    insert into public.evaluations (
      cabinet_id, reference_execution, besoin_metier, adequation_dust, decideur_identifiable,
      preparation_numerique, capacite_pilote, justifications
    )
    select cabinet.id,p_execution,
      (p_evaluation #>> '{besoin_metier,niveau}')::smallint,
      (p_evaluation #>> '{adequation_dust,niveau}')::smallint,
      (p_evaluation #>> '{decideur_identifiable,niveau}')::smallint,
      (p_evaluation #>> '{preparation_numerique,niveau}')::smallint,
      (p_evaluation #>> '{capacite_pilote,niveau}')::smallint,p_evaluation
    from cabinet where p_statut = 'note'
    returning evaluations.cabinet_id,evaluations.score,evaluations.points_evalues
  )
  select cabinet.id,p_statut,resultat.score,resultat.points_evalues
  from cabinet left join resultat on resultat.cabinet_id = cabinet.id;
$$;

revoke execute on function
  public.crm_page_paris(), public.crm_importer_page_paris(integer,integer,jsonb),
  public.crm_prochain_cabinet(), public.crm_enregistrer_evaluation(uuid,text,text,text,jsonb)
from public, anon, authenticated;
grant execute on function
  public.crm_page_paris(), public.crm_importer_page_paris(integer,integer,jsonb),
  public.crm_prochain_cabinet(), public.crm_enregistrer_evaluation(uuid,text,text,text,jsonb)
to service_role;
