# Extra root certificates for the climate image

`docker/Dockerfile.climate` adds every `*.crt` file in this folder to the image's
certificate store. This is needed only on a network that inspects HTTPS traffic
(a company proxy): downloads then fail inside the container with
`CERTIFICATE_VERIFY_FAILED ... unable to get local issuer certificate`, although
they work in the browser.

Certificates are not tracked in git (`.gitignore`); each user adds their own.

## Export the company root certificate (Windows)

Option 1, PowerShell, from the OPEN-PROM root: export all roots Windows trusts.

```powershell
Get-ChildItem Cert:\LocalMachine\Root, Cert:\CurrentUser\Root |
  ForEach-Object { "-----BEGIN CERTIFICATE-----`n" +
    [Convert]::ToBase64String($_.RawData, 'InsertLineBreaks') +
    "`n-----END CERTIFICATE-----" } |
  Set-Content -Encoding ascii docker/certs/windows-roots.crt
```

Option 2, browser: open https://zenodo.org, view the certificate, select the top
(root) certificate of the chain, export it as "Base-64 encoded X.509", and save it
here with the extension `.crt`.

Then rebuild:

```
docker build -t open-prom-climate:local -f docker/Dockerfile.climate .
```
