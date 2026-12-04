@minLength(2)
@maxLength(60)
@description('Globally unique web app name; the site is served at https://<name>.azurewebsites.net.')
param webAppName string

param location string = resourceGroup().location

@description('App Service plan SKU. F1 is free; use B1 or higher for Always On.')
param appServiceSku string = 'F1'

@allowed([
  'Development'
  'Production'
])
@description('ASP.NET Core environment. Development shows detailed error pages; switch back to Production when done debugging.')
param aspNetCoreEnvironment string = 'Development'

@description('Directory (tenant) ID where the app registration and guest users live. Can differ from the subscription tenant.')
param entraTenantId string = tenant().tenantId

@description('Application (client) ID of the Entra app registration.')
param clientId string

@secure()
@description('Client secret of the Entra app registration.')
param clientSecret string

resource plan 'Microsoft.Web/serverfarms@2023-12-01' = {
  name: 'plan-${webAppName}'
  location: location
  kind: 'linux'
  sku: {
    name: appServiceSku
  }
  properties: {
    reserved: true
  }
}

resource site 'Microsoft.Web/sites@2023-12-01' = {
  name: webAppName
  location: location
  kind: 'app,linux'
  properties: {
    serverFarmId: plan.id
    httpsOnly: true
    siteConfig: {
      linuxFxVersion: 'DOTNETCORE|10.0'
      ftpsState: 'Disabled'
      minTlsVersion: '1.2'
    }
  }
}

resource appSettings 'Microsoft.Web/sites/config@2023-12-01' = {
  parent: site
  name: 'appsettings'
  properties: {
    ASPNETCORE_ENVIRONMENT: aspNetCoreEnvironment
    AzureAd__Instance: environment().authentication.loginEndpoint
    AzureAd__TenantId: entraTenantId
    AzureAd__ClientId: clientId
    AzureAd__ClientCredentials__0__SourceType: 'ClientSecret'
    AzureAd__ClientCredentials__0__ClientSecret: clientSecret
  }
}

output siteUrl string = 'https://${site.properties.defaultHostName}'
