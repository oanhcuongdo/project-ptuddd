create or replace function public.export_my_data(p_expected_owner_uid text)
returns jsonb
language plpgsql
stable
security invoker
set search_path = ''
as $$
declare
  v_owner_uid text := public.current_owner_uid();
begin
  if nullif(v_owner_uid, '') is null or v_owner_uid is distinct from p_expected_owner_uid then
    raise exception 'Privacy operation owner does not match authenticated account' using errcode = '42501';
  end if;
  return public.export_my_data();
end;
$$;

create or replace function public.delete_my_data(
  p_expected_owner_uid text,
  p_validate_only boolean
)
returns jsonb
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_owner_uid text := public.current_owner_uid();
begin
  if nullif(v_owner_uid, '') is null or v_owner_uid is distinct from p_expected_owner_uid then
    raise exception 'Privacy operation owner does not match authenticated account' using errcode = '42501';
  end if;
  if p_validate_only is not false then
    return jsonb_build_object('owner_uid', v_owner_uid);
  end if;
  return public.delete_my_data();
end;
$$;

revoke all on function public.export_my_data(text) from public, anon;
revoke all on function public.delete_my_data(text, boolean) from public, anon;
grant execute on function public.export_my_data(text) to authenticated;
grant execute on function public.delete_my_data(text, boolean) to authenticated;
