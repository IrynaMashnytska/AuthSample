#requires -Version 5.1
<#
.SYNOPSIS
  One-time registration of the web app in Microsoft Entra ID (app registration + enterprise application + client secret).
  Run after `az login` as a user allowed to create app registrations.
.EXAMPLE
  ./infra/register-entra-app.ps1 -WebAppName authsample-iryna-40381
#>
param(
    [Parameter(Mandatory)] [string] $WebAppName,
    [string] $DisplayName = 'AuthSample-WebApp',
    [int] $SecretYears = 1
)

$ErrorActionPreference = 'Stop'
$siteHost = "$WebAppName.azurewebsites.net"
$tenantId = az account show --query tenantId -o tsv

$clientId = az ad app list --display-name $DisplayName --query "[0].appId" -o tsv
if (-not $clientId) {
    $clientId = az ad app create --display-name $DisplayName --sign-in-audience AzureADMyOrg `
        --web-redirect-uris "https://$siteHost/signin-oidc" "https://localhost:44321/signin-oidc" `
        --web-home-page-url "https://$siteHost/" --query appId -o tsv
    az ad app update --id $clientId --set "web.logoutUrl=https://$siteHost/signout-oidc"
    Write-Host "Created app registration '$DisplayName'."
} else {
    Write-Host "App registration '$DisplayName' already exists; reusing it."
}

# The service principal is what appears under Entra ID > Enterprise applications.
if (-not (az ad sp list --filter "appId eq '$clientId'" --query "[0].id" -o tsv)) {
    az ad sp create --id $clientId | Out-Null
    Write-Host 'Created enterprise application (service principal).'
}

$secret = az ad app credential reset --id $clientId --append --display-name github-deploy --years $SecretYears --query password -o tsv

Write-Host ''
Write-Host 'Add these in GitHub > Settings > Secrets and variables > Actions:'
Write-Host "  variable AZURE_CLIENT_ID_WEBAPP  = $clientId"
Write-Host "  secret   WEBAPP_CLIENT_SECRET    = $secret"
Write-Host "Tenant: $tenantId"
Write-Host 'The secret is shown only once. Do not commit it.'
