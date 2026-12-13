# hatebook

A parody social network that only connects you with people who hate the same things you do.

Static front end (`index.html`, no build step) on GitHub Pages, with Supabase for accounts, posts and moderation.

## Files

| File | What it does |
|---|---|
| `index.html` | The whole site. Talks to Supabase with the public publishable key. |
| `CNAME` | Tells GitHub Pages to serve `hatebook.cc`. |
| `schema.sql` | Base tables. Run first. |
| `upgrade.sql` | Signup trigger, reactions, server-side rules, feed/match/moderation functions, locked-down read policies. Run second. Safe to re-run. |

## Setup order

1. Supabase SQL Editor: run `schema.sql` (once), then `upgrade.sql`.
2. Supabase > Authentication > URL Configuration: Site URL `https://hatebook.cc`, redirect `https://hatebook.cc/**`.
3. Push the files to the repo root. GitHub Pages deploys on every commit.
4. Sign up on the site, then make yourself a moderator (swap in your email):
   ```sql
   update profiles set is_moderator = true
   where id = (select id from auth.users where email = 'YOU@EXAMPLE.COM');
   ```
   Reload the site and a **Moderation** link appears in the header.

## How the rules are enforced

- The page only shows what the database returns. Feed, matches and comments come from `security definer` functions that filter by shared hates, blocks, bans and reports. Direct reads of other people's posts, hates and profiles are blocked by row-level security.
- Threat and people-targeting filters run in the page (friendly message) **and** in database triggers (the real enforcement).
- Reporting: 3 open reports hide a post for everyone. Only moderators can see the queue or resolve reports, enforced in the database functions.
- Moderators can dismiss, remove, or remove and ban. Moderators can't ban other moderators.

## Known limits

- Keyword filters are easy to dodge with misspellings. Reports and moderators are the backstop.
- No rate limiting yet (posting, reporting, signups).
- Supabase's built-in email sender is limited to a few emails per hour. If "Confirm email" is on, signups will stall once you hit that. Turn confirmation off while testing, or connect your own SMTP.
- Never put the Supabase `secret` / `service_role` key in this repo. The publishable key in `index.html` is meant to be public.
