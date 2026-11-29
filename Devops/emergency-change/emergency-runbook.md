# Controlled Emergency Change Runbook (SOP-OPS-014)

## 1. Eligibility
- Active **Severity-1** or **Severity-2** production incident confirmed in ServiceNow (`INC-XXXXX`).
- Standard 45-minute canary cycle poses unacceptable customer impact.

## 2. Execution Steps
1. Branch from `main` as `hotfix/INC-XXXXX-summary`.
2. Trigger pipeline with `emergencyHotfixMode: true` and `incidentTicketId: 'INC-XXXXX'`.
3. Non-negotiable gates enforced (~6–8 minutes total): Unit Tests, Gitleaks, Trivy CRITICAL, Notation HSM Signing, and Incident Commander approval on `mr-prod-emergency`.
4. If live cluster intervention is required, activate `Azure Kubernetes Service RBAC Writer` in Microsoft Entra PIM (max 2h, MFA + ticket ID + approval).
5. Complete mandatory reconciliation (full integration test run, merge back to `main`, and PIR link) within 24 hours before `func-mr-emergency-reconciler` locks standard feature releases.
