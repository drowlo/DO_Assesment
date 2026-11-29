package meridianridge.azure.guardrails

deny[msg] {
  resource := input.resource_changes[_]
  resource.type == "azurerm_storage_account"
  resource.change.after.allow_nested_items_to_be_public == true
  msg := sprintf("SECURITY VIOLATION: Storage account '%s' must set allow_nested_items_to_be_public = false", [resource.address])
}

deny[msg] {
  resource := input.resource_changes[_]
  resource.type == "azurerm_storage_account"
  resource.change.after.min_tls_version != "TLS1_2"
  msg := sprintf("SECURITY VIOLATION: Storage account '%s' must enforce min_tls_version = 'TLS1_2'", [resource.address])
}

deny[msg] {
  resource := input.resource_changes[_]
  resource.type == "azurerm_key_vault"
  resource.change.after.purge_protection_enabled != true
  msg := sprintf("SECURITY VIOLATION: Key Vault '%s' must enable purge_protection_enabled = true", [resource.address])
}

deny[msg] {
  resource := input.resource_changes[_]
  resource.type == "azurerm_postgresql_flexible_server"
  resource.change.after.public_network_access_enabled == true
  msg := sprintf("SECURITY VIOLATION: PostgreSQL server '%s' must disable public_network_access_enabled and use Private Endpoints", [resource.address])
}
