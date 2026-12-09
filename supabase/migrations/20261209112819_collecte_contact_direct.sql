alter table public.cabinets add column enrichi_le timestamptz;
alter table public.contacts add column url_source text;

create function public.crm_cabinet_a_enrichir()
returns table (id uuid, nom text, siren text, ville text)
language sql stable set search_path = '' as $$
  select c.id,c.nom,c.siren,c.ville from public.cabinets c
  where c.enrichi_le is null and c.statut_notation = 'a_noter'
    and c.siren is not null
    and coalesce(c.donnees_officielles->>'opposition_diffusion_commerciale','false') <> 'true'
  order by c.cree_le,c.id limit 1
$$;

create function public.crm_enregistrer_enrichissement(p_id uuid,p_site text,p_source text,p_extrait text,p_contact jsonb)
returns table (cabinet_id uuid, contact_enregistre boolean)
language sql set search_path = '' as $$
  with fiche as (
    update public.cabinets c set
      enrichi_le=now(),
      site_web=coalesce(c.site_web,p_site),
      url_source_notation=coalesce(c.url_source_notation,p_source),
      extrait_source_notation=coalesce(c.extrait_source_notation,p_extrait)
    where c.id=p_id and c.enrichi_le is null and c.statut_notation='a_noter'
    returning c.id
  ), contact as (
    insert into public.contacts as t (cabinet_id,nom,fonction,email_professionnel,telephone_professionnel,url_source)
    select fiche.id,p_contact->>'nom',p_contact->>'fonction',p_contact->>'email',p_contact->>'telephone',p_contact->>'source'
    from fiche
    where nullif(btrim(p_contact->>'nom'),'') is not null
      and nullif(btrim(p_contact->>'source'),'') is not null
      and (nullif(btrim(p_contact->>'email'),'') is not null or nullif(btrim(p_contact->>'telephone'),'') is not null)
      and not exists (
        select 1 from public.contacts t2 where t2.cabinet_id=fiche.id and nullif(p_contact->>'telephone','') is not null
        and regexp_replace(t2.telephone_professionnel,'[^0-9]','','g')=regexp_replace(p_contact->>'telephone','[^0-9]','','g')
      )
    on conflict (cabinet_id, lower(btrim(email_professionnel))) where email_professionnel is not null
    do update set url_source=coalesce(t.url_source,excluded.url_source)
    returning id
  )
  select fiche.id,exists(select 1 from contact) from fiche
$$;

create or replace function public.crm_prochain_cabinet()
returns table (id uuid, nom text, siren text, ville text, site_web text, url_source_notation text, extrait_source_notation text, revision text)
language sql stable set search_path = '' as $$
  select c.id,c.nom,c.siren,c.ville,c.site_web,c.url_source_notation,c.extrait_source_notation,c.xmin::text
  from public.cabinets c where c.statut_notation='a_noter'
    and (c.enrichi_le is not null or c.siren is null or c.extrait_source_notation is not null)
    and coalesce(c.donnees_officielles->>'opposition_diffusion_commerciale','false') <> 'true'
  order by c.cree_le,c.id limit 1
$$;

revoke execute on function public.crm_cabinet_a_enrichir(),public.crm_enregistrer_enrichissement(uuid,text,text,text,jsonb) from public,anon,authenticated;
grant execute on function public.crm_cabinet_a_enrichir(),public.crm_enregistrer_enrichissement(uuid,text,text,text,jsonb) to service_role;
