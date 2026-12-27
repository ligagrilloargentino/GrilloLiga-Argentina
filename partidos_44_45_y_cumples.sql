-- =====================================================================
-- Partidos #44 (10/12) y #45 (17/12) + fechas de nacimiento (para el Calendario)
-- Pegar TODO en Supabase → SQL Editor → Run. Se puede correr más de una vez: no duplica nada.
-- =====================================================================

-- 1) Jugadores que podrían no existir todavía (si ya existen, no se tocan)
insert into public.jugadores (nombre, debut)
select v.n, '2026-12-10'
from (values ('Agus Chelsea'),('Axel Laspada'),('Juan Cruz Mafia'),('Mateo Rosa'),('Joel')) as v(n)
where not exists (select 1 from public.jugadores j where lower(j.nombre) = lower(v.n));

-- 2) Partido del 10 de diciembre: Oscuro 6 - Claro 4
with p as (
  insert into public.partidos (numero, titulo, fecha, goles_oscuro, goles_claro, youtube_url)
  select coalesce(max(numero), 0) + 1, '10 de diciembre - FIN DE AÑO MUCHOS SUPLENTES', '2026-12-10', 6, 4, 'https://youtu.be/1o0bRE3vs_0'
  from public.partidos
  having not exists (select 1 from public.partidos where fecha = '2026-12-10')
  returning id
)
insert into public.participaciones (partido_id, jugador_id, equipo, goles, asistencias, goles_en_contra_propios)
select p.id, j.id, v.e, v.g, v.a, v.ec
from p
cross join (values
  ('Maldinito','oscuro',2,0,0), ('Juan Cruz Mafia','oscuro',2,0,0), ('Pablo','oscuro',1,1,0),
  ('Lauti Silva','oscuro',0,0,0), ('Pelu','oscuro',0,1,0), ('Axel Laspada','oscuro',1,1,0),
  ('Chiappe','claro',0,0,0), ('Mateo','claro',1,0,0), ('Rafa','claro',0,0,0),
  ('Agus Chelsea','claro',0,0,0), ('Mateo Rosa','claro',1,0,0), ('Joel','claro',2,2,0)
) as v(n, e, g, a, ec)
join public.jugadores j on lower(j.nombre) = lower(v.n);

-- 3) Partido del 17 de diciembre: Oscuro 8 - Claro 12 (1 gol en contra de Maldinito y 1 de Tomi)
with p as (
  insert into public.partidos (numero, titulo, fecha, goles_oscuro, goles_claro, youtube_url)
  select coalesce(max(numero), 0) + 1, '17 de diciembre - ULTIMO PARTIDO DEL AÑO - A OSCURO SE LE BAJO LA TANGUITA', '2026-12-17', 8, 12, 'https://youtu.be/qBoCjyOnCmI'
  from public.partidos
  having not exists (select 1 from public.partidos where fecha = '2026-12-17')
  returning id
)
insert into public.participaciones (partido_id, jugador_id, equipo, goles, asistencias, goles_en_contra_propios)
select p.id, j.id, v.e, v.g, v.a, v.ec
from p
cross join (values
  ('Chiappe','oscuro',0,0,0), ('Tomi El Mago','oscuro',2,2,1), ('Rafa','oscuro',0,1,0),
  ('Valen','oscuro',0,2,0), ('Leon','oscuro',4,1,0), ('Lauti Silva','oscuro',1,0,0),
  ('Mateo','claro',0,1,0), ('Pelu','claro',0,0,0), ('Maldinito','claro',3,2,1),
  ('Pipe','claro',1,2,0), ('Pablo','claro',4,2,0), ('Pedro','claro',3,0,0)
) as v(n, e, g, a, ec)
join public.jugadores j on lower(j.nombre) = lower(v.n);

-- 4) Fechas de nacimiento del Excel "Datos_Jugadores_GrilloLiga.xlsx" (solo completa las que estén vacías)
update public.jugadores j set fecha_nacimiento = v.f::date
from (values
  ('Arbol','2003-04-14'),
  ('Barba','1999-04-14'),
  ('Chiappe','1999-12-21'),
  ('Chino','2001-08-23'),
  ('Ciro','2003-10-09'),
  ('Dani T','1998-11-30'),
  ('Diego Bustos','1999-10-01'),
  ('Fabri','2001-06-12'),
  ('Gasti','1990-07-27'),
  ('Gutman','2003-08-04'),
  ('Kava','2002-09-04'),
  ('Lauti Aguirre','1999-09-21'),
  ('Lauti Silva','2001-11-13'),
  ('Leon','2007-02-19'),
  ('Maldinito','2009-04-16'),
  ('Manu','1997-03-13'),
  ('Marianito','2005-04-25'),
  ('Mateo','2000-04-09'),
  ('Mati','1999-01-27'),
  ('Mecha','2000-06-15'),
  ('Miriam','1997-02-12'),
  ('Nahue','2001-06-26'),
  ('Nahue Cuervo','2001-07-17'),
  ('Nico','1994-01-26'),
  ('Pablo','1999-09-11'),
  ('Pedro','2003-11-14'),
  ('Pelu','2004-06-21'),
  ('Pepe','2000-08-19'),
  ('Pipe','2003-11-14'),
  ('Rafa','2004-06-25'),
  ('Tadeo','2000-09-25'),
  ('Tiago','1999-02-23'),
  ('Tobi','2000-09-13'),
  ('Tomi El Mago','2003-10-02'),
  ('Tomi Sarya','2001-11-06'),
  ('Valen','2000-10-24')
) as v(n, f)
where lower(j.nombre) = lower(v.n) and j.fecha_nacimiento is null;

-- Control: los dos partidos con 12 jugadores cada uno, y cuántos jugadores tienen cumpleaños
select p.numero, p.fecha, p.goles_oscuro || '-' || p.goles_claro as oscuro_claro, count(pt.id) as jugadores,
       sum(pt.goles) as goles_de_jugadores, sum(pt.goles_en_contra_propios) as en_contra,
       (select count(*) from public.jugadores where fecha_nacimiento is not null) as con_cumple
from public.partidos p left join public.participaciones pt on pt.partido_id = p.id
where p.fecha in ('2026-12-10','2026-12-17')
group by p.numero, p.fecha, p.goles_oscuro, p.goles_claro order by p.numero;
