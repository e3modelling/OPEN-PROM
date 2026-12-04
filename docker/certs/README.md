# Extra root certificates for the climate image

`docker/Dockerfile.climate` adds every `*.crt` file in this folder to the image's
certificate store. This is needed only on a network that inspects HTTPS traffic
(a company proxy): downloads then fail inside the container with
`CERTIFICATE_VERIFY_FAILED ... unable to get local issuer certificate`, although
they work in the browser.

Certificates are not tracked in git (`.gitignore`); each user adds their own.

## Export the company root certificate (Windows)

**Zscaler** (most company laptops): export only the Zscaler root, from the OPEN-PROM
root in PowerShell:

```powershell
Get-ChildItem Cert:\LocalMachine\Root, Cert:\CurrentUser\Root |
  Where-Object { $_.Subject -match 'Zscaler' } |
  ForEach-Object { "-----BEGIN CERTIFICATE-----`n" +
    [Convert]::ToBase64String($_.RawData, 'InsertLineBreaks') +
    "`n-----END CERTIFICATE-----" } |
  Set-Content -Encoding ascii docker/certs/zscaler-root.crt
```

Check that the file starts with `-----BEGIN CERTIFICATE-----`. If it is empty, the
certificate has another name on your machine: use option 1 below.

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

## Check

```
docker run --rm open-prom-climate:local /opt/rime/.venv/bin/python -c "import urllib.request; print(urllib.request.urlopen('https://zenodo.org').status)"
```

It should print `200`. If it still fails, list the certificates in the image:

```
docker run --rm open-prom-climate:local bash -c 'ls /usr/local/share/ca-certificates/extra; echo SSL_CERT_FILE=$SSL_CERT_FILE'
```

The `.crt` file must be listed and `SSL_CERT_FILE` must be
`/etc/ssl/certs/ca-certificates.crt`; otherwise the image is older than this setup:
pull the latest branch and rebuild.
