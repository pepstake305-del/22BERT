-- A player's referring partner is permanent.
--
-- Sign-up now requires a valid referral code, and the partner it names earns
-- commission on every deposit that player ever makes. So once a player has a
-- partner, nothing may clear or change it: not an admin, not the Supabase
-- dashboard, not deleting the partner.
--
-- The only players without a partner are partners' own betting accounts
-- (a partner is never their own referrer) and accounts made before codes were
-- required. Those stay null; a null can still be set once, but never undone.

-- 1. Deleting a partner used to null out every one of their players' links
--    (on delete set null). It is now refused while any player points at them.
alter table users drop constraint if exists users_referred_by_fkey;
alter table users add constraint users_referred_by_fkey
  foreign key (referred_by) references sub_admins(id) on delete restrict;

-- 2. Once set, referred_by can never be changed or cleared.
create or replace function users_referred_by_locked() returns trigger
language plpgsql as $$
begin
  if old.referred_by is not null and new.referred_by is distinct from old.referred_by then
    raise exception 'referred_by is permanent and cannot be changed'
      using errcode = 'check_violation';
  end if;
  return new;
end $$;

drop trigger if exists users_referred_by_locked on users;
create trigger users_referred_by_locked
  before update of referred_by on users
  for each row execute function users_referred_by_locked();
