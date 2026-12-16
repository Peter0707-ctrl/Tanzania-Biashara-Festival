# Tanzania Biashara Festival — cPanel Deployment Rules (CRITICAL)

- **ONLY deployment root on cPanel:** `~/www.biasharafestival.co.tz`
- **NEVER touch, copy to, reset, or modify files or `.env` in `~`, `~/public`, `~/public_html`, or `~/biasharafestival.co.tz`.**
- Reason: `~` (`/home/reliancetech`) hosts the separate **Reliance (`reliancesolutions.co.tz`)** Laravel application. Any loop (`for d in ~ ...`) or `cp`/`sed` targeting `~` or `~/public` breaks `reliancesolutions.co.tz` (`index.html`, `.htaccess`, `.env`).
- Every cPanel deployment command for Tanzania Biashara Festival MUST start with `cd ~/www.biasharafestival.co.tz` and operate **strictly** inside `~/www.biasharafestival.co.tz`.
