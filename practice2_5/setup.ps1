param([string]$PgBin = "C:\Program Files\PostgreSQL\19\bin", [string]$DbHost = "localhost", [int]$Port = 5432)
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$env:PGHOST = $DbHost
$env:PGPORT = "$Port"
$env:PGUSER = "postgres"
function Pg([string]$Tool, [string[]]$ArgList) {
    & (Join-Path $PgBin ($Tool + '.exe')) @ArgList
    if ($LASTEXITCODE -ne 0) { throw "$Tool failed: $LASTEXITCODE" }
}
# Use a fresh, dedicated training database. Never overwrite an existing one.
Pg 'createdb' @('docs_admin_lab')
Pg 'psql' @('-d','docs_admin_lab','-v','ON_ERROR_STOP=1','-f','01_seed.sql')
Pg 'psql' @('-d','docs_admin_lab','-v','ON_ERROR_STOP=1','-f','02_roles.sql')
# Enter distinct passwords interactively; do not store them in Git.
Pg 'psql' @('-d','docs_admin_lab','-c','\password lab25_analyst')
Pg 'psql' @('-d','docs_admin_lab','-c','\password lab25_operator')
Pg 'psql' @('-d','docs_admin_lab','-c','\password lab25_auditor')
Pg 'psql' @('-d','docs_admin_lab','-v','ON_ERROR_STOP=1','-f','03_grants.sql')
Pg 'psql' @('-d','docs_admin_lab','-v','ON_ERROR_STOP=1','-f','04_verify.sql')
Pg 'psql' @('-d','docs_admin_lab','-v','ON_ERROR_STOP=1','-f','05_permissions.sql')
Pg 'psql' @('-d','docs_admin_lab','-v','ON_ERROR_STOP=1','-f','06_default_privileges.sql')
Write-Host 'Run the role tests and REVOKE/GRANT exercise before backup_restore.ps1.'
