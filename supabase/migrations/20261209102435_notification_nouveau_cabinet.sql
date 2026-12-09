create function public.notifier_nouveau_cabinet()
returns trigger language plpgsql set search_path = '' as $$
begin
  perform pg_catalog.pg_notify('crm_nouveau_cabinet', pg_catalog.json_build_object('id', new.id)::text);
  return new;
end;
$$;

create trigger cabinets_notifier_insertion
after insert on public.cabinets
for each row when (new.statut_notation = 'a_noter')
execute function public.notifier_nouveau_cabinet();
