-- Rotate mode (v0.8). Paste this whole file into the Supabase SQL editor and run it, once, on a
-- database that was set up before v0.8. Existing players and scores are kept, running it twice does
-- no harm, and the version of the game before v0.8 keeps working after it.
--
-- Rotate has no distance, so its distance_error is null. Its angle error can be far larger than in
-- the other modes: up to 315° asked for, plus a full turn the wrong way. The limits for Tabletop and
-- Walk stay as they were. The functions, and the review flag above 950 points, need no change.

begin;

alter table public.scores alter column distance_error drop not null;

alter table public.scores
  drop constraint if exists scores_mode_check,
  drop constraint if exists scores_distance_error_check,
  drop constraint if exists scores_angle_error_check,
  add constraint scores_mode_check check (mode in ('tabletop', 'walk', 'rotate')),
  add constraint scores_distance_error_check check (
    case when mode = 'rotate' then distance_error is null
    else distance_error is not null and abs(distance_error) <= 30 end),
  add constraint scores_angle_error_check check (abs(angle_error) <= case when mode = 'rotate' then 720 else 200 end);

commit;
