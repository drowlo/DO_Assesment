// Scope: Production Workload Subscription (sub-mr-workloads-prod-01)
targetScope = 'subscription'

@description('Enforce that all AKS container pods pull immutable @sha256 digests exclusively from acrmrprodshared01.azurecr.io')
resource aksTrustedRegistryPolicy 'Microsoft.Authorization/policyAssignments@2023-04-01' = {
  name: 'enforce-trusted-acr-sha256-digests'
  properties: {
    displayName: 'Enforce Trusted ACR Registry and Immutable SHA-256 Digests'
    description: 'Blocks pods using mutable tags or external container registries across production AKS clusters.'
    enforcementMode: 'Default'
    policyDefinitionId: '/providers/Microsoft.Authorization/policyDefinitions/febd0533-8e55-448f-b837-bd0e06f16469'
    parameters: {
      allowedContainerImagesRegex: {
        value: '^acrmrprodshared01\.azurecr\.io/.+@sha256:[a-f0-9]{64}$'
      }
    }
  }
}
