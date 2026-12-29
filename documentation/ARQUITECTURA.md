# Arquitectura

## Componentes
- **game/**: cliente Godot 4.4.1 (GDScript). Todo recurso del juego vive aquí (`res://`).
- **backend/cloudflare/** (fase 11): Worker + un Durable Object por sala, WebSockets.
- **backend/database/** (fase 10): migraciones SQL y políticas RLS de Supabase.
- **website/**: portal y descargas, publicado en Cloudflare (Worker `mario-cars`, `wrangler.jsonc`).

Las carpetas futuras se crean cuando tengan código.

## Estructura de game/
`autoload/` servicios globales · `scenes/` · `scripts/<sistema>/` · `audio/` · `textures/` · `tests/`
Se añadirán `characters/`, `vehicles/`, `maps/` (carga por nivel) y `objects/`.

## Gráficos
Las fases 1-4 usan el renderizador Compatibility. En la fase 5 (3D) se medirá
Forward+ en Windows y Mobile en Android antes de fijarlo.

## Supabase (diseño previsto)
- Proyecto **propio** para el juego, separado de otras aplicaciones.
- Auth de Supabase; `users_profiles.id` referencia `auth.users`.
- RLS en todas las tablas: cada jugador lee y escribe solo lo suyo.
- `race_results`, `player_rewards`, desbloqueos y estadísticas los escribe solo el servidor.

## Cloudflare (diseño previsto)
- El Worker valida el JWT de Supabase y entrega la conexión al Durable Object de la sala.
- El servidor decide salida, orden de meta, objetos y resultados; valida puntos de control,
  velocidad máxima y tiempos mínimos antes de guardar en Supabase.
- El cliente solo recibe la URL del Worker y la clave pública (anon) de Supabase.
