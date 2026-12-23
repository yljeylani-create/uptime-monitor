Checks the sites in `sites.json` every hour with GitHub Actions and updates a [status page](https://yljeylani-create.github.io/uptime-monitor/). If a site goes down it opens an issue, and closes it when the site is back.

To run it locally:

```powershell
./tests.ps1
./check.ps1
```

If you want your own copy, edit `sites.json` and set the Pages source to GitHub Actions in the repo settings.

GitHub sometimes starts scheduled jobs late, so don't rely on it for urgent alerts.
