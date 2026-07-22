White-labeling changes for Lexocrates
===================================

What I changed
- `docker-compose.nginx.yml`: bind-mounts `./volumes/webrootcd` into nginx webroot so custom favicon/logo files can be served directly by nginx.
- `volumes/app/mattermost/config/root.html`: injected HTML/JS that sets the browser title to "Lexocrates Internal Communication Portal" and replaces visible occurrences of "Mattermost" (and images that reference it) with Lexocrates branding where possible.
- `volumes/webrootcd/README.md`: instructions where to place the provided images.
- `env.example`: default `DOMAIN` set to `msg.lexocrates.com` and added `MM_TEAMSETTINGS_SITENAME` example.
- `docker-compose.yml`: added `MM_TEAMSETTINGS_SITENAME` to the mattermost service environment so the site name can be overridden via env.

Important: I have NOT restarted or modified services. These repo changes prepare the VPS to serve Lexocrates assets when you place them in `./volumes/webrootcd` and restart the stack.

Operator steps (required)
1. Copy the Lexocrates logo files (provided separately) into `./volumes/webrootcd/` with the following names:
   - `favicon.ico`
   - `apple-touch-icon.png`
   - `lexocrates-logo.png` (primary logo)
   - `lexocrates-logo-white.png` (optional light variant)

Note: placeholder files have been created in `/opt/mattermost/volumes/webrootcd/`. Replace those placeholders with the actual binary image files provided in your attachments or copy them into the directory on the VPS before restarting the stack.

2. Update your `.env` or environment to set `DOMAIN=msg.lexocrates.com` (if desired) and ensure `MM_TEAMSETTINGS_SITENAME` is set to:

   MM_TEAMSETTINGS_SITENAME="Lexocrates Internal Communication Portal"

3. Restart the nginx and mattermost services:

```bash
sudo docker-compose -f docker-compose.yml -f docker-compose.nginx.yml down
sudo docker-compose -f docker-compose.yml -f docker-compose.nginx.yml up -d
```

Notes on what is changed in the UI
- Browser tab title will show "Lexocrates Internal Communication Portal".
- Favicons and Apple touch icons will be served from `./volumes/webrootcd`.
- The injected `root.html` performs text replacement and image swaps on page load and via a MutationObserver; it attempts to replace visible occurrences of the word "Mattermost" and images whose `src` or `alt` contain the term.

Items that cannot or should not be removed
- LICENSE and copyright headers: Must remain for legal and licensing compliance.
- Third-party copyright notices and attributions contained in source files and `LICENSE` files: should not be removed.
- Any references to Mattermost that are part of the server binaries (inside the upstream Docker image) such as compiled strings in the application code may remain until the app is modified upstream. The `root.html` and `MM_TEAMSETTINGS_SITENAME` will hide or override most visible strings in the web UI, but some edge cases (error messages produced by the server, deep links, or content inside images baked into the upstream web bundle) may still show Mattermost until replaced by official branding options or by replacing assets inside the Docker image.

If you want, I can:
- Attempt to automate uploading a custom logo to the Mattermost instance via the System Console API (requires admin credentials).
- Create a build script to inject static assets inside a custom nginx image or a custom Mattermost image to make the rebranding fully persistent without the root.html shim.
