---
name: element-screenshots
description: Capture screenshots of CSS-selected page elements across viewports with the installed element-screenshots CLI. Use when a user asks to screenshot page sections or elements.
---

Run the installed CLI from `PATH`:

```sh
element-screenshots URL CSS_SELECTOR -o OUTPUT_DIR
```

- Only open URLs the user explicitly requested or approved. Pages execute scripts and may make network requests; the CLI has no login session.
- Inspect the page markup to choose a selector that matches only the requested element or section. Use Chromium-supported CSS selectors and check the CLI's match count before relying on the captures.
- To hide cookie banners or overlays in screenshots, pass `--hide '<selector>'` (for example, `--hide 'dialog.cookie-policy'`); this only hides them visually and does not change consent or block tracking.
- The default viewports are mobile, tablet, and desktop. Use `-b NAME=WIDTHxHEIGHT` to choose custom viewports.
- Save outputs in an explicit directory in the active workspace. Matching filenames are overwritten on later runs, and older extra files are not removed; check the target directory first.
- If the CLI or Chromium is unavailable, report the setup issue rather than installing dependencies or system packages without approval.
