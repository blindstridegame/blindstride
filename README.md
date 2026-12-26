# Blindstride

A daily game of distance and rotation, played on a black screen. Memorize the challenge, then play it by feel in one of three modes. In Rotate, the default, you rotate the phone one way and then back the other. In Slide (experimental) you slide it along a table and rotate it. In Walk you walk the distance and rotate it. In the code and the database, Slide is called `tabletop`. Setup and debug options are at the top of `index.html`.

The game is one file, `index.html`. `supabase/schema.sql` sets up the leaderboard. The other files are for search engines, link previews and icons. The live site is https://www.blindstride.com, and it deploys from `main`.

## Leaderboard

Playing never needs a name. Posting a score does, and there is one global board per mode.

1. Create a Supabase project, paste `supabase/schema.sql` into its SQL editor and run it. It is safe to run again after a change, except that tables which already exist only change through the files in `supabase/migrations/`. A database set up before v0.8 needs `20261226000000_add_rotate_mode.sql`, best run before the new `index.html` is live.
2. Put the project URL, the publishable key and the PostHog project key in the constants under "leaderboard and analytics" in `index.html`. All three are public by design. Never add a secret or service-role key. While they are empty, the game works without a leaderboard or analytics.

Scores come from the player's phone, so they can be forged. The database only refuses implausible ones and second attempts. To review scores above 950, run `select * from public.scores where flagged` in the SQL editor.
