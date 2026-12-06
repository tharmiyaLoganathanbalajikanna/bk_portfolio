# Balaji Kanna Portfolio

The public portfolio and Portfolio Studio share one Flutter Web build. Studio at `/admin/dashboard` manages content, design, media, enquiries, and publishing history. The Node.js API checks admin sessions, forwards authorized operations to Supabase, and renders public search and sharing metadata. Postgres stores an editable draft and immutable versions. The public site reads the active published version.

## Local development

Use Flutter 3.44.1, Node.js 22, and the Supabase CLI. A local Supabase stack also requires Docker.

```sh
supabase start
supabase status
flutter pub get
flutter build web --no-web-resources-cdn
npm run dev
```

If an existing checkout has a cached web build from before the Studio upgrade, run `flutter clean` before rebuilding so Flutter regenerates its web plugin registrations.

Before starting Node, copy `.env.example` to `.env` and fill in the values from your local Supabase instance. Open `http://localhost:3000`. Use the same origin in the browser and in `SITE_URL`. With the Supabase variables empty, the local server serves the migrated portfolio with an email contact fallback.

| Environment variable | Value |
| --- | --- |
| `SITE_URL` | Site origin, such as `http://localhost:3000` or the production HTTPS custom domain |
| `SUPABASE_URL` | Supabase project API URL |
| `SUPABASE_PUBLISHABLE_KEY` | Publishable key or legacy anon key |
| `SUPABASE_SERVICE_ROLE_KEY` | Server-only secret key or legacy service-role key |

Keep the service-role key in the Node runtime environment. Keep `.env` and database backups out of version control.

## Database and admin account

The first migration creates the state, history, admin allowlist, private media library, enquiries, and contact rate limiting. The second migration seeds the original portfolio content. The third applies Modern Bento to untouched installations and keeps the first published version available. Existing edited drafts and saved choices are retained. Browser clients have no direct grants on the tables and do not receive Supabase session tokens or privileged keys.

1. For production, create a dedicated Supabase project, run `supabase link --project-ref PROJECT_REF`, then run `supabase db push`. A fresh local stack applies migrations during `supabase start`.
2. Disable new user signups and anonymous sign-ins in Supabase Authentication. Set a minimum password length of 12 and set **Site URL** to the app origin. Add `https://YOUR-DOMAIN/admin/reset` to the allowed redirect URLs. The local configuration includes `http://localhost:3000/admin/reset`.
3. In **Authentication → Email Templates → Reset password**, use the link below. Configure SMTP for production and verify delivery to the intended admin address. Local Supabase shows the intercepted email in the mail viewer printed by `supabase status`.

   ```html
   <a href="{{ .RedirectTo }}?token_hash={{ .TokenHash }}">Reset your portfolio password</a>
   ```

4. In **Authentication → Users**, create and confirm the admin user. Set a strong password, copy the user UUID, and add it through the Supabase SQL editor.

   ```sql
   insert into public.portfolio_admins (user_id) values ('ADMIN_USER_UUID');
   ```

   Removing the allowlist row revokes CMS access. Use one account per admin so version history can identify the author.

## Using Portfolio Studio

- Open `/admin/login`. The sidebar contains content, navigation, media, enquiries, SEO, themes, and publishing history.
- In **Layout Builder** at `/admin/layout`, change visibility, headings, and layouts for each viewport. Drag sections into position or use the arrow controls.
- In **Appearance Studio** at `/admin/appearance`, choose Minimal Professional, Luxury Dark, Modern Bento, Developer Studio, Creative Gradient, or Corporate Professional. Edit the design tokens and preview the working draft at desktop, tablet, or mobile width. **Saved preview** opens the last saved draft in a separate tab. Save custom themes by name to reuse a configuration.
- Upload or select a file while editing an attachment field. Replacing an attachment preserves its earlier file for history. The media library accepts PNG, JPEG, WebP, GIF, ICO, and PDF up to 4 MiB. To delete a file, first detach it from any draft. Published history retains the files it references for rollback.
- **Save draft** keeps changes private. **Publish** promotes the working edits and adds a history entry. New public visits pick up the new version immediately. An open public portfolio checks for a new published version every minute. **Discard draft** restores the currently published content to the editor. **Restore and publish** promotes a historical snapshot as a new version.
- The migration includes the five original projects, three experience entries, technical and QA skills, profile, biography, and contact details. The checkout contained no project screenshots, resume PDF, or URLs for its social buttons. Add those through the relevant editors.

## Tests and builds

```sh
npm test
flutter analyze
flutter test
flutter build web --release --no-web-resources-cdn
```

The Node suite exercises API behavior against a Supabase test double. The Flutter suite checks public layouts at mobile, tablet, and desktop widths, plus section order, visibility, theme preview, and mobile Studio navigation. The Flutter field metadata in `assets/studio/schema.json` is generated from `server/schema.mjs` with `node server/export-studio-schema.mjs`. Run the authentication, publishing, media, and enquiry smoke checks with your staging Supabase project before promoting a release.

## Deploy with GitHub and Vercel

1. Import the GitHub repository into Vercel and select the repository root. The Vercel configuration builds Flutter and routes the admin, API, media, SEO, and public portfolio requests. Add the four environment variables with Production scope. Use a separate Supabase project for Git previews.
2. Add the production custom domain in Vercel and configure its DNS records. Use that HTTPS origin as `SITE_URL` and in Supabase auth redirects. Sign in through the canonical domain.
3. Deploy from `main`. The GitHub workflow builds and tests the repository, and Vercel's Git integration deploys commits. Apply required database migrations before promoting an application version.
4. Verify `/`, `/admin/login`, `/admin/dashboard`, `/admin/appearance`, `/robots.txt`, and `/sitemap.xml`. Refresh a protected Studio route after signing in. Confirm an anonymous visitor cannot open `/admin/preview`. Test reset email delivery, save a draft, preview it, publish it, restore an earlier version, and submit an enquiry. Upload an image and PDF in staging to verify the storage connection.

Vercel is the configured hosting target because the checkout had no existing hosting configuration. A compatible host can serve the contents of `build/web` and the Node API if it implements the same routes.

## Backup and rollback

- For content and theme rollback, restore a version from **Version history**. This adds a history entry and keeps the version it replaced.
- For application rollback, promote the previous known-good Vercel deployment. The active Supabase version is independent of the application deployment.
- Use Supabase database backups or export portfolio data with `supabase db dump --linked --schema public --data-only -f portfolio-data.sql`. Export the private `portfolio-media` bucket separately through the Supabase Storage S3 endpoint, preserving object keys. Store database and media backups together in encrypted storage.
- Rehearse a restore in a separate project. Apply the migrations and restore Auth users before importing data that references their UUIDs. On a fresh destination, clear the seeded state and versions before loading a data-only export. Restore the media at the same object keys, verify the admin allowlist and active version, then test the new project through the application. Point production at the restored environment after validation.
