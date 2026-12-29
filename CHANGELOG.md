# Changelog

## v0.11 (2026-12-29)

- Rotate and Slide show an animated graphic of the phone going flat on the table, with one blunt line and the mode's tip, on the home screen above START and on the screen after it.
- A soft warning when the phone is held tilted there, if motion readings are already allowed. It never blocks START or BEGIN.
- The results say so when an attempt was played tilted. The score still counts.
- How to play starts both modes with putting the phone flat on a table.
- `daily_started` and `practice_started` carry `start_tilt_deg`, and `daily_finished` and `practice_finished` carry `mean_tilt_deg` and `played_tilted`, in Rotate and Slide only.
- `?debug=1` has a tilt slider, also set by `&tilt=30`.
- Scoring, challenges, the leaderboard and Walk are unchanged.

## v0.10.1 (2026-12-28)

- AdSense publisher ID added, which turns on `/ads.txt`. No ads show yet, because the ad units have no numbers.

## v0.10 (2026-12-28)

- New pages: How to play, About, Privacy and Contact, linked from the home and results screens.
- Ad units below the results and below the leaderboard, `/ads.txt`, and a Ko-fi link. All are off until `config.js` is filled in.
- The `page_viewed` event now carries `referrer`, `utm_source`, `utm_medium` and `utm_campaign`.
- Each page has its own title, description and canonical address, and is in the sitemap.
- Gameplay, scoring and the leaderboard are unchanged.

## 2026-12-25

- v0.9.1: every daily Rotate challenge has two legs.
- v0.9: Rotate is two-step, comes first and is the default. Tabletop is now called Slide.
- v0.8: Rotate mode.
- v0.7, v0.7.1, v0.7.2: better slide measurement on a real table.
- v0.6.1: Vercel Web Analytics.
- v0.6: global leaderboard and display names.
- v0.5: QA fixes, share menu, link previews, icons and sitemap.
- v0.4: new look.
- v0.3: Tabletop mode.
- v0.2: a straight walk plus a rotation.
- v0.1: first version.
