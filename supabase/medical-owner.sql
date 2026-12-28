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
 if actor = '60d4e301-38c2-4265-a531-365a35968c80'::uuid then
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
 update public.portal_accounts set role=target_role where user_id=target_user and user_id is distinct from actor and user_id <> '60d4e301-38c2-4265-a531-365a35968c80'::uuid
  and public.portal_role_level(role) < public.portal_role_level(actor_role)
  and exists (select 1 from auth.users where id=target_user and confirmed_at is not null);
 if not found then raise exception 'Account not found or role cannot be edited' using errcode='42501'; end if;
end;
$function$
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
 if actor is distinct from '60d4e301-38c2-4265-a531-365a35968c80'::uuid or not public.portal_is_leader() then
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
   or (c.target='60d4e301-38c2-4265-a531-365a35968c80' and c.issuer=c.target
       and exists(select from public.portal_accounts a where a.user_id=c.target and public.portal_role_level(a.role)=5)))
 returning target into recipient;
 return recipient;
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
  and (actor='60d4e301-38c2-4265-a531-365a35968c80' or public.portal_role_level(b.role)<5)
  and recipient<>'60d4e301-38c2-4265-a531-365a35968c80'
  and public.vk_key(b.game_static)=key_value
 )
$function$
;