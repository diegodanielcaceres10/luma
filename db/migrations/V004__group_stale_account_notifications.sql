-- ─── notifications_due ───────────────────────────────────
-- Same behavior as V003, except that the stale accounts of a user are grouped
-- into a single notification instead of one per account. Invoice notices are
-- still sent one by one.
create or replace function public.notifications_due(
  p_today    date,
  p_timezone text
)
returns table (
  user_id uuid,
  token   text,
  kind    text,
  tag     text,
  title   text,
  body    text
)
language sql
stable
security definer
set search_path = public
as $$
  with stale_accounts as (
    -- Active accounts whose balance has not changed for 5 or more calendar
    -- days, counted in the given time zone.
    select a.user_id,
           a.name,
           p_today - (a.balance_updated_at at time zone p_timezone)::date as days
    from accounts a
    where a.is_active
      and p_today - (a.balance_updated_at at time zone p_timezone)::date >= 5
  ),
  notices as (
    -- Pending invoices that expire today (inactive services included).
    select i.user_id,
           'invoice_due'::text as kind,
           'invoice_due:' || i.id || ':' || p_today as tag,
           'Vence hoy: ' || s.name as title,
           'La factura de ' || s.name || ' vence hoy.' as body
    from invoices i
    join services s on s.id = i.service_id
    where i.due_date = p_today
      and not i.paid
      and not i.cancelled

    union all

    -- Active services whose due day is today (clamped to the last day of the
    -- month) and that have no invoice yet for the current month.
    select s.user_id,
           'invoice_missing',
           'invoice_missing:' || s.id || ':' || p_today,
           'Falta cargar la factura: ' || s.name,
           s.name || ' vence hoy y todavía no cargaste la factura de este mes. '
             || 'Ingresala para tenerla al día.'
    from services s
    where s.is_active
      and s.due_day is not null
      and least(
            s.due_day,
            extract(day from (date_trunc('month', p_today) + interval '1 month - 1 day'))::int
          ) = extract(day from p_today)::int
      and not exists (
        select 1
        from invoices i
        where i.service_id = s.id
          and i.month = extract(month from p_today)::int
          and i.year = extract(year from p_today)::int
      )

    union all

    -- One notice per user, listing the most outdated accounts first.
    select sa.user_id,
           'account_stale',
           'account_stale:' || sa.user_id || ':' || p_today,
           case
             when count(*) = 1 then 'Cuenta sin actualizar: ' || min(sa.name)
             else 'Cuentas sin actualizar (' || count(*) || ')'
           end,
           case
             when count(*) = 1 then
               'Hace ' || min(sa.days) || ' días que no se actualiza el saldo de '
                 || min(sa.name) || '. Revisá si te falta cargar movimientos.'
             else
               'Revisá si te falta cargar movimientos en: '
                 || string_agg(
                      sa.name || ' (' || sa.days || ' días)', ', '
                      order by sa.days desc, sa.name
                    )
                 || '.'
           end
    from stale_accounts sa
    group by sa.user_id
  )
  select n.user_id, d.token, n.kind, n.tag, n.title, n.body
  from notices n
  join device_tokens d on d.user_id = n.user_id;
$$;

revoke all on function public.notifications_due(date, text)
  from public, anon, authenticated;
grant execute on function public.notifications_due(date, text) to service_role;
