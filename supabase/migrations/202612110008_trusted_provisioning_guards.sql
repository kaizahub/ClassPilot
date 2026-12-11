-- Trusted provisioning exception and immutable platform-owner membership guard.
begin;
create or replace function public.protect_school_admin_memberships() returns trigger
language plpgsql security definer set search_path=public as $$
declare target_user uuid; target_role public.membership_role;
begin
 if tg_op='DELETE' then target_user:=old.user_id; target_role:=old.role;
 else target_user:=new.user_id; target_role:=new.role;
 end if;
 if auth.role() <> 'service_role' and not public.is_platform_admin() then
  if exists(select 1 from public.user_profiles p where p.user_id=target_user and p.platform_role='MASTER_SUPER_ADMIN') then
   raise exception 'A school administrator cannot alter a platform administrator membership';
  end if;
  if tg_op='DELETE' then
   if target_role='SCHOOL_ADMIN' then raise exception 'Only platform administration can remove a School Admin'; end if;
   return old;
  elsif tg_op='INSERT' then
   if target_role='SCHOOL_ADMIN' then raise exception 'Only platform administration can assign School Admin'; end if;
   return new;
  else
   if target_role='SCHOOL_ADMIN' then raise exception 'Only platform administration can assign School Admin'; end if;
   if new.user_id is distinct from old.user_id or new.school_id is distinct from old.school_id then
    raise exception 'Membership ownership and tenant cannot be changed';
   end if;
   return new;
  end if;
 end if;
 if tg_op='DELETE' then return old; else return new; end if;
end $$;
commit;
