-- Supabase SQL Schema for the25thaudio

-- Enable RLS
alter database postgres set "app.jwt_secret" to 'your-jwt-secret';

-- Users table (extends Supabase auth.users)
create table public.users (
  id uuid references auth.users(id) on delete cascade primary key,
  folder_bookmark text,
  created_at timestamptz default now() not null
);

alter table public.users enable row level security;
create policy "Users can read own data" on public.users for select using (auth.uid() = id);
create policy "Users can insert own data" on public.users for insert with check (auth.uid() = id);
create policy "Users can update own data" on public.users for update using (auth.uid() = id);

-- Tracks
create table public.tracks (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references public.users(id) on delete cascade not null,
  filename text not null,
  relative_path text not null,
  duration_seconds integer not null default 0,
  created_at timestamptz default now() not null,
  unique(user_id, relative_path)
);

alter table public.tracks enable row level security;
create policy "Users can manage own tracks" on public.tracks for all using (auth.uid() = user_id);

-- Playlists
create table public.playlists (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references public.users(id) on delete cascade not null,
  name text not null,
  created_at timestamptz default now() not null
);

alter table public.playlists enable row level security;
create policy "Users can manage own playlists" on public.playlists for all using (auth.uid() = user_id);

-- Playlist tracks (join table with ordering)
create table public.playlist_tracks (
  id uuid default gen_random_uuid() primary key,
  playlist_id uuid references public.playlists(id) on delete cascade not null,
  track_id uuid references public.tracks(id) on delete cascade not null,
  position integer not null default 0
);

alter table public.playlist_tracks enable row level security;
create policy "Users can manage own playlist tracks" on public.playlist_tracks
  for all using (
    exists (
      select 1 from public.playlists p where p.id = playlist_id and p.user_id = auth.uid()
    )
  );

-- Listening sessions
create table public.listening_sessions (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references public.users(id) on delete cascade not null,
  track_id uuid references public.tracks(id) on delete cascade not null,
  started_at timestamptz not null,
  ended_at timestamptz,
  seconds_listened integer not null default 0
);

alter table public.listening_sessions enable row level security;
create policy "Users can manage own sessions" on public.listening_sessions for all using (auth.uid() = user_id);

-- Indexes
create index idx_tracks_user on public.tracks(user_id);
create index idx_playlists_user on public.playlists(user_id);
create index idx_playlist_tracks_playlist on public.playlist_tracks(playlist_id);
create index idx_listening_sessions_user on public.listening_sessions(user_id);
create index idx_listening_sessions_started on public.listening_sessions(user_id, started_at);
