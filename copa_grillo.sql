-- =====================================================================
-- COPA GRILLO — tablas propias (NO tocan ninguna estadística de la liga)
-- Pegar TODO en Supabase → SQL Editor → Run. Se puede correr una sola vez.
-- =====================================================================

create table if not exists public.copa_ediciones (
  id bigint generated always as identity primary key,
  numero int not null unique,
  nombre text not null,
  fecha date,
  horario text,
  lugar text,
  precio text,
  reglamento text,          -- mismo formato que los comunicados: "## Título" y "• viñeta"
  video_url text,
  notas text,
  creado_en timestamptz not null default now()
);

create table if not exists public.copa_equipos (
  id bigint generated always as identity primary key,
  edicion_id bigint not null references public.copa_ediciones(id) on delete cascade,
  nombre text not null,
  color text not null,       -- color de fondo (hex)
  color_texto text not null, -- color de la letra sobre ese fondo
  orden int not null default 0,
  unique (edicion_id, nombre)
);

create table if not exists public.copa_jugadores (
  id bigint generated always as identity primary key,
  edicion_id bigint not null references public.copa_ediciones(id) on delete cascade,
  equipo_id bigint not null references public.copa_equipos(id) on delete cascade,
  nombre text not null,                              -- igual que en la web, para enlazar fotos y perfil
  jugador_id bigint references public.jugadores(id), -- vacío si nunca jugó en la liga
  unique (edicion_id, nombre)
);

create table if not exists public.copa_partidos (
  id bigint generated always as identity primary key,
  edicion_id bigint not null references public.copa_ediciones(id) on delete cascade,
  numero int not null,
  equipo_a_id bigint not null references public.copa_equipos(id),
  equipo_b_id bigint not null references public.copa_equipos(id),
  goles_a int not null default 0,
  goles_b int not null default 0,
  duracion_seg int,
  estado text not null default 'jugado' check (estado in ('jugado','suspendido')),
  ganador_equipo_id bigint references public.copa_equipos(id),
  por_penales boolean not null default false,
  nota text,
  unique (edicion_id, numero)
);

create table if not exists public.copa_goles (
  id bigint generated always as identity primary key,
  partido_id bigint not null references public.copa_partidos(id) on delete cascade,
  copa_jugador_id bigint not null references public.copa_jugadores(id) on delete cascade,
  orden int not null default 0,
  es_penal_definicion boolean not null default false, -- penales de desempate: NO suman como gol
  convertido boolean not null default true,
  asistencia_copa_jugador_id bigint references public.copa_jugadores(id)
);

create table if not exists public.copa_fotos (
  id bigint generated always as identity primary key,
  edicion_id bigint not null references public.copa_ediciones(id) on delete cascade,
  url text not null,
  epigrafe text,
  categoria text,   -- ej: 'campeon', 'trofeo', 'medallas', 'goleador', 'noche'
  orden int not null default 0
);

-- Seguridad: todos pueden LEER; nadie puede escribir desde la web (solo se carga desde el SQL Editor)
alter table public.copa_ediciones enable row level security;
alter table public.copa_equipos   enable row level security;
alter table public.copa_jugadores enable row level security;
alter table public.copa_partidos  enable row level security;
alter table public.copa_goles     enable row level security;
alter table public.copa_fotos     enable row level security;
drop policy if exists "copa lectura" on public.copa_ediciones;  create policy "copa lectura" on public.copa_ediciones for select using (true);
drop policy if exists "copa lectura" on public.copa_equipos;    create policy "copa lectura" on public.copa_equipos   for select using (true);
drop policy if exists "copa lectura" on public.copa_jugadores;  create policy "copa lectura" on public.copa_jugadores for select using (true);
drop policy if exists "copa lectura" on public.copa_partidos;   create policy "copa lectura" on public.copa_partidos  for select using (true);
drop policy if exists "copa lectura" on public.copa_goles;      create policy "copa lectura" on public.copa_goles     for select using (true);
drop policy if exists "copa lectura" on public.copa_fotos;      create policy "copa lectura" on public.copa_fotos     for select using (true);

-- =====================================================================
-- EDICIÓN 1 — Copa Triangular Grillo (jueves 3 de diciembre de 2026)
-- =====================================================================
insert into public.copa_ediciones (numero, nombre, fecha, horario, precio, reglamento)
values (1, 'Copa Triangular Grillo', '2026-12-03', '22 a 00 h', '$10.000 c/u (incluye agua)',
'## Formato
• Tres equipos de 6 jugadores. El que gana se queda en cancha y entra el equipo que esperaba.
• Partidos de 10 minutos o 2 goles (lo que llegue primero).
• En caso de empate: 1 penal cada uno hasta que uno erre.
• Penales en el partido: con carrera.
• Penales en la definición: sin carrera.

## Puntos
• Partido ganado: 2 pts.
• Partido ganado por penales: 1 pt.
• Los penales de la definición no cuentan como gol.

## Premios
• 🏆 Trofeo al equipo campeón.
• 🏅 Medallas para los dos equipos que perdieron.
• 🩳 Short al goleador del torneo.

## Importante
• La Copa Grillo no cuenta para las estadísticas generales de la liga.')
on conflict (numero) do nothing;

insert into public.copa_equipos (edicion_id, nombre, color, color_texto, orden)
select e.id, v.nombre, v.color, v.txt, v.orden
from public.copa_ediciones e,
     (values ('Claro','#F4F1EA','#161310',1), ('Oscuro','#1E1B17','#F0E7D2',2), ('Rojo','#B33B22','#FFFFFF',3)) as v(nombre,color,txt,orden)
where e.numero = 1
on conflict (edicion_id, nombre) do nothing;

insert into public.copa_jugadores (edicion_id, equipo_id, nombre, jugador_id)
select e.id, q.id, v.jugador, (select j.id from public.jugadores j where j.nombre = v.jugador limit 1)
from public.copa_ediciones e
join (values
  ('Claro','Tomi El Mago'),('Claro','Mateo'),('Claro','Mecha'),('Claro','Pedro'),('Claro','Pipe'),('Claro','Rafa'),
  ('Oscuro','Valen'),('Oscuro','Pablo'),('Oscuro','Tiago'),('Oscuro','Kava'),('Oscuro','Gutman'),('Oscuro','Pelu'),
  ('Rojo','Chiappe'),('Rojo','Lauti Silva'),('Rojo','Leon'),('Rojo','Rama'),('Rojo','Maldinito'),('Rojo','Ian')
) as v(equipo, jugador) on true
join public.copa_equipos q on q.edicion_id = e.id and q.nombre = v.equipo
where e.numero = 1
on conflict (edicion_id, nombre) do nothing;

-- partidos: equipo A / equipo B tal como en la planilla, duración en segundos
insert into public.copa_partidos (edicion_id, numero, equipo_a_id, equipo_b_id, goles_a, goles_b, duracion_seg, estado, ganador_equipo_id, por_penales, nota)
select e.id, v.num, a.id, b.id, v.ga, v.gb, v.seg, v.estado, g.id, v.pen, v.nota
from public.copa_ediciones e
join (values
  ( 1,'Claro','Oscuro',0,1,600,'jugado','Oscuro',false,null),
  ( 2,'Oscuro','Rojo',0,2,327,'jugado','Rojo',false,null),
  ( 3,'Rojo','Claro',0,1,600,'jugado','Claro',false,null),
  ( 4,'Oscuro','Claro',0,2,326,'jugado','Claro',false,null),
  ( 5,'Rojo','Claro',0,2,322,'jugado','Claro',false,null),
  ( 6,'Oscuro','Claro',0,2,466,'jugado','Claro',false,null),
  ( 7,'Claro','Rojo',1,2,468,'jugado','Rojo',false,null),
  ( 8,'Oscuro','Rojo',0,2,466,'jugado','Rojo',false,null),
  ( 9,'Rojo','Claro',0,2,237,'jugado','Claro',false,null),
  (10,'Claro','Oscuro',1,2,572,'jugado','Oscuro',false,null),
  (11,'Rojo','Oscuro',1,1,600,'jugado','Oscuro',true,'Penales: erró Maldinito (Rojo) y convirtió Valen (Oscuro).'),
  (12,'Oscuro','Claro',1,2,189,'jugado','Claro',false,null),
  (13,'Rojo','Claro',0,2,503,'jugado','Claro',false,null),
  (14,'Oscuro','Claro',1,2,434,'jugado','Claro',false,null),
  (15,'Rojo','Claro',0,0,244,'suspendido',null,false,'Se cortó por la hora.')
) as v(num, ea, eb, ga, gb, seg, estado, ganador, pen, nota) on true
join public.copa_equipos a on a.edicion_id = e.id and a.nombre = v.ea
join public.copa_equipos b on b.edicion_id = e.id and b.nombre = v.eb
left join public.copa_equipos g on g.edicion_id = e.id and g.nombre = v.ganador
where e.numero = 1
on conflict (edicion_id, numero) do nothing;

-- goles (en el orden de la planilla) y penales de la definición
insert into public.copa_goles (partido_id, copa_jugador_id, orden, es_penal_definicion, convertido)
select p.id, cj.id, v.orden, v.penal, v.conv
from public.copa_ediciones e
join (values
  ( 1,'Valen',1,false,true),
  ( 2,'Rama',1,false,true), ( 2,'Maldinito',2,false,true),
  ( 3,'Pedro',1,false,true),
  ( 4,'Rafa',1,false,true), ( 4,'Mecha',2,false,true),
  ( 5,'Mecha',1,false,true), ( 5,'Tomi El Mago',2,false,true),
  ( 6,'Tomi El Mago',1,false,true), ( 6,'Rafa',2,false,true),
  ( 7,'Rama',1,false,true), ( 7,'Chiappe',2,false,true), ( 7,'Pipe',3,false,true),
  ( 8,'Leon',1,false,true), ( 8,'Maldinito',2,false,true),
  ( 9,'Tomi El Mago',1,false,true), ( 9,'Tomi El Mago',2,false,true),
  (10,'Valen',1,false,true), (10,'Gutman',2,false,true), (10,'Tomi El Mago',3,false,true),
  (11,'Pablo',1,false,true), (11,'Rama',2,false,true),
  (11,'Maldinito',3,true,false), (11,'Valen',4,true,true),
  (12,'Mecha',1,false,true), (12,'Pedro',2,false,true), (12,'Gutman',3,false,true),
  (13,'Rafa',1,false,true), (13,'Mecha',2,false,true),
  (14,'Pedro',1,false,true), (14,'Rafa',2,false,true), (14,'Valen',3,false,true)
) as v(num, jugador, orden, penal, conv) on true
join public.copa_partidos p on p.edicion_id = e.id and p.numero = v.num
join public.copa_jugadores cj on cj.edicion_id = e.id and cj.nombre = v.jugador
where e.numero = 1
  and not exists (select 1 from public.copa_goles x where x.partido_id = p.id);

-- control rápido: debería dar 15 partidos, 18 jugadores, 30 goles + 2 penales
select (select count(*) from public.copa_partidos) as partidos,
       (select count(*) from public.copa_jugadores) as jugadores,
       (select count(*) from public.copa_goles where not es_penal_definicion) as goles,
       (select count(*) from public.copa_goles where es_penal_definicion) as penales_definicion,
       (select string_agg(nombre, ', ') from public.copa_jugadores where jugador_id is null) as sin_ficha_en_la_liga;
