# SwapSchool – BNHS pilot

Static site (HTML + JS) with a free Supabase database shared by all students.

## 1. Create the database (about 5 minutes)
1. Sign up at supabase.com and create a new project (any region close to the Philippines, e.g. Singapore).
2. Open **SQL Editor > New query**, paste all of `supabase-setup.sql`, and press **Run**.
3. Open **Project Settings > API**. Copy the **Project URL** and the **anon public** key.
4. Paste both into `config.js`. The anon key is safe to publish. Never use the `service_role` key.

## 2. Deploy
Upload this folder to GitHub, then import the repo in Vercel and press Deploy.

## 3. Moderation (do this before launch)
- In Supabase **Table Editor > items**, set `status` to `hidden` to remove a post, or back to `open` to restore it.
  Posts with 3 reports are hidden automatically.
- Choose one teacher or adviser to check the table at least weekly.
- Photo files stay in **Storage > item-photos** after a post is deleted. Clear them occasionally.

## Pilot checklist
- Get written approval from the principal or SwapSchool adviser.
- Students are minors: keep meet-ups on campus, and tell students not to post faces or private information in photos.
- Review the school's data privacy rules (Data Privacy Act of 2012). The site stores name, section, optional photo, and a contact line.
- Free Supabase projects pause after a week of no activity. Open the dashboard once a week, or restore it if paused.
