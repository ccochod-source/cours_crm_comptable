create or replace function public.crm_prochain_cabinet()
returns table (id uuid, nom text, siren text, ville text, site_web text, url_source_notation text, extrait_source_notation text, revision text)
language sql stable set search_path = '' as $$
  select c.id,c.nom,c.siren,c.ville,c.site_web,c.url_source_notation,c.extrait_source_notation,c.xmin::text
  from public.cabinets c where c.statut_notation='a_noter'
    and (c.enrichi_le is not null or c.siren is null or c.extrait_source_notation is not null)
    and coalesce(c.donnees_officielles->>'opposition_diffusion_commerciale','false') <> 'true'
  order by c.cree_le,c.id
$$;
