# hatebook

A parody social network that only connects you with people who hate the same things you do.

Static site (single `index.html`), no build step. Demo data is seeded; accounts and posts live in `localStorage`.

## Deploy to hatebook.cc with GitHub Pages

1. Create a repo (e.g. `APISLabsLLC/hatebook`) and push `index.html`, `CNAME`, `README.md`.
2. Repo Settings > Pages > Source: deploy from branch `main` / root.
3. At your domain registrar, add DNS records for `hatebook.cc`:
   - `A` records for `@`: `185.199.108.153`, `185.199.109.153`, `185.199.110.153`, `185.199.111.153`
   - `CNAME` for `www`: `<your-github-username-or-org>.github.io`
4. In Settings > Pages, confirm the custom domain `hatebook.cc` and tick "Enforce HTTPS" once the certificate is issued.

(Verify the A-record IPs against GitHub's current Pages docs before you set them.)

## Moderation (built in)

- **Post-time filters:** threats and "hate + group of people" sentences are blocked with a nudge to reword. Custom hates that name groups are rejected too.
- **Reporting:** `⚑ Report` on posts and comments, with reasons, a note, and an "also block" option. Reported content disappears for the reporter at once.
- **Auto-hide:** 3 open reports hide a post for everyone pending review.
- **Moderation queue:** `hatebook.cc/#mod`. Dismiss, remove, or remove and ban the author.
- **Rules page:** `hatebook.cc/#rules`.

The demo's moderation runs in the browser, so `#mod` has **no real access control**. Don't treat it as secure.

## Going real

`schema.sql` is a Supabase/Postgres schema (profiles, hates, posts, comments, blocks, reports, matching view, auto-hide view, row-level security with moderator roles). Run it, then swap the `localStorage` calls in `index.html` for Supabase queries. Also add a server-side version of the text filters (Edge Function or trigger); client-side checks are trivially bypassed.

## Roadmap ideas

- Real accounts and shared posts
- Minimum-overlap matching threshold
- Appeals flow for removed posts
- Rate limits on posting and reporting
