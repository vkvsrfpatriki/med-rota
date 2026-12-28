-- Copy structure and behavior only; preserve all medical company records.

SET check_function_bodies = off;

CREATE SCHEMA IF NOT EXISTS portal_private;

ALTER TABLE public."portal_accounts" ADD COLUMN "request_rejected" boolean DEFAULT false NOT NULL;

ALTER TABLE public."portal_accounts" ADD COLUMN "auto_link_pending" boolean DEFAULT false NOT NULL;

ALTER TABLE public."portal_accounts" ADD COLUMN "staff_id" uuid;

CREATE TABLE public."portal_staff_cards" ("warnings" integer DEFAULT 0 NOT NULL, "vacation" text DEFAULT ''::text NOT NULL, "activity" text DEFAULT ''::text NOT NULL, "user_id" uuid NOT NULL, "joined_on" date);

CREATE TABLE public."portal_manual_staff" ("id" uuid DEFAULT gen_random_uuid() NOT NULL, "rank" text DEFAULT ''::text NOT NULL, "created_at" timestamp with time zone DEFAULT now() NOT NULL, "created_by" uuid DEFAULT auth.uid() NOT NULL, "warnings" integer DEFAULT 0 NOT NULL, "vacation" text DEFAULT ''::text NOT NULL, "activity" text DEFAULT ''::text NOT NULL, "service_status" text DEFAULT 'active'::text NOT NULL, "position" text NOT NULL, "joined_on" date, "full_name" text NOT NULL, "player_static" text NOT NULL);

CREATE TABLE public."portal_manual_activity" ("id" uuid DEFAULT gen_random_uuid() NOT NULL, "created_at" timestamp with time zone DEFAULT now() NOT NULL, "created_by" uuid DEFAULT auth.uid() NOT NULL, "delta" integer NOT NULL, "employee_id" uuid NOT NULL, "action_id" text NOT NULL, "week_start" date NOT NULL);

CREATE TABLE public."portal_manual_report_status" ("saved_at" timestamp with time zone DEFAULT now() NOT NULL, "saved_by" uuid DEFAULT auth.uid() NOT NULL, "employee_id" uuid NOT NULL, "week_start" date NOT NULL);

ALTER TABLE public."portal_manual_staff" ADD CONSTRAINT "portal_manual_staff_vacation_check" CHECK ((length(vacation) <= 1000));

ALTER TABLE public."portal_manual_staff" ADD CONSTRAINT "portal_manual_staff_activity_check" CHECK ((length(activity) <= 4000));

ALTER TABLE public."portal_staff_cards" ADD CONSTRAINT "portal_staff_cards_warnings_check" CHECK ((warnings >= 0));

ALTER TABLE public."portal_staff_cards" ADD CONSTRAINT "portal_staff_cards_vacation_check" CHECK ((length(vacation) <= 1000));

ALTER TABLE public."portal_staff_cards" ADD CONSTRAINT "portal_staff_cards_activity_check" CHECK ((length(activity) <= 4000));

ALTER TABLE public."portal_staff_cards" ADD CONSTRAINT "portal_staff_cards_pkey" PRIMARY KEY (user_id);

ALTER TABLE public."portal_staff_cards" ADD CONSTRAINT "portal_staff_cards_joined_on_check" CHECK ((joined_on <= CURRENT_DATE));

ALTER TABLE public."portal_manual_staff" ADD CONSTRAINT "portal_manual_staff_full_name_check" CHECK (((length(TRIM(BOTH FROM full_name)) >= 3) AND (length(TRIM(BOTH FROM full_name)) <= 100)));

ALTER TABLE public."portal_manual_staff" ADD CONSTRAINT "portal_manual_staff_position_check" CHECK (((length(TRIM(BOTH FROM "position")) >= 1) AND (length(TRIM(BOTH FROM "position")) <= 100)));

ALTER TABLE public."portal_manual_staff" ADD CONSTRAINT "portal_manual_staff_pkey" PRIMARY KEY (id);

ALTER TABLE public."portal_manual_activity" ADD CONSTRAINT "portal_manual_activity_week_start_check" CHECK ((EXTRACT(isodow FROM week_start) = (1)::numeric));

ALTER TABLE public."portal_manual_activity" ADD CONSTRAINT "portal_manual_activity_action_id_check" CHECK (((length(action_id) >= 1) AND (length(action_id) <= 100)));

ALTER TABLE public."portal_manual_activity" ADD CONSTRAINT "portal_manual_activity_delta_check" CHECK ((delta = ANY (ARRAY['-1'::integer, 1])));

ALTER TABLE public."portal_manual_activity" ADD CONSTRAINT "portal_manual_activity_pkey" PRIMARY KEY (id);

ALTER TABLE public."portal_manual_staff" ADD CONSTRAINT "manual_staff_static_required" CHECK (((player_static = TRIM(BOTH FROM player_static)) AND ((length(player_static) >= 1) AND (length(player_static) <= 40))));

ALTER TABLE public."portal_manual_staff" ADD CONSTRAINT "manual_staff_static_nonempty_normalized" CHECK ((length(regexp_replace(player_static, '[[:space:]-]'::text, ''::text, 'g'::text)) > 0));

ALTER TABLE public."portal_manual_staff" ADD CONSTRAINT "portal_manual_staff_warnings_check" CHECK ((warnings >= 0));

ALTER TABLE public."portal_manual_staff" ADD CONSTRAINT "portal_manual_staff_service_status_check" CHECK ((service_status = ANY (ARRAY['active'::text, 'vacation'::text, 'inactive'::text, 'intern'::text, 'dismissed'::text])));

ALTER TABLE public."portal_manual_report_status" ADD CONSTRAINT "portal_manual_report_status_week_start_check" CHECK ((EXTRACT(isodow FROM week_start) = (1)::numeric));

ALTER TABLE public."portal_manual_report_status" ADD CONSTRAINT "portal_manual_report_status_pkey" PRIMARY KEY (employee_id, week_start);

ALTER TABLE public."portal_accounts" ADD CONSTRAINT "portal_accounts_staff_id_key" UNIQUE (staff_id);

ALTER TABLE public."portal_accounts" ADD CONSTRAINT "vk_pending_card" CHECK (((NOT auto_link_pending) OR ((role IS NULL) AND (staff_id IS NOT NULL) AND (NOT request_rejected))));

ALTER TABLE public."portal_staff_cards" ADD CONSTRAINT "portal_staff_cards_user_id_fkey" FOREIGN KEY (user_id) REFERENCES portal_accounts(user_id) ON DELETE CASCADE;

ALTER TABLE public."portal_manual_activity" ADD CONSTRAINT "portal_manual_activity_employee_id_fkey" FOREIGN KEY (employee_id) REFERENCES portal_manual_staff(id);

ALTER TABLE public."portal_manual_report_status" ADD CONSTRAINT "portal_manual_report_status_employee_id_fkey" FOREIGN KEY (employee_id) REFERENCES portal_manual_staff(id);

ALTER TABLE public."portal_accounts" ADD CONSTRAINT "portal_accounts_staff_id_fkey" FOREIGN KEY (staff_id) REFERENCES portal_manual_staff(id);

ALTER TABLE public."portal_reports" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."portal_accounts" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."portal_profile_log" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."portal_notifications" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."portal_weekly_rates" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."portal_bonus_statements" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."portal_weekly_rule_versions" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."portal_payroll_rules" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."portal_payroll_weeks" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."portal_weekly_item_reviews" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."portal_payroll_transfers" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."portal_weekly_drafts" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."portal_staff_cards" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."portal_manual_staff" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."portal_manual_activity" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."portal_manual_report_status" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."portal_first_chief_setup" ENABLE ROW LEVEL SECURITY;

CREATE TABLE portal_private."vk_limits" ("bucket" text NOT NULL, "started" timestamp with time zone NOT NULL, "attempts" integer NOT NULL);

CREATE TABLE portal_private."vk_password_codes" ("target" uuid NOT NULL, "issuer" uuid NOT NULL, "static_key" text NOT NULL, "digest" bytea NOT NULL, "issued_at" timestamp with time zone DEFAULT now() NOT NULL, "consumed_at" timestamp with time zone);

CREATE TABLE portal_private."vk_photos" ("account" uuid NOT NULL, "approved" bytea, "pending" bytea, "rejected" boolean DEFAULT false NOT NULL, "revision" uuid DEFAULT gen_random_uuid() NOT NULL, "reviewed_by" uuid, "changed_at" timestamp with time zone DEFAULT now() NOT NULL);

CREATE TABLE portal_private."weekly_leaderboard_imports" ("week_start" date NOT NULL, "week_end" date NOT NULL, "name" text NOT NULL, "points" bigint NOT NULL, "category_counts" jsonb DEFAULT '{}'::jsonb NOT NULL);

ALTER TABLE portal_private."vk_limits" ADD CONSTRAINT "vk_limits_pkey" PRIMARY KEY (bucket);

ALTER TABLE portal_private."vk_password_codes" ADD CONSTRAINT "vk_password_codes_pkey" PRIMARY KEY (target);

ALTER TABLE portal_private."vk_photos" ADD CONSTRAINT "vk_photos_approved_check" CHECK ((octet_length(approved) <= 98304));

ALTER TABLE portal_private."vk_photos" ADD CONSTRAINT "vk_photos_pending_check" CHECK ((octet_length(pending) <= 98304));

ALTER TABLE portal_private."vk_photos" ADD CONSTRAINT "vk_photos_pkey" PRIMARY KEY (account);

ALTER TABLE portal_private."weekly_leaderboard_imports" ADD CONSTRAINT "weekly_leaderboard_imports_check" CHECK ((week_end = (week_start + 6)));

ALTER TABLE portal_private."weekly_leaderboard_imports" ADD CONSTRAINT "weekly_leaderboard_imports_name_check" CHECK ((btrim(name) <> ''::text));

ALTER TABLE portal_private."weekly_leaderboard_imports" ADD CONSTRAINT "weekly_leaderboard_imports_pkey" PRIMARY KEY (week_start, week_end, name);

ALTER TABLE portal_private."weekly_leaderboard_imports" ADD CONSTRAINT "weekly_leaderboard_imports_points_check" CHECK ((points >= 0));

ALTER TABLE portal_private."vk_password_codes" ADD CONSTRAINT "vk_password_codes_target_fkey" FOREIGN KEY (target) REFERENCES portal_accounts(user_id) ON DELETE CASCADE;

ALTER TABLE portal_private."vk_photos" ADD CONSTRAINT "vk_photos_account_fkey" FOREIGN KEY (account) REFERENCES portal_accounts(user_id) ON DELETE CASCADE;

ALTER TABLE portal_private."vk_limits" ENABLE ROW LEVEL SECURITY;

ALTER TABLE portal_private."vk_password_codes" ENABLE ROW LEVEL SECURITY;

ALTER TABLE portal_private."vk_photos" ENABLE ROW LEVEL SECURITY;

ALTER TABLE portal_private."weekly_leaderboard_imports" ENABLE ROW LEVEL SECURITY;

CREATE OR REPLACE FUNCTION public.portal_register_identity(player_name text, player_static text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$ begin if auth.uid() is null or length(trim(player_name)) not between 3 and 100 or trim(player_name) !~ '^[^[:space:]]+[[:space:]]+[^[:space:]]+$' or length(trim(player_static)) not between 1 and 40 then raise exception 'Invalid profile'; end if; update public.portal_accounts set game_name=trim(player_name),game_static=trim(player_static) where user_id=auth.uid() and role is null; if not found then raise exception 'Account unavailable'; end if; end; $function$
;

CREATE OR REPLACE FUNCTION public.portal_register_account()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare s text:=trim(new.raw_app_meta_data->>'vk_static'); n text:=trim(new.raw_app_meta_data->>'vk_name');
begin
 if s is null then
  insert into public.portal_accounts(user_id,email) values(new.id,new.email);
 else
  if public.vk_key(s) is null or length(s)>40 or n is null or length(n) not between 3 and 100 then raise exception 'Invalid application'; end if;
  insert into public.portal_accounts(user_id,email,game_static,game_name) values(new.id,new.email,s,n);
  insert into public.portal_notifications(recipient_id,kind,related_account_id)
   select user_id,'role_pending',new.id from public.portal_accounts where role in ('commissioner','deputy');
 end if;
 return new;
end $function$
;

CREATE OR REPLACE FUNCTION public.portal_save_profile(target_user uuid, player_name text, player_rank text, player_static text, player_position text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
 actor uuid := auth.uid();
 prior jsonb;
 updated jsonb;
begin
 if actor is null or not exists (
  select 1 from public.portal_accounts where user_id = actor and role is not null
 ) or (target_user is distinct from actor and not public.portal_is_leader()) then
  raise exception 'Profile editing is not permitted' using errcode = '42501';
 end if;
 player_name := trim(coalesce(player_name, ''));
 player_rank := trim(coalesce(player_rank, ''));
 player_static := trim(coalesce(player_static, ''));
 player_position := trim(coalesce(player_position, ''));
 if char_length(player_name) not between 1 and 100 or
    char_length(player_rank) > 80 or
    char_length(player_static) not between 1 and 40 or char_length(player_position) > 100 then
  raise exception 'Invalid profile fields' using errcode = '22023';
 end if;
 select jsonb_build_object('name',game_name,'rank',game_rank,'static',game_static,'position',game_position)
 into prior from public.portal_accounts where user_id=target_user and role is not null
  and (target_user=actor or public.portal_role_level(role) <
    (select public.portal_role_level(a.role) from public.portal_accounts a where a.user_id=actor))
 for update;
 if not found then raise exception 'Profile not found'; end if;
 if target_user=actor and not public.portal_is_leader() then
  player_rank := prior->>'rank';
 end if;
 updated := jsonb_build_object('name',player_name,'rank',player_rank,'static',player_static,'position',player_position);
 if prior = updated then return; end if;
 update public.portal_accounts set game_name=player_name, game_rank=player_rank,
  game_static=player_static, game_position=player_position where user_id=target_user;
 insert into public.portal_profile_log(target_id,editor_id,previous_values,new_values) values (target_user,actor,prior,updated);
end;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_remove_report(report_id uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 if not public.portal_is_leader() then
  raise exception 'Report deletion is not permitted' using errcode = '42501';
 end if;
 update public.portal_reports set deleted_at=now(), deleted_by=auth.uid()
 where id=report_id and deleted_at is null;
 return found;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_notify_report()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 insert into public.portal_notifications(recipient_id,kind,related_report_id)
 select user_id,new.kind,new.id from public.portal_accounts where role in ('chief_of_staff','deputy_chief_of_staff','commissioner','deputy');
 return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_notify_role()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 if new.role is not null and new.role is distinct from old.role then
  insert into public.portal_notifications(recipient_id,kind) values(new.user_id,'role');
 end if;
 return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_role_directory()
 RETURNS TABLE(user_id uuid, staff_role text, game_name text, game_static text, game_rank text, discord_name text, discord_id text, last_sign_in timestamp with time zone)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select a.user_id,a.role,a.game_name,a.game_static,a.game_rank,
 left(coalesce(i.identity_data->>'full_name',i.identity_data->>'name',i.identity_data->>'preferred_username','Пользователь'),100),
 i.provider_id,u.last_sign_in_at
 from public.portal_accounts a join auth.users u on u.id=a.user_id
 left join lateral (select x.identity_data,x.provider_id from auth.identities x where x.user_id=u.id and x.provider='discord' order by x.created_at limit 1) i on true
 where u.confirmed_at is not null and ((select public.portal_is_leader()) or (select public.portal_can_set_first_chief()))
 order by a.role is not null, u.last_sign_in_at desc nulls last, a.user_id;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_review_report(report_id uuid, decision text)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 if not public.portal_is_leader() then
  raise exception 'Report review is not permitted' using errcode='42501';
 end if;
 if decision is null or decision not in ('approved','rejected') then
  raise exception 'Invalid decision' using errcode='22023';
 end if;
 update public.portal_reports set review_status=decision,reviewed_by=auth.uid(),reviewed_at=now()
 where id=report_id and deleted_at is null and review_status='pending';
 return found;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_change_staff_rank(target_user uuid, target_rank text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
 actor uuid := auth.uid();
 actor_role text;
 prior jsonb;
begin
 select role into actor_role from public.portal_accounts where user_id=actor and role in ('chief_of_staff','deputy_chief_of_staff','commissioner','deputy') for share;
 if not found then raise exception 'Rank editing is not permitted' using errcode='42501'; end if;
 if target_rank is null or target_rank not in ('Рядовой','Ефрейтор','Младший сержант','Сержант','Старший сержант','Старшина','Прапорщик','Старший прапорщик','Младший лейтенант','Лейтенант','Старший лейтенант','Капитан','Майор','Подполковник') then
  raise exception 'Invalid rank' using errcode='22023';
 end if;
 select jsonb_build_object('name',game_name,'rank',game_rank,'static',game_static,'position',game_position)
 into prior from public.portal_accounts
 where user_id=target_user and role is not null and (
  target_user=actor or public.portal_role_level(role) < public.portal_role_level(actor_role)
 ) for update;
 if not found then raise exception 'Rank editing is not permitted' using errcode='42501'; end if;
 if prior->>'rank'=target_rank then return; end if;
 update public.portal_accounts set game_rank=target_rank where user_id=target_user;
 insert into public.portal_profile_log(target_id,editor_id,previous_values,new_values)
 values(target_user,actor,prior,jsonb_set(prior,'{rank}',to_jsonb(target_rank)));
end;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_save_signature(signature_png text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
 actor uuid := auth.uid();
begin
 if actor is null then
  raise exception 'Signature access denied' using errcode = '42501';
 end if;

 update public.portal_accounts as account
 set signature_png = $1
 where account.user_id = actor and account.role is not null;

 if not found then
  raise exception 'Signature access denied' using errcode = '42501';
 end if;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_bonus_statement_roster(start_date date, end_date date)
 RETURNS TABLE(employee_name text, submitted boolean, points bigint, report_id uuid, review_status text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select coalesce(nullif(a.game_name,''),nullif(u.raw_user_meta_data->>'name',''),'Имя не указано'),
 r.id is not null,r.weekly_points,r.id,r.review_status
 from public.portal_accounts a join auth.users u on u.id=a.user_id
 left join lateral (
 select id,weekly_points,review_status from public.portal_reports
 where author_id=a.user_id and kind='weekly' and deleted_at is null
 and week_start=start_date and week_end=end_date and review_status='approved'
 order by created_at desc,id desc limit 1
 ) r on true
 where a.role in ('employee','senior_staff','deputy','commissioner','deputy_head_ok','deputy_head_op','head_ok','head_op')
 and (select public.portal_is_leader())
 order by a.game_name,a.user_id;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_review_report_with_reason(report_id uuid, decision text, reason text)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 if decision='rejected' and coalesce(length(trim(reason)),0) not between 1 and 500 then
  raise exception 'Rejection reason required' using errcode='22023';
 end if;
 if not public.portal_review_report(report_id,decision) then return false; end if;
 update public.portal_reports set review_reason=case when decision='rejected' then trim(reason) end
 where id=report_id;
 return true;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_weekly_submission_roster(start_date date, end_date date)
 RETURNS TABLE(employee_id uuid, employee_name text, employee_static text, report_id uuid, report_created_at timestamp with time zone, report_status text, report_points bigint, approved_id uuid, approved_created_at timestamp with time zone, approved_points bigint)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select a.user_id, coalesce(nullif(trim(a.game_name),''), nullif(trim(u.raw_user_meta_data->>'name'),''), 'Имя не указано'),
 a.game_static, latest.id, latest.created_at, latest.review_status, latest.weekly_points,
 approved.id, approved.created_at, approved.weekly_points
 from public.portal_accounts a join auth.users u on u.id=a.user_id
 left join lateral (
  select r.id,r.created_at,r.review_status,r.weekly_points from public.portal_reports r
  where r.author_id=a.user_id and r.kind='weekly' and r.deleted_at is null
   and r.week_start=start_date and r.week_end=end_date
  order by r.created_at desc,r.id desc limit 1
 ) latest on true
 left join lateral (
  select r.id,r.created_at,r.weekly_points from public.portal_reports r
  where r.author_id=a.user_id and r.kind='weekly' and r.deleted_at is null and r.review_status='approved'
   and r.week_start=start_date and r.week_end=end_date
  order by r.created_at desc,r.id desc limit 1
 ) approved on true
 where a.role is not null and (select public.portal_is_leader())
 order by a.game_name,a.user_id;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_send_weekly_reminders(start_date date, recipients uuid[])
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare sent integer;
begin
 if not public.portal_is_leader() then raise exception 'Access denied' using errcode='42501';end if;
 if start_date is null or extract(isodow from start_date)<>1 then raise exception 'Invalid week';end if;
 insert into public.portal_notifications(recipient_id,kind,reminder_week)
 select r.employee_id,'weekly_reminder',start_date
 from public.portal_weekly_submission_roster(start_date,start_date+6) r
 join public.portal_accounts a on a.user_id=r.employee_id
 where r.report_id is null and a.role in ('employee','senior_staff','deputy','commissioner','deputy_head_ok','deputy_head_op','head_ok','head_op') and r.employee_id=any(recipients)
 on conflict (recipient_id,reminder_week) where kind='weekly_reminder' do nothing;
 get diagnostics sent = row_count;
 return sent;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_submit_weekly_with_form(report_id uuid, report_body text, report_pdf text, start_date date, end_date date, actions jsonb, form_data jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 perform public.portal_submit_weekly(report_id,report_body,report_pdf,start_date,end_date,actions);

 update public.portal_reports as report
 set form_data = $7
 where report.id = report_id and report.author_id = auth.uid()
  and report.kind = 'weekly' and report.form_data is null;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_withdraw_weekly_report(report_id uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
 actor uuid := auth.uid();
begin
 if actor is null then return false; end if;

 update public.portal_reports as report
 set deleted_at = now(), deleted_by = actor
 where report.id = report_id
   and report.author_id = actor
   and report.kind = 'weekly'
   and report.review_status = 'pending'
   and report.deleted_at is null
   and exists (select 1 from public.portal_accounts where user_id = actor and role is not null);

 if not found then return false; end if;

 delete from public.portal_notifications
 where related_report_id = report_id and kind = 'weekly';
 return true;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_bonus_statement_details(start_date date, end_date date)
 RETURNS TABLE(employee_name text, submitted boolean, points bigint, report_id uuid, review_status text, latest_status text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select coalesce(nullif(a.game_name,''),nullif(u.raw_user_meta_data->>'name',''),'Имя не указано'),
 r.id is not null,r.weekly_points,r.id,r.review_status,latest.review_status
 from public.portal_accounts a join auth.users u on u.id=a.user_id
 left join lateral (
 select id,weekly_points,review_status from public.portal_reports
 where author_id=a.user_id and kind='weekly' and deleted_at is null
 and week_start=start_date and week_end=end_date and review_status='approved'
 order by created_at desc,id desc limit 1
 ) r on true
 left join lateral (
 select x.review_status from public.portal_reports x
 where x.author_id=a.user_id and x.kind='weekly' and x.deleted_at is null
 and x.week_start=start_date and x.week_end=end_date
 order by x.created_at desc,x.id desc limit 1
 ) latest on true
 where a.role in ('employee','senior_staff','deputy','commissioner','deputy_head_ok','deputy_head_op','head_ok','head_op')
 and (select public.portal_is_leader())
 order by a.game_name,a.user_id;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_bonus_statement_for_export(start_date date, end_date date)
 RETURNS TABLE(employee_name text, submitted boolean, points bigint, report_id uuid, review_status text, latest_status text, employee_static text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select coalesce(nullif(a.game_name,''),nullif(u.raw_user_meta_data->>'name',''),'Имя не указано'),
 r.id is not null,r.weekly_points,r.id,r.review_status,latest.review_status,a.game_static
 from public.portal_accounts a join auth.users u on u.id=a.user_id
 left join lateral (
 select id,weekly_points,review_status from public.portal_reports
 where author_id=a.user_id and kind='weekly' and deleted_at is null
 and week_start=start_date and week_end=end_date and review_status='approved'
 order by created_at desc,id desc limit 1
 ) r on true
 left join lateral (
 select x.review_status from public.portal_reports x
 where x.author_id=a.user_id and x.kind='weekly' and x.deleted_at is null
 and x.week_start=start_date and x.week_end=end_date
 order by x.created_at desc,x.id desc limit 1
 ) latest on true
 where a.role in ('employee','senior_staff','deputy','commissioner','deputy_head_ok','deputy_head_op','head_ok','head_op')
 and (select public.portal_is_leader())
 order by a.game_name,a.user_id;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_submit_weekly(report_id uuid, report_body text, report_pdf text, start_date date, end_date date, actions jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
 actor uuid := auth.uid();
 points bigint;
 breakdown jsonb;
 rank_name text;
 rules jsonb;
begin
 select regexp_replace(translate(lower(trim(game_rank)), '‐‑–—', '----'), '[[:space:]]+', ' ', 'g') into rank_name from public.portal_accounts where user_id=actor and role is not null;
 if not found then raise exception 'Access denied' using errcode='42501'; end if;
 if exists(select 1 from public.portal_reports where id=report_id and author_id=actor and kind='weekly') then return; end if;
 if start_date is null or end_date is distinct from start_date+6 or extract(isodow from start_date)<>1 or
 jsonb_typeof(actions) is distinct from 'object' then raise exception 'Invalid weekly report' using errcode='22023'; end if;
 rules := public.portal_weekly_rules_snapshot(start_date)->'actions';
 if exists(select 1 from jsonb_each_text(actions) j left join jsonb_to_recordset(rules) as r(id text, rate int, senior boolean) on r.id=j.key
 where r.id is null or j.value is null or j.value !~ '^[1-9][0-9]{0,5}$' or
 (r.senior and not coalesce(rank_name in ('капитан','майор','подполковник','полковник','генерал-майор','генерал-лейтенант','генерал-полковник','генерал армии','маршал российской федерации'),false))) then
 raise exception 'Invalid action or rank' using errcode='22023'; end if;
 select coalesce(sum(j.value::bigint*r.rate),0),coalesce(jsonb_agg(jsonb_build_object('id',r.id,'title',r.title,'count',j.value::integer,'points',j.value::bigint*r.rate) order by r.title),'[]')
 into points,breakdown from jsonb_each_text(actions) j join jsonb_to_recordset(rules) as r(id text, title text, rate int) on r.id=j.key;
 insert into public.portal_reports(id,author_id,kind,body,pdf_base64,week_start,week_end,weekly_points,weekly_breakdown)
 values(report_id,actor,'weekly',report_body,report_pdf,start_date,end_date,points,breakdown);
end;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_weekly_rules_snapshot(for_week date)
 RETURNS jsonb
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
 select jsonb_build_object('revision',revision,'minimum',minimum,'target',target,'actions',actions)
 from public.portal_weekly_rule_versions
 where week_start <= for_week
 order by week_start desc limit 1
$function$
;

CREATE OR REPLACE FUNCTION public.portal_report_rules()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 if not exists (select 1 from public.portal_accounts where user_id=auth.uid() and role is not null) then
  raise exception 'Access denied' using errcode='42501';
 end if;
 return (select jsonb_agg(to_jsonb(v) order by week_start desc) from public.portal_weekly_rule_versions v);
end;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_can_set_first_chief()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select exists (select 1 from public.portal_first_chief_setup where owner_id=(select auth.uid()))
   and not exists (select 1 from public.portal_accounts where role in ('chief_of_staff','deputy_chief_of_staff','commissioner','deputy'))
$function$
;

CREATE OR REPLACE FUNCTION public.portal_submit_weekly_configured(report_id uuid, report_body text, report_pdf text, start_date date, end_date date, actions jsonb, form_data jsonb, rules_revision uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare entered jsonb := form_data#>'{entries,thanks,thanksPoints}'; rate integer; submitted_count text;
begin
 perform pg_advisory_xact_lock_shared(710021);
 if not exists(select 1 from public.portal_reports where id=report_id and author_id=auth.uid() and kind='weekly')
   and (public.portal_weekly_rules_snapshot(start_date)->>'revision')::uuid is distinct from rules_revision then
  raise exception 'Rules changed' using errcode='40001';
 end if;
 if entered is not null and not exists(select 1 from public.portal_reports r where r.id=report_id and r.author_id=auth.uid() and r.kind='weekly') then
  perform pg_advisory_xact_lock_shared(710061);
  rate := public.portal_thanks_rate(start_date);
  submitted_count := coalesce(actions->>'thanks','0');
  if not public.portal_payroll_uint(entered,1000000::bigint * rate - 1) or submitted_count !~ '^[0-9]{1,6}$' then
   raise exception 'Invalid commendation points' using errcode='22023';
  end if;
  if (entered::text)::bigint / rate <> submitted_count::integer then
   raise exception 'Commendation rate changed' using errcode='40001';
  end if;
 end if;
 perform public.portal_submit_weekly_with_form(report_id,report_body,report_pdf,start_date,end_date,actions,form_data);
end;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_save_report_rules(expected_revision uuid, new_minimum integer, new_target integer, new_actions jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
 monday date := date_trunc('week', now() at time zone 'Europe/Minsk')::date;
 current_rules jsonb;
 cleaned jsonb;
begin
 if not public.portal_is_leader() then raise exception 'Access denied' using errcode='42501'; end if;
 perform pg_advisory_xact_lock(710021);
 current_rules := public.portal_weekly_rules_snapshot(monday);
 if (current_rules->>'revision')::uuid is distinct from expected_revision then
  raise exception 'Rules changed' using errcode='40001';
 end if;
 if new_minimum is null or new_target is null or new_minimum not between 0 and 1000000
    or new_target not between new_minimum and 1000000 or jsonb_typeof(new_actions) is distinct from 'array' then
  raise exception 'Invalid thresholds or actions' using errcode='22023';
 end if;
 if jsonb_array_length(new_actions) not between 1 and 150 or exists (
  select 1 from jsonb_array_elements(new_actions) as e(item)
  where jsonb_typeof(item) is distinct from 'object'
    or coalesce(item->>'id','') !~ '^[A-Za-z0-9-]{1,60}$'
    or char_length(trim(coalesce(item->>'title',''))) not between 1 and 160
    or jsonb_typeof(item->'senior') is distinct from 'boolean'
    or coalesce(item->>'category','') not in ('0','1')
    or coalesce(item->>'rate','') !~ '^[0-9]{1,5}$'
 ) then raise exception 'Invalid action settings' using errcode='22023'; end if;
 if exists (select 1 from jsonb_array_elements(new_actions) e(item) group by item->>'id' having count(*) > 1)
    then raise exception 'Duplicate actions' using errcode='22023'; end if;
 select jsonb_agg(jsonb_build_object('id',item->>'id','title',trim(item->>'title'),
  'rate',(item->>'rate')::int,'senior',(item->>'senior')::boolean,'category',(item->>'category')::int)
  order by ord)
 into cleaned from jsonb_array_elements(new_actions) with ordinality e(item,ord);
 insert into public.portal_weekly_rule_versions(week_start, minimum, target, actions)
 values(monday, new_minimum, new_target, cleaned)
 on conflict (week_start) do update set minimum=excluded.minimum,target=excluded.target,
 actions=excluded.actions,revision=gen_random_uuid();
end;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_manage_profiles()
 RETURNS TABLE(user_id uuid, discord_name text, game_name text, game_rank text, game_static text, game_position text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select a.user_id, left(coalesce(nullif(trim(u.raw_user_meta_data->>'full_name'),''),
 nullif(trim(u.raw_user_meta_data->>'name'),''), nullif(trim(u.raw_user_meta_data->>'preferred_username'),''), 'Discord'),80),
 a.game_name,a.game_rank,a.game_static,a.game_position
 from public.portal_accounts a join auth.users u on u.id=a.user_id
 where a.role is not null and public.portal_is_leader()
 and (a.user_id=(select auth.uid()) or public.portal_role_level(a.role) <
      (select public.portal_role_level(actor.role) from public.portal_accounts actor where actor.user_id=(select auth.uid())))
 order by a.game_name,a.user_id;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_bonus_roster(start_date date, end_date date)
 RETURNS TABLE(employee_name text, submitted boolean, points bigint)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select coalesce(nullif(a.game_name,''),nullif(u.raw_user_meta_data->>'name',''),'Имя не указано'),
 r.id is not null,r.weekly_points
 from public.portal_accounts a join auth.users u on u.id=a.user_id
 left join lateral (
 select id,weekly_points from public.portal_reports
 where author_id=a.user_id and kind='weekly' and deleted_at is null
 and week_start=start_date and week_end=end_date
 order by created_at desc,id desc limit 1
 ) r on true
 where a.role in ('employee','senior_staff','deputy','commissioner','deputy_head_ok','deputy_head_op','head_ok','head_op')
 and (select public.portal_is_leader())
 order by a.game_name,a.user_id;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_payroll_uint(value jsonb, maximum bigint)
 RETURNS boolean
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
 select case when jsonb_typeof(value) = 'number' and value::text ~ '^[0-9]{1,10}$'
             then (value::text)::bigint <= maximum else false end;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_payroll_week(selected_week date, settings_only boolean DEFAULT false)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare settings jsonb; week_data jsonb; people jsonb; archived jsonb;
begin
 if not public.portal_is_leader() then raise exception 'Leadership required' using errcode='42501'; end if;
 if selected_week is null or extract(isodow from selected_week) <> 1 then raise exception 'Select a Monday' using errcode='22023'; end if;

 select to_jsonb(p) into settings from public.portal_payroll_rules p where p.week_start <= selected_week order by p.week_start desc limit 1;
 if settings_only then return jsonb_build_object('rules',settings); end if;
 select to_jsonb(w) into week_data from public.portal_payroll_weeks w where w.week_start = selected_week;
 select coalesce(jsonb_agg(jsonb_build_object(
   'id', e.employee_id, 'name',e.employee_name,'static',e.employee_static,'role',a.role,
   'reportId',e.report_id,'status',e.report_status,'submitted',coalesce(latest.submitted_for_deadline_at,e.report_created_at),'points',e.report_points,
   'approvedId',e.approved_id,'approvedAt',coalesce(r.submitted_for_deadline_at,e.approved_created_at),'approvedPoints',e.approved_points,
   'items',r.weekly_breakdown,'review', ir.items
 ) order by e.employee_name,e.employee_id),'[]'::jsonb) into people
 from public.portal_weekly_submission_roster(selected_week,selected_week+6) e
 join public.portal_accounts a on a.user_id=e.employee_id
 left join public.portal_reports latest on latest.id=e.report_id
 left join public.portal_reports r on r.id=e.approved_id
 left join public.portal_weekly_item_reviews ir on ir.report_id=r.id;


 if selected_week>=date '2026-11-30' then
 with manual as (
  select * from public.portal_manual_weekly_scores(selected_week)
 ), roster as (
  select * from public.portal_weekly_submission_roster(selected_week,selected_week+6)
 )
 select coalesce(jsonb_agg(jsonb_build_object(
 'id',m.employee_id,'name',m.name,'static',m.player_static,
 'role',case when s.position in ('employee','senior_staff','deputy','commissioner','deputy_head_ok','deputy_head_op','head_ok','head_op','deputy_chief_of_staff','chief_of_staff') then s.position else 'employee' end,
 'reportId',e.report_id,
 'status',coalesce(e.report_status,case when m.points>0 then 'approved' else 'missing' end),
 'submitted',coalesce(latest.submitted_for_deadline_at,e.report_created_at),
 'points',e.report_points,
 'approvedId',e.approved_id,
 'approvedAt',coalesce(r.submitted_for_deadline_at,e.approved_created_at),
 'approvedPoints',m.points+coalesce(e.approved_points,0),
 'items',m.items,'review',null,'manual',true,'combined',true,
 'manualPoints',m.points,'manualItems',m.items,
 'reportPoints',coalesce(e.approved_points,0),'reportItems',coalesce(r.weekly_breakdown,'[]'::jsonb),'reportReview',ir.items
 ) order by m.name,m.employee_id),'[]'::jsonb) into people
 from manual m join public.portal_manual_staff s on s.id=m.employee_id
 left join public.portal_accounts a on a.staff_id=m.employee_id and a.role is not null and not a.auto_link_pending and not a.request_rejected
 left join roster e on e.employee_id=a.user_id
 left join public.portal_reports latest on latest.id=e.report_id
 left join public.portal_reports r on r.id=e.approved_id
 left join public.portal_weekly_item_reviews ir on ir.report_id=r.id;
 end if;

 select coalesce(jsonb_agg(jsonb_build_object('id',r.id,'name',a.game_name,'deletedAt',r.deleted_at,'status',r.review_status)
   order by r.deleted_at desc),'[]'::jsonb) into archived
 from public.portal_reports r left join public.portal_accounts a on a.user_id=r.author_id
 where r.kind='weekly' and r.week_start=selected_week and r.deleted_at is not null;
 return jsonb_build_object('rules',settings,'week',week_data,'people',people,'archive',archived);
end;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_save_payroll_week(selected_week date, expected_revision uuid, new_fund bigint, new_note text, new_adjustments jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare active_revision uuid; row_data record; field text;
begin
 if not public.portal_is_leader() then raise exception 'Leadership required' using errcode='42501'; end if;
 if selected_week is null or extract(isodow from selected_week) <> 1 or new_fund is null or new_fund not between 0 and 1000000000
    or new_note is null or length(new_note) > 1000 or jsonb_typeof(new_adjustments) is distinct from 'object'
    or octet_length(new_adjustments::text) > 500000 then raise exception 'Invalid payroll data' using errcode='22023'; end if;
 for row_data in select * from jsonb_each(new_adjustments) loop
  if row_data.key !~ '^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$' then raise exception 'Invalid employee' using errcode='22023'; end if;
  foreach field in array array['award','senior','budget'] loop
   if not public.portal_payroll_uint(row_data.value->field,1000000000) then raise exception 'Invalid bonus' using errcode='22023'; end if;
  end loop;
 end loop;
 perform pg_advisory_xact_lock(710062, selected_week - date '2000-01-01');
 select w.revision into active_revision from public.portal_payroll_weeks w where w.week_start = selected_week;
 if active_revision is distinct from expected_revision then raise exception 'Payroll week has changed' using errcode='40001'; end if;
 insert into public.portal_payroll_weeks(week_start,fund,note,adjustments,updated_by)
 values(selected_week,new_fund,new_note,new_adjustments,auth.uid())
 on conflict(week_start) do update set revision=gen_random_uuid(),fund=excluded.fund,note=excluded.note,
 adjustments=excluded.adjustments,updated_by=excluded.updated_by,updated_at=now();
end;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_payroll_deadline(selected_week date)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select jsonb_build_object('day',p.settings->'deadlineDay','hour',p.settings->'deadlineHour','minute',coalesce(p.settings->'deadlineMinute','0'::jsonb))
 from public.portal_payroll_rules p where p.week_start<=selected_week and auth.uid() is not null
 order by p.week_start desc limit 1
$function$
;

CREATE OR REPLACE FUNCTION public.portal_payroll_overview(selected_week date)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare overview jsonb; names jsonb; transferred bigint; balance bigint;
begin
 overview := public.portal_payroll_week(selected_week,false);
 select coalesce(jsonb_object_agg(r.id,coalesce(nullif(left(trim(r.form_data#>>'{fields,recipient}'),160),''),'Военному комиссару')),'{}'::jsonb)
 into names
 from public.portal_reports r
 join jsonb_array_elements(overview->'people') entry on r.id=(entry->>'reportId')::uuid;
 select t.amount into transferred from public.portal_payroll_transfers t where t.week_start=selected_week;
 select coalesce((select sum(amount) from public.portal_payroll_transfers),0)
       - coalesce((select sum((a.value->>'budget')::bigint)
         from public.portal_payroll_weeks w cross join lateral jsonb_each(w.adjustments) a),0) into balance;
 return overview || jsonb_build_object('recipients',names,'transfer',transferred,'balance',balance,'stamp',md5(overview::text));
end;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_transfer_payroll_remainder(selected_week date, expected_stamp text, expected_transfer bigint, remainder bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare overview jsonb; deadline timestamp; settings jsonb;
begin
 if not public.portal_is_leader() then raise exception 'Leadership required' using errcode='42501'; end if;
 if selected_week is null or extract(isodow from selected_week) <> 1 or remainder is null or remainder not between 0 and 1000000000 then
  raise exception 'Invalid transfer' using errcode='22023';
 end if;
 perform pg_advisory_xact_lock(710062, selected_week - date '2000-01-01');
 overview := public.portal_payroll_overview(selected_week);
 settings := overview#>'{rules,settings}';
 deadline := selected_week + make_interval(days=>coalesce((settings->>'deadlineDay')::int,6),hours=>coalesce((settings->>'deadlineHour')::int,19),mins=>coalesce((settings->>'deadlineMinute')::int,0),secs=>case when coalesce((settings->>'deadlineMinute')::int,0)>0 then 59.999 else 0 end);
 if now() <= (deadline at time zone 'Europe/Moscow') or overview#>>'{week,fund}' is null
    or remainder > (overview#>>'{week,fund}')::bigint then raise exception 'Transfer is not available' using errcode='22023'; end if;
 if expected_stamp is distinct from overview->>'stamp' or expected_transfer is distinct from (overview->>'transfer')::bigint then
  raise exception 'Payroll changed' using errcode='40001';
 end if;
 if exists (
  select 1 from jsonb_array_elements(overview->'people') p
  where p->>'status'='pending' and (p->>'submitted')::timestamptz <= (deadline at time zone 'Europe/Moscow')
 ) then raise exception 'Review all reports first' using errcode='22023'; end if;
 insert into public.portal_payroll_transfers(week_start,amount,updated_by) values(selected_week,remainder,auth.uid())
 on conflict(week_start) do update set amount=excluded.amount,updated_by=excluded.updated_by,updated_at=now();
end;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_get_weekly_draft(account_id uuid, draft_id text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 if account_id is null or account_id is distinct from auth.uid() or not exists
  (select 1 from public.portal_accounts a where a.user_id=account_id and a.role is not null)
 then raise exception 'Draft access denied' using errcode='42501'; end if;
 return (select jsonb_build_object('revision',d.revision,'draft',d.draft)
  from public.portal_weekly_drafts d where d.owner_id=account_id and d.draft_key=draft_id);
end;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_save_weekly_draft(account_id uuid, draft_id text, expected_revision uuid, payload jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare new_revision uuid;
begin
 if account_id is null or account_id is distinct from auth.uid() or not exists
  (select 1 from public.portal_accounts a where a.user_id=account_id and a.role is not null)
 then raise exception 'Draft access denied' using errcode='42501'; end if;
 if draft_id is null or draft_id !~ '^([0-9]{4}-[0-9]{2}-[0-9]{2}|correction\.[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12})$'
    or jsonb_typeof(payload->'fields') is distinct from 'object'
    or jsonb_typeof(payload->'entries') is distinct from 'object'
    or octet_length(payload::text)>1000000
 then raise exception 'Invalid draft' using errcode='22023'; end if;
 if expected_revision is null then
  insert into public.portal_weekly_drafts(owner_id,draft_key,draft)
  values(account_id,draft_id,payload) on conflict do nothing returning revision into new_revision;
 else
  update public.portal_weekly_drafts d set draft=payload,revision=gen_random_uuid(),updated_at=now()
  where d.owner_id=account_id and d.draft_key=draft_id and d.revision=expected_revision
  returning revision into new_revision;
 end if;
 return new_revision;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_submit_weekly_correction(report_id uuid, source_id uuid, report_body text, report_pdf text, start_date date, end_date date, actions jsonb, form_data jsonb, rules_revision uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare original public.portal_reports%rowtype;
begin
 if auth.uid() is null or not exists(select 1 from public.portal_accounts a where a.user_id=auth.uid() and a.role is not null)
 then raise exception 'Access denied' using errcode='42501'; end if;
 select r.* into original from public.portal_reports r
 where r.id=source_id and r.author_id=auth.uid() and r.kind='weekly' and r.deleted_at is null for update;
 if not found or original.week_start is distinct from start_date or original.week_end is distinct from end_date
 then raise exception 'Invalid source report' using errcode='22023'; end if;
 if exists(select 1 from public.portal_reports r where r.id=report_id and r.resubmission_of=source_id and r.author_id=auth.uid()) then return; end if;
 if exists(select 1 from public.portal_reports r where r.id=report_id) then raise exception 'Invalid correction id' using errcode='22023';end if;
 if original.review_status <> 'rejected' and (
  original.review_status <> 'approved' or not exists (
   select 1 from public.portal_weekly_item_reviews ir
   cross join lateral jsonb_array_elements(ir.items) with ordinality as reviewed(item,n)
   where ir.report_id=source_id and ((reviewed.item->>'count')::int < (original.weekly_breakdown->((reviewed.n-1)::int)->>'count')::int
    or nullif(trim(reviewed.item->>'note'),'') is not null)
  )
 ) then raise exception 'No correction requested' using errcode='22023'; end if;
 if exists(select 1 from public.portal_reports r where r.author_id=original.author_id and r.kind='weekly' and r.week_start=start_date
     and r.deleted_at is null and r.resubmission_of=source_id)
 then raise exception 'A corrected report already exists' using errcode='55000'; end if;
 perform public.portal_submit_weekly_configured(report_id,report_body,report_pdf,start_date,end_date,actions,form_data,rules_revision);
 update public.portal_reports r set resubmission_of=source_id,submitted_for_deadline_at=coalesce(original.submitted_for_deadline_at,original.created_at)
 where r.id=report_id and r.author_id=auth.uid() and r.kind='weekly' and r.resubmission_of is null;
 if not found then raise exception 'Invalid correction id' using errcode='22023';end if;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_weekly_thanks_rates()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select coalesce(jsonb_agg(jsonb_build_object('week_start',p.week_start,'points',coalesce((p.settings->>'thanksPoints')::integer,50)) order by p.week_start desc),'[]'::jsonb)
 from public.portal_payroll_rules p
 where exists (select 1 from public.portal_accounts a where a.user_id=(select auth.uid()) and a.role is not null);
$function$
;

CREATE OR REPLACE FUNCTION public.portal_role_level(staff_role text)
 RETURNS integer
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
 select case staff_role when 'employee' then 1 when 'deputy_head_ok' then 1 when 'deputy_head_op' then 1 when 'head_ok' then 1 when 'head_op' then 1 when 'senior_staff' then 2 when 'deputy' then 5
 when 'commissioner' then 5 when 'deputy_chief_of_staff' then 5 when 'chief_of_staff' then 5 else 0 end
$function$
;

CREATE OR REPLACE FUNCTION public.portal_thanks_rate(selected_week date)
 RETURNS integer
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select coalesce((
  select (p.settings->>'thanksPoints')::integer from public.portal_payroll_rules p
  where p.week_start <= selected_week order by p.week_start desc limit 1
 ),50);
$function$
;

CREATE OR REPLACE FUNCTION public.portal_save_payroll_rules(selected_week date, expected_revision uuid, new_settings jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare active_revision uuid; row_data record; field text; current_week date;
begin
 if not public.portal_is_leader() then raise exception 'Leadership required' using errcode='42501'; end if;
 current_week := date_trunc('week', now() at time zone 'Europe/Moscow')::date;
 if selected_week is distinct from current_week or jsonb_typeof(new_settings) is distinct from 'object'
    or octet_length(new_settings::text) > 40000 then raise exception 'Invalid payroll rules' using errcode='22023'; end if;

 foreach field in array array['pointMin','pointTarget','actionMin','actionTarget','deductionLow','deductionMin','awardMin','awardMax','seniorMax','fundMin','fundMax','deadlineDay','deadlineHour'] loop
  if not public.portal_payroll_uint(new_settings->field, case when field like 'deduction%' then 100 when field='deadlineDay' then 6 when field='deadlineHour' then 23 else 1000000000 end)
  then raise exception 'Invalid setting %',field using errcode='22023'; end if;
 end loop;
 if new_settings ? 'deadlineMinute' and not public.portal_payroll_uint(new_settings->'deadlineMinute',59) then
 raise exception 'Invalid deadline minute' using errcode='22023'; end if;
 if new_settings ? 'thanksPoints' and (not public.portal_payroll_uint(new_settings->'thanksPoints',10000)
  or (new_settings->>'thanksPoints')::integer < 1) then
  raise exception 'Invalid points per commendation' using errcode='22023';
 end if;
 if (new_settings->>'pointMin')::bigint > (new_settings->>'pointTarget')::bigint
    or (new_settings->>'actionMin')::bigint > (new_settings->>'actionTarget')::bigint
    or (new_settings->>'awardMin')::bigint > (new_settings->>'awardMax')::bigint
    or (new_settings->>'fundMin')::bigint > (new_settings->>'fundMax')::bigint then
  raise exception 'Minimum exceeds maximum' using errcode='22023';
 end if;

 if jsonb_typeof(new_settings->'rates') is distinct from 'object'
    or jsonb_typeof(new_settings->'positions') is distinct from 'object' then raise exception 'Invalid rates' using errcode='22023'; end if;
 for row_data in select * from jsonb_each(new_settings->'rates') loop
  if length(row_data.key) > 100 or jsonb_typeof(row_data.value->'plan') is distinct from 'boolean'
    or not public.portal_payroll_uint(row_data.value->'pay',1000000000) then raise exception 'Invalid action rate' using errcode='22023'; end if;
 end loop;
 if (select count(*) from jsonb_each(new_settings->'rates')) > 300 then raise exception 'Too many rates' using errcode='22023'; end if;
 foreach field in array array['employee','senior_staff','deputy','commissioner','deputy_chief_of_staff','chief_of_staff','deputy_head_ok','deputy_head_op','head_ok','head_op'] loop
  if field in ('deputy_head_ok','deputy_head_op','head_ok','head_op') and not (new_settings->'positions' ? field) then continue; end if;
  for row_data in select key from unnest(array['zero','min','normal','cap']) as key loop
   if not public.portal_payroll_uint(new_settings->'positions'->field->row_data.key,1000000000)
   then raise exception 'Invalid salary' using errcode='22023'; end if;
  end loop;
 end loop;

 perform pg_advisory_xact_lock(710061);
 select p.revision into active_revision from public.portal_payroll_rules p where p.week_start <= selected_week order by p.week_start desc limit 1;
 if active_revision is distinct from expected_revision then raise exception 'Payroll rules have changed' using errcode='40001'; end if;
 insert into public.portal_payroll_rules(week_start,settings) values(selected_week,case when new_settings ? 'thanksPoints' then new_settings else new_settings || jsonb_build_object('thanksPoints',public.portal_thanks_rate(selected_week)) end)
 on conflict (week_start) do update set settings=excluded.settings,revision=gen_random_uuid();
end;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_save_staff_card(target_user uuid, player_name text, player_static text, warning_count integer, vacation_note text, activity_note text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$ declare prior jsonb; updated jsonb; begin if auth.uid() is null or not public.portal_is_leader() then raise exception 'Access denied'; end if; if length(trim(coalesce(player_name,''))) not between 3 and 100 or length(trim(coalesce(player_static,''))) not between 1 and 40 then raise exception 'Invalid identity'; end if; select jsonb_build_object('name',game_name,'rank',game_rank,'static',game_static,'position',game_position) into prior from public.portal_accounts where user_id=target_user and role is not null for update; if not found then raise exception 'Profile not found'; end if; updated := prior || jsonb_build_object('name',trim(player_name),'static',trim(player_static)); update public.portal_accounts set game_name=trim(player_name),game_static=trim(player_static) where user_id=target_user; if prior is distinct from updated then insert into public.portal_profile_log(target_id,editor_id,previous_values,new_values) values(target_user,auth.uid(),prior,updated); end if; insert into public.portal_staff_cards(user_id,warnings,vacation,activity) values(target_user,warning_count,vacation_note,activity_note) on conflict(user_id) do update set warnings=excluded.warnings,vacation=excluded.vacation,activity=excluded.activity; end; $function$
;

CREATE OR REPLACE FUNCTION public.portal_staff_position(target_user uuid)
 RETURNS text
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$ select game_position from public.portal_accounts where user_id=target_user and role is not null and public.portal_is_leader() $function$
;

CREATE OR REPLACE FUNCTION public.portal_save_staff_card_full(target_user uuid, player_name text, player_static text, player_position text, warning_count integer, vacation_note text, activity_note text, change_role boolean, target_role text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$ declare prior jsonb; updated jsonb; begin if auth.uid() is null or not public.portal_is_leader() then raise exception 'Access denied'; end if; if length(coalesce(player_position,''))>100 then raise exception 'Invalid position'; end if; perform public.portal_save_staff_card(target_user,player_name,player_static,warning_count,vacation_note,activity_note); select jsonb_build_object('name',game_name,'rank',game_rank,'static',game_static,'position',game_position) into prior from public.portal_accounts where user_id=target_user for update; updated:=prior||jsonb_build_object('position',trim(coalesce(player_position,''))); if prior is distinct from updated then update public.portal_accounts set game_position=trim(coalesce(player_position,'')) where user_id=target_user; insert into public.portal_profile_log(target_id,editor_id,previous_values,new_values) values(target_user,auth.uid(),prior,updated); end if; if change_role then perform public.portal_assign_role(target_user,target_role); end if; end; $function$
;

CREATE OR REPLACE FUNCTION public.portal_save_staff_card_with_rank(target_user uuid, player_name text, player_static text, player_position text, warning_count integer, vacation_note text, activity_note text, change_role boolean, target_role text, change_rank boolean, target_rank text)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$ begin if change_rank then perform public.portal_change_staff_rank(target_user,target_rank); end if; perform public.portal_save_staff_card_full(target_user,player_name,player_static,player_position,warning_count,vacation_note,activity_note,change_role,target_role); end; $function$
;

CREATE OR REPLACE FUNCTION public.portal_weekly_category_leaderboard(start_date date, end_date date, category text)
 RETURNS TABLE(place bigint, name text, total bigint)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 with selected as (
  select distinct on (r.author_id) r.id,r.author_id,r.weekly_breakdown
  from public.portal_reports r
  where r.kind='weekly' and r.review_status='approved' and r.deleted_at is null
   and r.week_start=start_date and r.week_end=end_date
   and category in ('recruitment','instruction','excursions','academy_reviews')
   and exists (select 1 from public.portal_accounts viewer where viewer.user_id=(select auth.uid()) and viewer.role is not null)
  order by r.author_id,r.created_at desc,r.id desc
 ),
 actions as (
  select s.author_id, coalesce(i.item->>'id',case lower(trim(i.item->>'title'))
   when 'участие в призыве' then '7'
   when 'проведение лекции (минимум 1 человек)' then '11'
   when 'организация и проведение экзамена' then '6'
   when 'принять экзамен ва' then '18'
   when 'экскурсия по вч' then '12'
   when 'экскурсия с лекцией о службе для граждан по территории вс рф (около 15 минут)' then '12'
   when 'рассмотрение рапорта военнослужащего из военной академии' then '8'
   end) action_id,
   (i.item->>'count')::int submitted,
   (ir.items->((i.n-1)::int)->>'count')::int accepted
  from selected s
  left join public.portal_weekly_item_reviews ir on ir.report_id=s.id
  cross join lateral jsonb_array_elements(case when jsonb_typeof(s.weekly_breakdown)='array'
   then s.weekly_breakdown else '[]'::jsonb end) with ordinality as i(item,n)
 ),
 totals as (
  select author_id,sum(greatest(0,coalesce(accepted,submitted))) count
  from actions
  where action_id = any(case category
   when 'recruitment' then array['7']
   when 'instruction' then array['6','11','18']
   when 'excursions' then array['12']
   when 'academy_reviews' then array['8']
   end)
  group by author_id
 )
 , imported as (
 select i.name, (i.category_counts->>category)::bigint as count
 from portal_private.weekly_leaderboard_imports i
 where i.week_start=start_date and i.week_end=end_date and i.category_counts ? category
 and exists(select 1 from public.portal_accounts viewer where viewer.user_id=(select auth.uid()) and viewer.role is not null)
 ), scores as (
 select coalesce(nullif(trim(a.game_name),''),'Имя не указано') as name,t.count
 from totals t join public.portal_accounts a on a.user_id=t.author_id
 where a.role is not null and not exists(select 1 from imported i where translate(lower(trim(i.name)),'ё','е')=translate(lower(trim(a.game_name)),'ё','е'))
 union all select i.name,i.count from imported i
 )
 select rank() over(order by s.count desc),s.name,s.count from (select * from scores where start_date<date '2026-11-30' union all select m.name,sum((i->>'count')::bigint)::bigint from portal_private.portal_board_weekly_scores(start_date,end_date) m cross join lateral jsonb_array_elements(m.items) i where start_date>=date '2026-11-30' and end_date=start_date+6 and i->>'id'=any(case category when 'recruitment' then array['7'] when 'instruction' then array['6','11','18'] when 'excursions' then array['12'] when 'academy_reviews' then array['8'] end) group by m.employee_id,m.name) s where s.count>0 order by s.count desc,s.name;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_save_staff_card_with_join_date(target_user uuid, player_name text, player_static text, player_position text, warning_count integer, vacation_note text, activity_note text, change_role boolean, target_role text, change_rank boolean, target_rank text, join_date date)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$ begin
if not public.portal_is_leader() then raise exception 'Access denied' using errcode='42501'; end if;
if join_date > current_date then raise exception 'Invalid join date'; end if;
update public.portal_staff_cards set joined_on=join_date where user_id=target_user;
perform public.portal_save_staff_card_with_rank(target_user,player_name,player_static,player_position,warning_count,vacation_note,activity_note,change_role,target_role,change_rank,target_rank);
if not (change_role and target_role is null) then update public.portal_staff_cards set joined_on=join_date where user_id=target_user; end if;
end; $function$
;

CREATE OR REPLACE FUNCTION public.portal_staff_leadership()
 RETURNS TABLE(staff_role text, display_name text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select a.role, coalesce(nullif(trim(a.game_name),''), 'Имя и фамилия не указаны')
 from public.portal_accounts a
 where a.role in ('chief_of_staff','deputy_chief_of_staff','commissioner','deputy')
 and exists(select 1 from public.portal_accounts viewer where viewer.user_id=(select auth.uid()) and viewer.role is not null)
 order by public.portal_role_level(a.role) desc, a.user_id;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_validate_manual_activity()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare employee public.portal_manual_staff%rowtype; action jsonb; total bigint;
begin
select * into employee from public.portal_manual_staff where id=new.employee_id for update;
if not found or employee.service_status='dismissed' then raise exception 'Employee unavailable'; end if;
select a into action from jsonb_array_elements(public.portal_weekly_rules_snapshot(new.week_start)->'actions') a where a->>'id'=new.action_id;
if action is null then raise exception 'Unknown action'; end if;
if new.delta=1 and coalesce((action->>'senior')::boolean,false) and employee.rank not in ('Капитан','Майор','Подполковник','Полковник','Генерал-майор','Генерал-лейтенант','Генерал-полковник') then raise exception 'Rank restriction'; end if;
select coalesce(sum(delta),0) into total from public.portal_manual_activity where employee_id=new.employee_id and week_start=new.week_start and action_id=new.action_id;
if total+new.delta<0 then raise exception 'Negative activity'; end if;
return new;
end $function$
;

CREATE OR REPLACE FUNCTION public.portal_weekly_leaderboard(start_date date, end_date date)
 RETURNS TABLE(place bigint, name text, points bigint)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 with viewer as (
  select exists (
   select 1 from public.portal_accounts a
   where a.user_id = (select auth.uid()) and a.role is not null
  ) as allowed
 ), imported as (
  select i.name, i.points
  from portal_private.weekly_leaderboard_imports i
  where i.week_start = start_date and i.week_end = end_date
    and (select allowed from viewer)
 ), selected as (
  select distinct on (r.author_id) r.author_id, r.weekly_points
  from public.portal_reports r
  where r.kind = 'weekly' and r.review_status = 'approved' and r.deleted_at is null
    and r.week_start = start_date and r.week_end = end_date and r.weekly_points is not null
    and (select allowed from viewer)
  order by r.author_id, r.created_at desc, r.id desc
 ), scores as (
  select coalesce(nullif(btrim(a.game_name), ''), 'Имя не указано') as name,
    s.weekly_points as points, a.game_name as sort_name, a.user_id
  from selected s join public.portal_accounts a on a.user_id = s.author_id
  where a.role is not null and not exists (
   select 1 from imported i
   where translate(lower(btrim(a.game_name)), 'ё', 'е') = translate(lower(btrim(i.name)), 'ё', 'е')
  )
  union all
  select i.name, i.points, i.name, null::uuid from imported i
 )
 select rank() over (order by s.points desc), s.name, s.points
 from (select * from scores where start_date<date '2026-11-30' union all select m.name,m.points,m.name,m.employee_id from portal_private.portal_board_weekly_scores(start_date,end_date) m where start_date>=date '2026-11-30' and end_date=start_date+6) s
 order by s.points desc, s.sort_name, s.user_id;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_manual_person_statistics(target_employee uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
with weeks as (select distinct week_start from public.portal_manual_activity where employee_id=target_employee), scores as (select w.week_start,m.points,m.items from weeks w cross join lateral public.portal_manual_weekly_scores(w.week_start) m where m.employee_id=target_employee)
select coalesce(jsonb_agg(jsonb_build_object('week',week_start,'points',points,'items',items) order by week_start desc),'[]'::jsonb) from scores where public.portal_is_leader()
$function$
;

CREATE OR REPLACE FUNCTION public.portal_is_leader()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select exists (
    select 1 from public.portal_accounts
    where user_id = (select auth.uid()) and role in ('chief_of_staff','deputy_chief_of_staff','commissioner','deputy')
  );
$function$
;

CREATE OR REPLACE FUNCTION public.portal_assign_role(target_user uuid, target_role text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
 actor uuid := auth.uid();
 actor_role text;
begin
 -- Keep existing payroll positions intact. New grants use two access levels.
 if target_role is not null and target_role not in ('employee','deputy') then
  raise exception 'Unsupported access role' using errcode='22023';
 end if;
 if actor = '00000000-0000-0000-0000-000000000000'::uuid then
  if target_user = actor or (target_role is not null and public.portal_role_level(target_role)=0) then raise exception 'Invalid role change' using errcode='42501'; end if;
  update public.portal_accounts set role=target_role where user_id=target_user;
  if not found then raise exception 'Account not found'; end if;
  return;
 end if;
 if target_role = 'deputy' then
  perform pg_advisory_xact_lock(710022);
 end if;
 if target_role = 'deputy' and public.portal_can_set_first_chief() then
  update public.portal_accounts set role='chief_of_staff' where user_id=target_user
   and exists (select 1 from auth.users where id=target_user and confirmed_at is not null);
  if not found then raise exception 'Confirmed account not found' using errcode='22023'; end if;
  delete from public.portal_first_chief_setup where owner_id=actor;
  return;
 end if;

 select role into actor_role from public.portal_accounts where user_id=actor for share;
 if not public.portal_is_leader() or public.portal_role_level(target_role)=0 or
    public.portal_role_level(target_role) > public.portal_role_level(actor_role) then
  raise exception 'Role assignment is not permitted' using errcode='42501';
 end if;
 update public.portal_accounts set role=target_role where user_id=target_user and user_id is distinct from actor and user_id <> '00000000-0000-0000-0000-000000000000'::uuid
  and public.portal_role_level(role) < public.portal_role_level(actor_role)
  and exists (select 1 from auth.users where id=target_user and confirmed_at is not null);
 if not found then raise exception 'Account not found or role cannot be edited' using errcode='42501'; end if;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.vk_login_id(s text)
 RETURNS uuid
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select a.user_id
 from public.portal_accounts a
 left join public.portal_manual_staff m on m.id=a.staff_id
 where public.vk_key(a.game_static)=public.vk_key(s)
   and a.role is not null
   and (a.staff_id is null or m.service_status is distinct from 'dismissed')
$function$
;

CREATE OR REPLACE FUNCTION public.vk_key(s text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE STRICT
 SET search_path TO ''
AS $function$
 select nullif(lower(regexp_replace(s,'[[:space:]-]','','g')),'')
$function$
;

CREATE OR REPLACE FUNCTION public.vk_review(target uuid, expected_static text, expected_card uuid, decision text, grant_role text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare a public.portal_accounts; m public.portal_manual_staff;
begin
 if not public.portal_is_leader() or target=auth.uid() then raise exception 'Another leader required'; end if;
 select * into strict a from public.portal_accounts where user_id=target for update;
 if (a.staff_id is not null and not a.auto_link_pending) or a.request_rejected or public.vk_key(a.game_static) is null or a.game_static is distinct from expected_static then raise exception 'Refresh required'; end if;
 if decision='reject' and a.role is null then
  update public.portal_accounts set game_static='',request_rejected=true,staff_id=null,auto_link_pending=false where user_id=target;
  return;
 end if;
 select * into m from public.portal_manual_staff where public.vk_key(player_static)=public.vk_key(a.game_static) for update;
 if m.id is distinct from expected_card or m.service_status='dismissed' then raise exception 'Check record'; end if;
 if m.id is null and decision='create' then
  insert into public.portal_manual_staff(full_name,player_static,position,rank,joined_on)
  values(a.game_name,a.game_static,coalesce(nullif(trim(a.game_position),''),'Сотрудник ВК'),coalesce(a.game_rank,''),current_date) returning * into m;
 elsif m.id is null or decision is distinct from 'link' then raise exception 'Invalid decision'; end if;
 update public.portal_accounts set staff_id=m.id,auto_link_pending=false,game_name=m.full_name,game_rank=coalesce(nullif(m.rank,''),game_rank),game_position=m.position where user_id=target;
 if a.role is null then
  if grant_role is null or grant_role not in ('employee','deputy') then raise exception 'Choose role'; end if;
  perform public.portal_assign_role(target,grant_role);
 end if;
end $function$
;

CREATE OR REPLACE FUNCTION public.vk_signup_allowed(bucket_id text, s text)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare n int;
begin
 delete from portal_private.vk_limits where started<now()-interval '15 minutes';
 insert into portal_private.vk_limits values(bucket_id,now(),1)
 on conflict(bucket) do update set attempts=portal_private.vk_limits.attempts+1 returning attempts into n;
 return n<=8
   and public.vk_key(s) is not null
   and not exists(
    select from public.portal_accounts a
    left join public.portal_manual_staff m on m.id=a.staff_id
    where public.vk_key(a.game_static)=public.vk_key(s)
      and (a.staff_id is null or m.service_status is distinct from 'dismissed')
   );
end $function$
;

CREATE OR REPLACE FUNCTION public.vk_owner_backup()
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
 actor uuid:=auth.uid();
 k text;
 token text:=encode(extensions.gen_random_bytes(12),'hex');
begin
 if actor is distinct from '00000000-0000-0000-0000-000000000000'::uuid or not public.portal_is_leader() then
  raise exception 'Owner only' using errcode='42501';
 end if;
 select public.vk_key(game_static) into strict k from public.portal_accounts where user_id=actor;
 if k is null then raise exception 'Missing static';end if;
 insert into portal_private.vk_password_codes(target,issuer,static_key,digest)
 values(actor,actor,k,sha256(convert_to(token,'UTF8')))
 on conflict(target) do update set issuer=actor,static_key=k,digest=excluded.digest,issued_at=now(),consumed_at=null;
 return token;
end $function$
;

CREATE OR REPLACE FUNCTION public.vk_issue_reset(recipient uuid, expected_static text)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
 actor uuid:=auth.uid();
 k text:=public.vk_key(expected_static);
 token text:=encode(extensions.gen_random_bytes(12),'hex');
begin
 if not portal_private.vk_can_issue(actor,recipient,k) then
  raise exception 'Reset unavailable' using errcode='42501';
 end if;
 insert into portal_private.vk_password_codes(target,issuer,static_key,digest)
 values(recipient,actor,k,sha256(convert_to(token,'UTF8')))
 on conflict(target) do update set issuer=actor,static_key=k,digest=excluded.digest,issued_at=now(),consumed_at=null;
 return token;
end $function$
;

CREATE OR REPLACE FUNCTION public.vk_redeem_reset(s text, token text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare recipient uuid;
begin
 update portal_private.vk_password_codes c set consumed_at=now()
 where c.target=public.vk_login_id(s) and c.static_key=public.vk_key(s)
 and c.consumed_at is null
 and c.digest=sha256(convert_to(token,'UTF8'))
 and ((c.issued_at>now()-interval '15 minutes' and portal_private.vk_can_issue(c.issuer,c.target,c.static_key))
   or (c.target='00000000-0000-0000-0000-000000000000' and c.issuer=c.target
       and exists(select from public.portal_accounts a where a.user_id=c.target and public.portal_role_level(a.role)=5)))
 returning target into recipient;
 return recipient;
end $function$
;

CREATE OR REPLACE FUNCTION public.vk_photo_list(manage boolean DEFAULT false)
 RETURNS TABLE(uid uuid, staff uuid, player text, player_static text, photo text, draft text, declined boolean, rev uuid)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select a.user_id,a.staff_id,coalesce(nullif(m.full_name,''),a.game_name),a.game_static,
 replace(encode(p.approved,'base64'),chr(10),''),
 replace(encode(p.pending,'base64'),chr(10),''),coalesce(p.rejected,false),p.revision
 from public.portal_accounts a left join portal_private.vk_photos p on p.account=a.user_id
 left join public.portal_manual_staff m on a.staff_id=m.id
 where public.portal_role_level(a.role)>0 and (a.user_id=auth.uid() or
 (manage and public.portal_is_leader() and (p.approved is not null or p.pending is not null)))
 order by p.changed_at desc nulls last
$function$
;

CREATE OR REPLACE FUNCTION public.vk_requests()
 RETURNS TABLE(account uuid, card uuid, card_name text, linked boolean, blocked boolean, rejected boolean, auto_link_pending boolean)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select a.user_id,m.id,m.full_name,a.staff_id is not null and not a.auto_link_pending,false,a.request_rejected,a.auto_link_pending
 from public.portal_accounts a
 left join public.portal_manual_staff m
   on public.vk_key(m.player_static)=public.vk_key(a.game_static)
  and m.service_status is distinct from 'dismissed'
 where public.portal_is_leader()
$function$
;

CREATE OR REPLACE FUNCTION public.vk_photo_change(target uuid, operation text, expected uuid, picture text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
 actor uuid:=auth.uid(); linked uuid; current_photo portal_private.vk_photos; payload bytea;
begin
 if actor is null or target is null or (target<>actor and not public.portal_is_leader()) then
  raise exception 'Forbidden' using errcode='42501';
 end if;
 select staff_id into strict linked from public.portal_accounts
 where user_id=target and public.portal_role_level(role)>0 for update;
 select * into current_photo from portal_private.vk_photos where account=target for update;
 if current_photo.revision is distinct from expected then raise exception 'Refresh required' using errcode='40001'; end if;
 if operation='publish' and actor=target and public.portal_is_leader() and picture is null and current_photo.pending is not null then
  update portal_private.vk_photos set approved=pending,pending=null,rejected=false,reviewed_by=actor,
   revision=gen_random_uuid(),changed_at=now() where account=actor;
 elsif actor=target and (operation='submit' or (operation='publish' and public.portal_is_leader())) then
  if picture is null or length(picture)>131072 then raise exception 'Invalid size'; end if;
  payload:=decode(picture,'base64');
  if length(payload)<24 or substring(payload from 1 for 4)<>decode('52494646','hex')
    or substring(payload from 9 for 7)<>decode('57454250565038','hex') then raise exception 'Expected WebP'; end if;
  if operation='publish' then
   insert into portal_private.vk_photos(account,approved,reviewed_by) values(actor,payload,actor)
   on conflict(account) do update set approved=excluded.approved,pending=null,rejected=false,
    reviewed_by=actor,revision=gen_random_uuid(),changed_at=now();
   return;
  end if;
  insert into portal_private.vk_photos(account,pending) values(target,payload)
  on conflict(account) do update set pending=excluded.pending,rejected=false,revision=gen_random_uuid(),changed_at=now();
 elsif operation='withdraw' and actor=target and current_photo.pending is not null then
  update portal_private.vk_photos set pending=null,rejected=false,revision=gen_random_uuid(),changed_at=now() where account=target;
 elsif operation='remove' and current_photo.approved is not null then
  update portal_private.vk_photos set approved=null,revision=gen_random_uuid(),changed_at=now() where account=target;
 elsif operation in ('approve','reject') and actor<>target and current_photo.pending is not null then
  if operation='approve' and linked is null then raise exception 'Link required';end if;
  update portal_private.vk_photos set approved=case when operation='approve' then pending else approved end,
    pending=null,rejected=operation='reject',reviewed_by=actor,revision=gen_random_uuid(),changed_at=now() where account=target;
 else raise exception 'Forbidden' using errcode='42501';
 end if;
end $function$
;

CREATE OR REPLACE FUNCTION public.portal_permanently_delete_archived_staff(p_static text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'portal_private'
AS $function$
declare
  target_id uuid;
  linked_user uuid;
  removed_reports integer := 0;
begin
  if not public.portal_is_leader() then
    raise exception 'Только руководящий состав может удалить личное дело навсегда';
  end if;

  select id into target_id
  from public.portal_manual_staff
  where lower(regexp_replace(coalesce(player_static,''),'[^0-9a-zа-я]','','gi')) =
        lower(regexp_replace(coalesce(p_static,''),'[^0-9a-zа-я]','','gi'))
    and service_status = 'dismissed'
  for update;

  if target_id is null then
    raise exception 'Архивное личное дело не найдено';
  end if;

  select user_id into linked_user
  from public.portal_accounts
  where staff_id = target_id
  limit 1;

  delete from public.portal_manual_activity where employee_id = target_id;
  delete from public.portal_manual_report_status where employee_id = target_id;

  if linked_user is not null then
    delete from public.portal_accounts where user_id = linked_user;
  end if;

  delete from public.portal_manual_staff where id = target_id;

  return jsonb_build_object('deleted', true, 'linked_account_removed', linked_user is not null);
end;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_manual_weekly_scores(selected_week date)
 RETURNS TABLE(employee_id uuid, name text, player_static text, points bigint, items jsonb)
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
with counts as (
 select a.employee_id,a.action_id,sum(a.delta) n
 from public.portal_manual_activity a
 where a.week_start=selected_week
 group by a.employee_id,a.action_id
 having sum(a.delta)>0
),
rules as (
 select x from jsonb_array_elements(public.portal_weekly_rules_snapshot(selected_week)->'actions') x
)
select s.id,s.full_name,s.player_static,
 coalesce(sum(c.n*coalesce((r.x->>'rate')::bigint,0)),0)::bigint,
 coalesce(jsonb_agg(jsonb_build_object('id',c.action_id,'title',coalesce(r.x->>'title',c.action_id),'count',c.n,'points',c.n*coalesce((r.x->>'rate')::bigint,0))) filter(where c.action_id is not null),'[]'::jsonb)
from public.portal_manual_staff s
left join counts c on c.employee_id=s.id
left join rules r on r.x->>'id'=c.action_id
where exists (
 select 1 from public.portal_accounts viewer
 where viewer.user_id=(select auth.uid()) and viewer.role is not null
)
and (s.service_status<>'dismissed' or c.employee_id is not null)
group by s.id,s.full_name,s.player_static
$function$
;

CREATE OR REPLACE FUNCTION public.portal_weekly_summary(selected_week date)
 RETURNS TABLE(id text, title text, count bigint)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 if not public.portal_is_leader() then
  raise exception 'Leadership access required' using errcode='42501';
 end if;
 return query
 select i->>'id',max(i->>'title'),sum((i->>'count')::bigint)::bigint
 from portal_private.portal_board_weekly_scores(selected_week,selected_week+6) s
 cross join lateral jsonb_array_elements(s.items) i
 group by i->>'id'
 having sum((i->>'count')::bigint)>0;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.portal_review_weekly_items(report_id uuid, accepted jsonb)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
 report public.portal_reports%rowtype;
 entry record; decision jsonb; normalized jsonb:='[]'::jsonb;
 points bigint:=0; quantity integer; item_count integer; note text;
begin
 if auth.uid() is null or not public.portal_is_leader() then
  raise exception 'Leadership required' using errcode='42501';
 end if;
 select r.* into report from public.portal_reports r
 where r.id=report_id and r.kind='weekly' and r.deleted_at is null and r.review_status='pending'
 for update;
 if not found then return false; end if;
 if jsonb_typeof(accepted) is distinct from 'array'
 or jsonb_typeof(report.weekly_breakdown) is distinct from 'array'
 or jsonb_array_length(accepted)<>jsonb_array_length(report.weekly_breakdown)
 or octet_length(accepted::text)>100000
 then raise exception 'Invalid review' using errcode='22023'; end if;
 for entry in select value,ordinality::integer-1 as index
 from jsonb_array_elements(report.weekly_breakdown) with ordinality loop
  decision:=accepted->entry.index;
  item_count:=(entry.value->>'count')::integer;
  if jsonb_typeof(decision) is distinct from 'object'
  or not public.portal_payroll_uint(decision->'count',999999)
  or (decision ? 'note' and jsonb_typeof(decision->'note') not in ('string','null'))
  or length(coalesce(decision->>'note',''))>500
  then raise exception 'Invalid accepted quantity' using errcode='22023'; end if;
  quantity:=(decision->>'count')::integer;
  if item_count is null or item_count<0 or (item_count=0 and quantity>0) then
   raise exception 'Cannot calculate action rate' using errcode='22023';
  end if;
  note:=btrim(coalesce(decision->>'note',''));
  if quantity<>item_count and note='' then
   note:='Количество исправлено руководителем: '||item_count||' → '||quantity;
  end if;
  normalized:=normalized||jsonb_build_array(jsonb_build_object('count',quantity,'note',note));
  points:=points+coalesce(div((entry.value->>'points')::numeric*quantity,nullif(item_count,0)),0)::bigint;
 end loop;
 if not public.portal_review_report_with_reason(report_id,'approved',null) then return false; end if;
 insert into public.portal_weekly_item_reviews(report_id,items,submitted_points,assessed_by)
 values(report_id,normalized,coalesce(report.weekly_points,0),auth.uid());
 if jsonb_array_length(normalized)>0 then
  update public.portal_reports set weekly_points=points where id=report_id;
 end if;
 return true;
end;
$function$
;

CREATE OR REPLACE FUNCTION portal_private.check_vk_card()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 if public.vk_key(new.player_static) is distinct from public.vk_key(old.player_static) and exists(select from public.portal_accounts where staff_id=old.id) then raise exception 'Linked static'; end if;
 return new;
end $function$
;

CREATE OR REPLACE FUNCTION portal_private.check_vk_link()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 if new.role is not null and old.role is null and new.staff_id is null then raise exception 'Confirm staff record first'; end if;
 if old.staff_id is not null and new.staff_id is distinct from old.staff_id
 and not (old.auto_link_pending and new.request_rejected and new.staff_id is null and new.role is null) then raise exception 'Existing link'; end if;
 if new.staff_id is not null and not exists(select 1 from public.portal_manual_staff m where m.id=new.staff_id and public.vk_key(m.player_static)=public.vk_key(new.game_static)) then raise exception 'Static mismatch'; end if;
 if old.role is not null and public.vk_key(new.game_static) is distinct from public.vk_key(old.game_static) and not public.portal_is_leader() then raise exception 'Leader required'; end if;
 if new.request_rejected and public.vk_key(new.game_static) is not null then raise exception 'Rejected'; end if;
 return new;
end $function$
;

CREATE OR REPLACE FUNCTION portal_private.notify_pending_role()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 if new.role is not null then return new; end if;
 if tg_op = 'UPDATE' then
  if old.role is null then return new; end if;
 end if;
 insert into public.portal_notifications(recipient_id,kind,related_account_id)
 select user_id,'role_pending',new.user_id
 from public.portal_accounts where role in ('chief_of_staff','deputy_chief_of_staff');
 return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION portal_private.notify_review_result()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 insert into public.portal_notifications(recipient_id,kind,related_report_id)
 values(new.author_id,new.review_status,new.id);
 return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION portal_private.portal_board_weekly_scores(selected_week date, selected_end date)
 RETURNS TABLE(employee_id uuid, name text, points bigint, items jsonb)
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
with viewer as (
 select exists(select 1 from public.portal_accounts a where a.user_id=(select auth.uid()) and a.role is not null) allowed
), selected as (
 select distinct on (coalesce(a.staff_id,a.user_id))
 coalesce(a.staff_id,a.user_id) employee_id,
 coalesce(nullif(btrim(m.full_name),''),nullif(btrim(a.game_name),''),'Имя не указано') name,
 r.id,r.weekly_points,r.weekly_breakdown
 from public.portal_reports r
 join public.portal_accounts a on a.user_id=r.author_id
 left join public.portal_manual_staff m on m.id=a.staff_id
 where r.kind='weekly' and r.review_status='approved' and r.deleted_at is null
 and r.week_start=selected_week and r.week_end=selected_end
 and a.role is not null and not a.auto_link_pending and not a.request_rejected
 and (select allowed from viewer)
 order by coalesce(a.staff_id,a.user_id),r.created_at desc,r.id desc
), approved as (
 select s.employee_id,s.name,coalesce(s.weekly_points,0)::bigint points,
 coalesce((
  select jsonb_agg(jsonb_build_object(
   'id',coalesce(i.item->>'id',case lower(trim(i.item->>'title'))
    when 'участие в призыве' then '7'
    when 'проведение лекции (минимум 1 человек)' then '11'
    when 'организация и проведение экзамена' then '6'
    when 'принять экзамен ва' then '18'
    when 'экскурсия по вч' then '12'
    when 'рассмотрение рапорта военнослужащего из военной академии' then '8' end),
   'title',i.item->>'title',
   'count',greatest(0,coalesce((ir.items->((i.n-1)::int)->>'count')::bigint,(i.item->>'count')::bigint)),
   'points',coalesce(div((i.item->>'points')::numeric *
    greatest(0,coalesce((ir.items->((i.n-1)::int)->>'count')::bigint,(i.item->>'count')::bigint)),
    nullif((i.item->>'count')::bigint,0)),0)::bigint
  ) order by i.n)
  from jsonb_array_elements(case when jsonb_typeof(s.weekly_breakdown)='array' then s.weekly_breakdown else '[]'::jsonb end) with ordinality i(item,n)
 ),'[]'::jsonb) items
 from selected s left join public.portal_weekly_item_reviews ir on ir.report_id=s.id
), sources as (
 select a.employee_id,a.name,a.points,a.items from approved a
 union all
 select m.employee_id,m.name,m.points,m.items from public.portal_manual_weekly_scores(selected_week) m
 where selected_end=selected_week+6 and (select allowed from viewer)
), totals as (
 select s.employee_id,max(btrim(s.name)) name,sum(s.points)::bigint points
 from sources s group by s.employee_id
), action_totals as (
 select s.employee_id,i->>'id' action_id,max(i->>'title') title,
 sum((i->>'count')::bigint)::bigint quantity,sum(coalesce((i->>'points')::bigint,0))::bigint points
 from sources s cross join lateral jsonb_array_elements(s.items) i
 group by s.employee_id,i->>'id'
), combined_items as (
 select employee_id,jsonb_agg(jsonb_build_object('id',action_id,'title',title,'count',quantity,'points',points) order by action_id) items
 from action_totals group by employee_id
)
select t.employee_id,t.name,t.points,coalesce(i.items,'[]'::jsonb)
from totals t left join combined_items i on i.employee_id=t.employee_id
$function$
;

CREATE OR REPLACE FUNCTION portal_private.sync_staff_rank_to_account()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 update public.portal_accounts a set game_rank=new.rank
 where a.staff_id=new.id and a.role is not null and not a.auto_link_pending and not a.request_rejected
 and a.game_rank is distinct from new.rank;
 return new;
end $function$
;

CREATE OR REPLACE FUNCTION portal_private.vk_attach_registration()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 if new.role is null and new.staff_id is null and not new.request_rejected
 and public.vk_key(new.game_static) is not null then
  select m.id into new.staff_id from public.portal_manual_staff m
  where public.vk_key(m.player_static)=public.vk_key(new.game_static)
  and m.service_status is distinct from 'dismissed' for update;
  new.auto_link_pending:=new.staff_id is not null;
 end if;
 return new;
end $function$
;

CREATE OR REPLACE FUNCTION portal_private.vk_can_issue(actor uuid, recipient uuid, key_value text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select exists(
  select 1 from public.portal_accounts a cross join public.portal_accounts b
  where a.user_id=actor and b.user_id=recipient and actor<>recipient
  and public.portal_role_level(a.role)=5 and public.portal_role_level(b.role)>0
  and (actor='00000000-0000-0000-0000-000000000000' or public.portal_role_level(b.role)<5)
  and recipient<>'00000000-0000-0000-0000-000000000000'
  and public.vk_key(b.game_static)=key_value
 )
$function$
;

CREATE OR REPLACE FUNCTION portal_private.vk_complete_registration()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare s text:=trim(new.raw_app_meta_data->>'vk_static'); n text:=trim(new.raw_app_meta_data->>'vk_name');
begin
 if s is null or n is null then return new; end if;
 if public.vk_key(s) is null or length(s)>40 or length(n) not between 3 and 100 then raise exception 'Invalid application'; end if;
 update public.portal_accounts set game_static=s,game_name=n
 where user_id=new.id and role is null and staff_id is null and not request_rejected
 and coalesce(game_static,'')='' and coalesce(game_name,'')='';
 if found then
  insert into public.portal_notifications(recipient_id,kind,related_account_id)
  select a.user_id,'role_pending',new.id from public.portal_accounts a
  where a.role in ('commissioner','deputy') and not exists(
   select 1 from public.portal_notifications n where n.recipient_id=a.user_id and n.kind='role_pending' and n.related_account_id=new.id);
 end if;
 return new;
end $function$
;

CREATE POLICY "manual_activity_add" ON public."portal_manual_activity" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT portal_is_leader() AS portal_is_leader) AND (created_by = ( SELECT auth.uid() AS uid))));

CREATE POLICY "leader_read" ON public."portal_manual_report_status" AS PERMISSIVE FOR SELECT TO "authenticated" USING (( SELECT portal_is_leader() AS portal_is_leader));

CREATE POLICY "staff_cards_leader" ON public."portal_staff_cards" AS PERMISSIVE FOR ALL TO "authenticated" USING (( SELECT portal_is_leader() AS portal_is_leader)) WITH CHECK (( SELECT portal_is_leader() AS portal_is_leader));

CREATE POLICY "manual_staff_read" ON public."portal_manual_staff" AS PERMISSIVE FOR SELECT TO "authenticated" USING (( SELECT portal_is_leader() AS portal_is_leader));

CREATE POLICY "manual_staff_add" ON public."portal_manual_staff" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT portal_is_leader() AS portal_is_leader) AND (created_by = ( SELECT auth.uid() AS uid))));

CREATE POLICY "manual_staff_edit" ON public."portal_manual_staff" AS PERMISSIVE FOR UPDATE TO "authenticated" USING (( SELECT portal_is_leader() AS portal_is_leader)) WITH CHECK (( SELECT portal_is_leader() AS portal_is_leader));

CREATE POLICY "manual_activity_read" ON public."portal_manual_activity" AS PERMISSIVE FOR SELECT TO "authenticated" USING (( SELECT portal_is_leader() AS portal_is_leader));

CREATE POLICY "leader_insert" ON public."portal_manual_report_status" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT portal_is_leader() AS portal_is_leader) AND (saved_by = auth.uid())));

CREATE POLICY "leader_update" ON public."portal_manual_report_status" AS PERMISSIVE FOR UPDATE TO "authenticated" USING (( SELECT portal_is_leader() AS portal_is_leader)) WITH CHECK ((( SELECT portal_is_leader() AS portal_is_leader) AND (saved_by = auth.uid())));

CREATE POLICY "weekly_rules_leader_read" ON public."portal_weekly_rule_versions" AS PERMISSIVE FOR SELECT TO "authenticated" USING (( SELECT portal_is_leader() AS portal_is_leader));

CREATE TRIGGER validate_manual_activity BEFORE INSERT ON public.portal_manual_activity FOR EACH ROW EXECUTE FUNCTION portal_validate_manual_activity();

CREATE TRIGGER vk_link_guard BEFORE UPDATE OF role, staff_id, game_static ON public.portal_accounts FOR EACH ROW EXECUTE FUNCTION portal_private.check_vk_link();

CREATE TRIGGER vk_card_guard BEFORE UPDATE OF player_static ON public.portal_manual_staff FOR EACH ROW EXECUTE FUNCTION portal_private.check_vk_card();

CREATE TRIGGER vk_attach_registration BEFORE INSERT OR UPDATE OF game_static ON public.portal_accounts FOR EACH ROW EXECUTE FUNCTION portal_private.vk_attach_registration();

CREATE TRIGGER vk_registration_metadata_ready AFTER UPDATE OF raw_app_meta_data ON auth.users FOR EACH ROW WHEN ((new.raw_app_meta_data IS DISTINCT FROM old.raw_app_meta_data)) EXECUTE FUNCTION portal_private.vk_complete_registration();

CREATE TRIGGER vk_sync_staff_rank AFTER UPDATE OF rank ON public.portal_manual_staff FOR EACH ROW WHEN ((old.rank IS DISTINCT FROM new.rank)) EXECUTE FUNCTION portal_private.sync_staff_rank_to_account();

REVOKE ALL ON FUNCTION portal_private."sync_staff_rank_to_account"() FROM PUBLIC,anon,authenticated,service_role;

REVOKE ALL ON FUNCTION public."portal_register_identity"(player_name text, player_static text) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_register_identity"(player_name text, player_static text) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_register_account"() FROM PUBLIC,anon,authenticated,service_role;

REVOKE ALL ON FUNCTION public."portal_save_profile"(target_user uuid, player_name text, player_rank text, player_static text, player_position text) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_save_profile"(target_user uuid, player_name text, player_rank text, player_static text, player_position text) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_remove_report"(report_id uuid) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_remove_report"(report_id uuid) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_notify_report"() FROM PUBLIC,anon,authenticated,service_role;

REVOKE ALL ON FUNCTION public."portal_notify_role"() FROM PUBLIC,anon,authenticated,service_role;

REVOKE ALL ON FUNCTION public."portal_role_directory"() FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_role_directory"() TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_review_report"(report_id uuid, decision text) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_review_report"(report_id uuid, decision text) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_change_staff_rank"(target_user uuid, target_rank text) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_change_staff_rank"(target_user uuid, target_rank text) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_save_signature"(signature_png text) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_save_signature"(signature_png text) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_bonus_statement_roster"(start_date date, end_date date) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_bonus_statement_roster"(start_date date, end_date date) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_review_report_with_reason"(report_id uuid, decision text, reason text) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_review_report_with_reason"(report_id uuid, decision text, reason text) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_weekly_submission_roster"(start_date date, end_date date) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_weekly_submission_roster"(start_date date, end_date date) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_send_weekly_reminders"(start_date date, recipients uuid[]) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_send_weekly_reminders"(start_date date, recipients uuid[]) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_submit_weekly_with_form"(report_id uuid, report_body text, report_pdf text, start_date date, end_date date, actions jsonb, form_data jsonb) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_submit_weekly_with_form"(report_id uuid, report_body text, report_pdf text, start_date date, end_date date, actions jsonb, form_data jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_withdraw_weekly_report"(report_id uuid) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_withdraw_weekly_report"(report_id uuid) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_bonus_statement_details"(start_date date, end_date date) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_bonus_statement_details"(start_date date, end_date date) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_bonus_statement_for_export"(start_date date, end_date date) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_bonus_statement_for_export"(start_date date, end_date date) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_submit_weekly"(report_id uuid, report_body text, report_pdf text, start_date date, end_date date, actions jsonb) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_submit_weekly"(report_id uuid, report_body text, report_pdf text, start_date date, end_date date, actions jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_weekly_rules_snapshot"(for_week date) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_weekly_rules_snapshot"(for_week date) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_report_rules"() FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_report_rules"() TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_can_set_first_chief"() FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_can_set_first_chief"() TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_submit_weekly_configured"(report_id uuid, report_body text, report_pdf text, start_date date, end_date date, actions jsonb, form_data jsonb, rules_revision uuid) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_submit_weekly_configured"(report_id uuid, report_body text, report_pdf text, start_date date, end_date date, actions jsonb, form_data jsonb, rules_revision uuid) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_save_report_rules"(expected_revision uuid, new_minimum integer, new_target integer, new_actions jsonb) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_save_report_rules"(expected_revision uuid, new_minimum integer, new_target integer, new_actions jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_manage_profiles"() FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_manage_profiles"() TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_bonus_roster"(start_date date, end_date date) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_bonus_roster"(start_date date, end_date date) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_payroll_uint"(value jsonb, maximum bigint) FROM PUBLIC,anon,authenticated,service_role;

REVOKE ALL ON FUNCTION public."portal_payroll_week"(selected_week date, settings_only boolean) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_payroll_week"(selected_week date, settings_only boolean) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_save_payroll_week"(selected_week date, expected_revision uuid, new_fund bigint, new_note text, new_adjustments jsonb) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_save_payroll_week"(selected_week date, expected_revision uuid, new_fund bigint, new_note text, new_adjustments jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_payroll_deadline"(selected_week date) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_payroll_deadline"(selected_week date) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_payroll_overview"(selected_week date) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_payroll_overview"(selected_week date) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_transfer_payroll_remainder"(selected_week date, expected_stamp text, expected_transfer bigint, remainder bigint) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_transfer_payroll_remainder"(selected_week date, expected_stamp text, expected_transfer bigint, remainder bigint) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_get_weekly_draft"(account_id uuid, draft_id text) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_get_weekly_draft"(account_id uuid, draft_id text) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_save_weekly_draft"(account_id uuid, draft_id text, expected_revision uuid, payload jsonb) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_save_weekly_draft"(account_id uuid, draft_id text, expected_revision uuid, payload jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_submit_weekly_correction"(report_id uuid, source_id uuid, report_body text, report_pdf text, start_date date, end_date date, actions jsonb, form_data jsonb, rules_revision uuid) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_submit_weekly_correction"(report_id uuid, source_id uuid, report_body text, report_pdf text, start_date date, end_date date, actions jsonb, form_data jsonb, rules_revision uuid) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_weekly_thanks_rates"() FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_weekly_thanks_rates"() TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_role_level"(staff_role text) FROM PUBLIC,anon,authenticated,service_role;

REVOKE ALL ON FUNCTION public."portal_thanks_rate"(selected_week date) FROM PUBLIC,anon,authenticated,service_role;

REVOKE ALL ON FUNCTION portal_private."notify_pending_role"() FROM PUBLIC,anon,authenticated,service_role;

REVOKE ALL ON FUNCTION portal_private."notify_review_result"() FROM PUBLIC,anon,authenticated,service_role;

REVOKE ALL ON FUNCTION public."portal_save_payroll_rules"(selected_week date, expected_revision uuid, new_settings jsonb) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_save_payroll_rules"(selected_week date, expected_revision uuid, new_settings jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_save_staff_card"(target_user uuid, player_name text, player_static text, warning_count integer, vacation_note text, activity_note text) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_save_staff_card"(target_user uuid, player_name text, player_static text, warning_count integer, vacation_note text, activity_note text) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_staff_position"(target_user uuid) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_staff_position"(target_user uuid) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_save_staff_card_full"(target_user uuid, player_name text, player_static text, player_position text, warning_count integer, vacation_note text, activity_note text, change_role boolean, target_role text) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_save_staff_card_full"(target_user uuid, player_name text, player_static text, player_position text, warning_count integer, vacation_note text, activity_note text, change_role boolean, target_role text) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_save_staff_card_with_rank"(target_user uuid, player_name text, player_static text, player_position text, warning_count integer, vacation_note text, activity_note text, change_role boolean, target_role text, change_rank boolean, target_rank text) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_save_staff_card_with_rank"(target_user uuid, player_name text, player_static text, player_position text, warning_count integer, vacation_note text, activity_note text, change_role boolean, target_role text, change_rank boolean, target_rank text) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_weekly_category_leaderboard"(start_date date, end_date date, category text) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_weekly_category_leaderboard"(start_date date, end_date date, category text) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_save_staff_card_with_join_date"(target_user uuid, player_name text, player_static text, player_position text, warning_count integer, vacation_note text, activity_note text, change_role boolean, target_role text, change_rank boolean, target_rank text, join_date date) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_save_staff_card_with_join_date"(target_user uuid, player_name text, player_static text, player_position text, warning_count integer, vacation_note text, activity_note text, change_role boolean, target_role text, change_rank boolean, target_rank text, join_date date) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_staff_leadership"() FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_staff_leadership"() TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_validate_manual_activity"() FROM PUBLIC,anon,authenticated,service_role;

REVOKE ALL ON FUNCTION public."portal_weekly_leaderboard"(start_date date, end_date date) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_weekly_leaderboard"(start_date date, end_date date) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_manual_person_statistics"(target_employee uuid) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_manual_person_statistics"(target_employee uuid) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_is_leader"() FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_is_leader"() TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_assign_role"(target_user uuid, target_role text) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_assign_role"(target_user uuid, target_role text) TO "authenticated";

REVOKE ALL ON FUNCTION portal_private."check_vk_card"() FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION portal_private."check_vk_card"() TO PUBLIC;

REVOKE ALL ON FUNCTION portal_private."check_vk_link"() FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION portal_private."check_vk_link"() TO PUBLIC;

REVOKE ALL ON FUNCTION public."vk_login_id"(s text) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."vk_login_id"(s text) TO "service_role";

REVOKE ALL ON FUNCTION public."vk_key"(s text) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."vk_key"(s text) TO PUBLIC;

REVOKE ALL ON FUNCTION public."vk_review"(target uuid, expected_static text, expected_card uuid, decision text, grant_role text) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."vk_review"(target uuid, expected_static text, expected_card uuid, decision text, grant_role text) TO "authenticated";

REVOKE ALL ON FUNCTION public."vk_signup_allowed"(bucket_id text, s text) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."vk_signup_allowed"(bucket_id text, s text) TO "service_role";

REVOKE ALL ON FUNCTION public."vk_owner_backup"() FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."vk_owner_backup"() TO "authenticated";

REVOKE ALL ON FUNCTION portal_private."vk_can_issue"(actor uuid, recipient uuid, key_value text) FROM PUBLIC,anon,authenticated,service_role;

REVOKE ALL ON FUNCTION public."vk_issue_reset"(recipient uuid, expected_static text) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."vk_issue_reset"(recipient uuid, expected_static text) TO "authenticated";

REVOKE ALL ON FUNCTION public."vk_redeem_reset"(s text, token text) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."vk_redeem_reset"(s text, token text) TO "service_role";

REVOKE ALL ON FUNCTION public."vk_photo_list"(manage boolean) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."vk_photo_list"(manage boolean) TO "authenticated";

REVOKE ALL ON FUNCTION public."vk_requests"() FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."vk_requests"() TO "authenticated";

REVOKE ALL ON FUNCTION portal_private."vk_attach_registration"() FROM PUBLIC,anon,authenticated,service_role;

REVOKE ALL ON FUNCTION public."vk_photo_change"(target uuid, operation text, expected uuid, picture text) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."vk_photo_change"(target uuid, operation text, expected uuid, picture text) TO "authenticated";

REVOKE ALL ON FUNCTION portal_private."vk_complete_registration"() FROM PUBLIC,anon,authenticated,service_role;

REVOKE ALL ON FUNCTION public."portal_permanently_delete_archived_staff"(p_static text) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_permanently_delete_archived_staff"(p_static text) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_manual_weekly_scores"(selected_week date) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_manual_weekly_scores"(selected_week date) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_weekly_summary"(selected_week date) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_weekly_summary"(selected_week date) TO "authenticated";

REVOKE ALL ON FUNCTION public."portal_review_weekly_items"(report_id uuid, accepted jsonb) FROM PUBLIC,anon,authenticated,service_role;

GRANT EXECUTE ON FUNCTION public."portal_review_weekly_items"(report_id uuid, accepted jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION portal_private."portal_board_weekly_scores"(selected_week date, selected_end date) FROM PUBLIC,anon,authenticated,service_role;

REVOKE ALL ON portal_private."vk_photos" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON portal_private."vk_password_codes" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON portal_private."vk_limits" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON portal_private."weekly_leaderboard_imports" FROM PUBLIC,anon,authenticated;

GRANT SELECT,INSERT,UPDATE ON public.portal_staff_cards TO authenticated;

GRANT SELECT,INSERT ON public.portal_manual_staff TO authenticated;

GRANT SELECT,INSERT ON public.portal_manual_activity TO authenticated;

GRANT SELECT,INSERT,UPDATE ON public.portal_manual_report_status TO authenticated;

GRANT UPDATE(full_name,position,rank,warnings,vacation,activity,joined_on,service_status) ON public.portal_manual_staff TO authenticated;

GRANT SELECT(user_id,role,game_static) ON public.portal_accounts TO service_role;

CREATE UNIQUE INDEX IF NOT EXISTS vk_account_static_unique ON public.portal_accounts USING btree (vk_key(game_static));

CREATE UNIQUE INDEX IF NOT EXISTS portal_accounts_staff_id_key ON public.portal_accounts USING btree (staff_id);

CREATE UNIQUE INDEX IF NOT EXISTS portal_staff_cards_pkey ON public.portal_staff_cards USING btree (user_id);

CREATE UNIQUE INDEX IF NOT EXISTS portal_manual_activity_pkey ON public.portal_manual_activity USING btree (id);

CREATE INDEX IF NOT EXISTS portal_manual_activity_week_start_employee_id_action_id_idx ON public.portal_manual_activity USING btree (week_start, employee_id, action_id);

CREATE UNIQUE INDEX IF NOT EXISTS portal_manual_staff_pkey ON public.portal_manual_staff USING btree (id);

CREATE UNIQUE INDEX IF NOT EXISTS manual_staff_static_unique ON public.portal_manual_staff USING btree (lower(regexp_replace(player_static, '[[:space:]-]'::text, ''::text, 'g'::text))) WHERE (service_status <> 'dismissed'::text);

CREATE UNIQUE INDEX IF NOT EXISTS portal_manual_report_status_pkey ON public.portal_manual_report_status USING btree (employee_id, week_start);

CREATE UNIQUE INDEX IF NOT EXISTS weekly_leaderboard_imports_pkey ON portal_private.weekly_leaderboard_imports USING btree (week_start, week_end, name);

CREATE UNIQUE INDEX IF NOT EXISTS vk_limits_pkey ON portal_private.vk_limits USING btree (bucket);

CREATE UNIQUE INDEX IF NOT EXISTS vk_password_codes_pkey ON portal_private.vk_password_codes USING btree (target);

CREATE UNIQUE INDEX IF NOT EXISTS vk_photos_pkey ON portal_private.vk_photos USING btree (account);

NOTIFY pgrst, 'reload schema';