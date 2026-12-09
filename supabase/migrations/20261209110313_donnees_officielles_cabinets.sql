alter table public.cabinets add column donnees_officielles jsonb not null default '{}'::jsonb;

create or replace function public.crm_importer_page_paris(p_page integer, p_page_suivante integer, p_cabinets jsonb)
returns table (page_traitee boolean, cabinets_ajoutes integer)
language sql set search_path = '' as $$
  with progression as (
    update public.collecte_cabinets
    set page = p_page_suivante, derniere_collecte_le = now()
    where source = 'api_recherche_entreprises_paris' and page = p_page
    returning source
  ), nouveaux as (
    insert into public.cabinets (nom, siren, ville, source_entree, donnees_officielles)
    select lead.nom, lead.siren, lead.ville, lead.source, coalesce(lead.donnees_officielles,'{}'::jsonb)
    from progression cross join jsonb_to_recordset(p_cabinets) as lead(nom text, siren text, ville text, source text, donnees_officielles jsonb)
    on conflict (siren) do nothing
    returning id
  )
  select exists(select 1 from progression), (select count(*)::int from nouveaux);
$$;
