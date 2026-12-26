-- ─── notifications_due ───────────────────────────────────
-- Same behavior as V004, plus one daily notification per user with everything
-- overdue: pending invoices past their due date and active services whose due
-- day of the current month has passed without an invoice.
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
  service_due_dates as (
    -- Due date of each active service in the current month, clamped to the
    -- last day of the month, for services with no invoice for that month.
    select s.id,
           s.user_id,
           s.name,
           make_date(
             extract(year from p_today)::int,
             extract(month from p_today)::int,
             least(
               s.due_day,
               extract(day from (date_trunc('month', p_today) + interval '1 month - 1 day'))::int
             )
           ) as due_date,
           (s.created_at at time zone p_timezone)::date as created_on
    from services s
    where s.is_active
      and s.due_day is not null
      and not exists (
        select 1
        from invoices i
        where i.service_id = s.id
          and i.month = extract(month from p_today)::int
          and i.year = extract(year from p_today)::int
      )
  ),
  overdue as (
    select i.user_id,
           s.name,
           p_today - i.due_date as days,
           false as missing
    from invoices i
    join services s on s.id = i.service_id
    where i.due_date < p_today
      and not i.paid
      and not i.cancelled

    union all

    -- A service created after its due day was never due this month.
    select sd.user_id,
           sd.name,
           p_today - sd.due_date,
           true
    from service_due_dates sd
    where sd.due_date < p_today
      and sd.created_on <= sd.due_date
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

    -- Services due today that have no invoice yet for the current month.
    select sd.user_id,
           'invoice_missing',
           'invoice_missing:' || sd.id || ':' || p_today,
           'Falta cargar la factura: ' || sd.name,
           sd.name || ' vence hoy y todavía no cargaste la factura de este mes. '
             || 'Ingresala para tenerla al día.'
    from service_due_dates sd
    where sd.due_date = p_today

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

    union all

    -- One notice per user with everything overdue, oldest first. The tag has
    -- no date so that each day replaces the previous notification.
    select o.user_id,
           'overdue',
           'overdue:' || o.user_id,
           case
             when count(*) = 1 then 'Vencida sin resolver: ' || min(o.name)
             else 'Vencidas sin resolver (' || count(*) || ')'
           end,
           case
             when count(*) > 1 then
               string_agg(
                 o.name || ' ('
                   || case when o.missing then 'sin cargar, ' else '' end
                   || 'hace ' || o.days || case when o.days = 1 then ' día' else ' días' end
                   || ')',
                 ', ' order by o.days desc, o.name
               ) || '.'
             when bool_or(o.missing) then
               'La factura de ' || min(o.name) || ' venció hace ' || min(o.days)
                 || case when min(o.days) = 1 then ' día' else ' días' end
                 || ' y todavía no la cargaste.'
             else
               'La factura de ' || min(o.name) || ' venció hace ' || min(o.days)
                 || case when min(o.days) = 1 then ' día' else ' días' end
                 || ' y sigue pendiente de pago.'
           end
    from overdue o
    group by o.user_id
  )
  select n.user_id, d.token, n.kind, n.tag, n.title, n.body
  from notices n
  join device_tokens d on d.user_id = n.user_id;
$$;

revoke all on function public.notifications_due(date, text)
  from public, anon, authenticated;
grant execute on function public.notifications_due(date, text) to service_role;
