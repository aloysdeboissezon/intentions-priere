-- v47 : le rappel quotidien se choisit à 7 h, 13 h ou 20 h (heure de Paris) ; la barre « Participants » du tableau de bord.
-- Les codes d'accès ne sont jamais écrits ici (voir roles-admin.sql pour la manière de les changer).

alter table public.abonnements_rappel add column if not exists heure smallint not null default 7 check (heure in (7, 13, 20));

drop function if exists public.abonner_rappel(text, text, text);
create or replace function public.abonner_rappel(p_endpoint text, p_p256dh text, p_auth text, p_heure smallint default 7) returns void
language plpgsql security definer set search_path to '' as $$
begin
  if p_heure not in (7, 13, 20) then p_heure := 7; end if;
  insert into public.abonnements_rappel(endpoint, p256dh, auth, heure) values (p_endpoint, p_p256dh, p_auth, p_heure)
  on conflict (endpoint) do update set p256dh = excluded.p256dh, auth = excluded.auth, heure = excluded.heure;
end $$;
grant execute on function public.abonner_rappel(text, text, text, smallint) to anon, authenticated;

-- La fonction « rappels » tourne chaque heure ; elle n'écrit qu'aux abonnés dont l'heure choisie (Paris) est l'heure actuelle.
select cron.alter_job((select jobid from cron.job where jobname = 'rappel-quotidien'), schedule := '0 * * * *');

create or replace function public.admin_stats(p_code text) returns json
language plpgsql security definer set search_path to '' as $$
begin
  if public.code_role(p_code) is null then raise exception 'code invalide' using errcode = '28000'; end if;
  return (select json_build_object(
    'confiees', count(*),
    'prieres', coalesce(sum(prieres), 0),
    'participants', count(*) + coalesce(sum(prieres), 0),
    'confiants', count(distinct appareil),
    'grotte', count(*) filter (where lourdes),
    'deposees', count(*) filter (where depose_le is not null))
  from public.intentions where not masque);
end $$;
