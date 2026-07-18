# Instagram cookies

Instagram blocks anonymous downloads, so the downloader authenticates using **your
browser cookies** from a logged-in account.

> **Use a burner / secondary Instagram account.** You are handing these cookies to a
> local script. Never use an account you can't afford to have rate-limited or logged out.

## Export the cookies (2 minutes)

1. Log in to <https://www.instagram.com> in your browser with the account you want to use.
2. Install the **Cookie-Editor** extension
   ([Chrome](https://chromewebstore.google.com/detail/cookie-editor/hlkenndednhfkekhgcdicdfddnkalmdm) /
   [Firefox](https://addons.mozilla.org/firefox/addon/cookie-editor/)).
3. Open instagram.com, click the Cookie-Editor icon.
4. Click **Export → Export as Netscape** (this copies the cookies to your clipboard in the
   `cookies.txt` format the downloader needs — *not* JSON).
5. Save them to the file below:

```
~/.config/ig-ingest/cookies.txt
```

Create the folder first if needed:

```bash
mkdir -p ~/.config/ig-ingest
# then paste the exported cookies into ~/.config/ig-ingest/cookies.txt
```

## When to refresh

If downloads start failing with a login / checkpoint / rate-limit error, your cookies have
expired. Just repeat the export above to overwrite `cookies.txt`. The plugin will tell you
when this is the likely cause.

## Notes

- The file is `.gitignore`d and never leaves your machine.
- Format must be **Netscape**, not JSON. If you see `{ "name": ... }` you exported the wrong one.
