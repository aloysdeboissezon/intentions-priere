-- Planification du rappel : la fonction est appelée chaque heure (le choix 7 h / 13 h / 20 h, heure de Paris, est trié dans la fonction : pas de souci d'heure d'été).
-- Remplacer <REF> par la référence du projet Supabase. Le jeton est lu dans config_push (jamais écrit ici).
select cron.schedule('rappel-quotidien', '0 * * * *', $$
  select net.http_post(
    url := 'https://<REF>.supabase.co/functions/v1/rappels',
    headers := jsonb_build_object('x-jeton', (select jeton from public.config_push), 'Content-Type', 'application/json'),
    body := '{}'::jsonb);
$$);
