-- Medical categories use the week's configured action IDs and report snapshots.
-- Keep the existing approved-report and manual-work aggregation and access checks.
CREATE OR REPLACE FUNCTION public.portal_weekly_category_leaderboard(start_date date, end_date date, category text)
RETURNS TABLE(place bigint, name text, total bigint)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = ''
AS $function$
 WITH rule AS (
  SELECT v.actions FROM public.portal_weekly_rule_versions v
  WHERE v.week_start <= start_date ORDER BY v.week_start DESC LIMIT 1
 ), configured AS (
  SELECT a->>'id' AS id FROM rule
  CROSS JOIN LATERAL jsonb_array_elements(rule.actions) a
  WHERE CASE category
   WHEN 'pmp' THEN lower(a->>'title') ~ '(\mпмп\M|перв[а-яё]*[[:space:]]+(медицинск[а-яё]*[[:space:]]+)?помощ)'
   WHEN 'vvk' THEN lower(a->>'title') ~ '(\mввк\M|военно[ -]врачебн[а-яё]*[[:space:]]+комисс)'
   WHEN 'recruitment' THEN lower(a->>'title') ~ 'призыв'
   ELSE false END
 ), totals AS (
  SELECT b.employee_id, b.name,
   sum(greatest(0,(i->>'count')::bigint))::bigint AS quantity
  FROM portal_private.portal_board_weekly_scores(start_date,end_date) b
  CROSS JOIN LATERAL jsonb_array_elements(b.items) i
  WHERE end_date=start_date+6 AND category IN ('pmp','vvk','recruitment')
   AND ((i->>'id') IN (SELECT id FROM configured) OR CASE category
    WHEN 'pmp' THEN lower(i->>'title') ~ '(\mпмп\M|перв[а-яё]*[[:space:]]+(медицинск[а-яё]*[[:space:]]+)?помощ)'
    WHEN 'vvk' THEN lower(i->>'title') ~ '(\mввк\M|военно[ -]врачебн[а-яё]*[[:space:]]+комисс)'
    WHEN 'recruitment' THEN lower(i->>'title') ~ 'призыв'
    ELSE false END)
  GROUP BY b.employee_id,b.name
 )
 SELECT rank() OVER (ORDER BY t.quantity DESC),t.name,t.quantity
 FROM totals t WHERE t.quantity>0 ORDER BY t.quantity DESC,t.name;
$function$;
REVOKE ALL ON FUNCTION public.portal_weekly_category_leaderboard(date,date,text) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.portal_weekly_category_leaderboard(date,date,text) TO authenticated;
NOTIFY pgrst, 'reload schema';
