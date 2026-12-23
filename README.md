# uptime-monitor

Checks the sites in `sites.json` every hour with GitHub Actions and updates a [status page](https://yljeylani-create.github.io/uptime-monitor/). Opens an issue when a site goes down and closes it when it's back.

Run it locally:

```powershell
./tests.ps1
./check.ps1
```

To use your own copy, edit `sites.json` and set the Pages source to GitHub Actions in the repo settings.

GitHub sometimes starts scheduled jobs late, so don't rely on it for urgent alerts.
