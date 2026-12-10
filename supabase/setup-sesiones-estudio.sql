-- ============================================================
-- Sesiones (ciclos de preparación) en Mi Estudio
-- Ejecutar en Supabase -> SQL Editor.
--
-- Hasta ahora todo el estudio era un solo ciclo. A partir de aquí cada fila lleva
-- el número de sesión en la columna 'ciclo':
--   * Sesión 1 (archivada, solo lectura): todo lo registrado hasta hoy.
--   * Sesión 2 (activa, del 14-dic-2026 al 11-mar-2027): arranca vacía, en 0 h.
--
-- El plan de cada sesión (materias, subtemas, metas, fechas) vive en index.html
-- (SESIONES_ESTUDIO). Esta migración NO borra ni modifica horas: solo agrega la
-- columna y etiqueta lo existente como Sesión 1. Es idempotente: se puede correr
-- más de una vez sin cambiar nada.
-- ============================================================

begin;

-- Horas registradas
alter table public.estudio              add column if not exists ciclo smallint;
update public.estudio              set ciclo = 1 where ciclo is null;

-- Subtemas marcados a mano y notas de la ruleta: tablas opcionales, solo si existen.
do $$
begin
  if to_regclass('public.subtemas_terminados') is not null then
    alter table public.subtemas_terminados add column if not exists ciclo smallint;
    update public.subtemas_terminados set ciclo = 1 where ciclo is null;
    -- El mismo subtema puede marcarse en cada sesión: la unicidad pasa a ser por sesión.
    alter table public.subtemas_terminados drop constraint if exists subtemas_terminados_tema_subtema_key;
    create unique index if not exists subtemas_terminados_ciclo_tema_subtema_key
      on public.subtemas_terminados (ciclo, tema, subtema);
  end if;
  if to_regclass('public.notas_estudio') is not null then
    alter table public.notas_estudio add column if not exists ciclo smallint;
    update public.notas_estudio set ciclo = 1 where ciclo is null;
  end if;
end $$;

create index if not exists estudio_ciclo_idx on public.estudio (ciclo);

commit;

-- ------------------------------------------------------------
-- Comprobación: la Sesión 1 tiene que mostrar las mismas horas que antes de
-- correr esto, y la Sesión 2 no debe aparecer (todavía no tiene filas).
-- ------------------------------------------------------------
select ciclo, tema, count(*) as filas, round(sum(minutos)/60.0, 2) as horas
  from public.estudio
 group by ciclo, tema
 order by ciclo, tema;
