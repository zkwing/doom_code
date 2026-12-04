<#
.SYNOPSIS
  Idempotent installer, updater, and uninstaller for doom-code across Antigravity, Claude Code, Cursor, and Codex.

.EXAMPLE
  .\scripts\sync.ps1 -Target all -DryRun
  .\scripts\sync.ps1 -Target antigravity,claude
  .\scripts\sync.ps1 -Target claude -Uninstall
#>

[CmdletBinding()]
param(
  [ValidateSet("all", "antigravity", "claude", "cursor", "codex")]
  [string[]]$Target = @("all"),
  [switch]$Uninstall,
  [switch]$SkipRules,
  [switch]$DryRun,
  [string]$HomeRoot = $HOME
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$RepoRoot = Split-Path -Parent $PSScriptRoot
$PluginSrc = Join-Path $RepoRoot "plugins\doom-code"
$SkillSrc = Join-Path $PluginSrc "skills\doom-code"
$RuleSrc = Join-Path $PluginSrc "rules\AGENTS.md"

function Read-Utf8Text([string]$Path) {
  return [System.IO.File]::ReadAllText($Path, $Utf8NoBom)
}

function Write-Utf8Text([string]$Path, [string]$Text) {
  $parent = Split-Path -Parent $Path
  if ($parent -and !(Test-Path $parent)) {
    New-Item -ItemType Directory -Force -Path $parent | Out-Null
  }
  [System.IO.File]::WriteAllText($Path, $Text, $Utf8NoBom)
}

function Get-VerifiedVersion {
  $agyManifest = (Read-Utf8Text (Join-Path $PluginSrc "plugin.json")) | ConvertFrom-Json
  $claudeManifest = (Read-Utf8Text (Join-Path $PluginSrc ".claude-plugin\plugin.json")) | ConvertFrom-Json
  $marketManifest = (Read-Utf8Text (Join-Path $RepoRoot ".claude-plugin\marketplace.json")) | ConvertFrom-Json

  $vAgy = $agyManifest.version
  $vClaude = $claudeManifest.version
  $vMarket = ($marketManifest.plugins | Where-Object { $_.name -eq "doom-code" } | Select-Object -First 1).version

  if ([string]::IsNullOrWhiteSpace($vAgy) -or $vAgy -ne $vClaude -or $vAgy -ne $vMarket) {
    throw "Version mismatch across manifests: plugin.json=$vAgy, .claude-plugin/plugin.json=$vClaude, marketplace.json=$vMarket"
  }
  return $vAgy
}

function Remove-PathSafely([string]$Path) {
  if (!(Test-Path $Path)) { return }
  $item = Get-Item -Force $Path
  if ($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) {
    $item.Delete()
  } else {
    Remove-Item -Recurse -Force $Path
  }
}

function Sync-Directory([string]$Src, [string]$Dst, [string]$Label) {
  if ($DryRun) {
    Write-Output "[DRY-RUN] Sync $Label -> $Dst"
    return
  }
  $parent = Split-Path -Parent $Dst
  if (!(Test-Path $parent)) {
    New-Item -ItemType Directory -Force -Path $parent | Out-Null
  }
  Remove-PathSafely $Dst
  Copy-Item -Recurse -Force $Src $Dst
  Write-Output "[OK] Synced $Label -> $Dst"
}

function Remove-SyncedDirectory([string]$Dst, [string]$Label) {
  if (!(Test-Path $Dst)) {
    Write-Output "[SKIP] $Label not found at $Dst"
    return
  }
  if ($DryRun) {
    Write-Output "[DRY-RUN] Remove $Label -> $Dst"
    return
  }
  Remove-PathSafely $Dst
  Write-Output "[OK] Removed $Label -> $Dst"
}

function Upsert-RuleBlock([string]$RuleFile, [string]$Version, [string]$RuleBody) {
  $block = "<!-- doom-code:start v$Version -->`n$($RuleBody.Trim())`n<!-- doom-code:end -->"
  $pattern = '(?s)<!-- doom-code:start[^>]*-->.*?<!-- doom-code:end -->'

  if ($DryRun) {
    $action = if (Test-Path $RuleFile) { "Update anchored rule block in" } else { "Create rule file with anchored block" }
    Write-Output "[DRY-RUN] $action $RuleFile (v$Version)"
    return
  }

  if (!(Test-Path $RuleFile)) {
    Write-Utf8Text $RuleFile ($block + "`n")
    Write-Output "[OK] Created $RuleFile with doom-code v$Version routing rule"
    return
  }

  $existing = (Read-Utf8Text $RuleFile) -replace "`r`n", "`n"
  if ($existing -match $pattern) {
    $updated = [regex]::Replace($existing, $pattern, [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $block }, 1)
    Write-Utf8Text $RuleFile ($updated.TrimEnd("`n") + "`n")
    Write-Output "[OK] Updated doom-code v$Version routing block in $RuleFile"
  } else {
    $trimmed = $existing.TrimEnd("`n")
    $combined = if ([string]::IsNullOrWhiteSpace($trimmed)) { $block + "`n" } else { $trimmed + "`n`n" + $block + "`n" }
    Write-Utf8Text $RuleFile $combined
    Write-Output "[OK] Appended doom-code v$Version routing block to $RuleFile"
  }
}

function Remove-RuleBlock([string]$RuleFile) {
  if (!(Test-Path $RuleFile)) {
    Write-Output "[SKIP] Rule file not found: $RuleFile"
    return
  }
  $pattern = '(?s)\n*<!-- doom-code:start[^>]*-->.*?<!-- doom-code:end -->\n*'
  $existing = (Read-Utf8Text $RuleFile) -replace "`r`n", "`n"
  if ($existing -notmatch $pattern) {
    Write-Output "[SKIP] No doom-code block in $RuleFile"
    return
  }
  if ($DryRun) {
    Write-Output "[DRY-RUN] Remove doom-code routing block from $RuleFile"
    return
  }
  $cleaned = [regex]::Replace($existing, $pattern, "`n`n").Trim("`n")
  if ([string]::IsNullOrWhiteSpace($cleaned)) {
    Remove-Item -Force $RuleFile
    Write-Output "[OK] Removed empty rule file $RuleFile after stripping doom-code block"
  } else {
    Write-Utf8Text $RuleFile ($cleaned + "`n")
    Write-Output "[OK] Stripped doom-code block from $RuleFile (preserved existing user rules)"
  }
}

$version = Get-VerifiedVersion
$ruleBody = (Read-Utf8Text $RuleSrc) -replace "`r`n", "`n"
$targets = if ($Target -contains "all") { @("antigravity", "claude", "cursor", "codex") } else { $Target | Select-Object -Unique }

Write-Output "doom-code sync v$version | mode=$(if ($Uninstall) { 'uninstall' } else { 'install/update' }) | targets=$($targets -join ', ') | home=$HomeRoot"

foreach ($t in $targets) {
  switch ($t) {
    "antigravity" {
      $dst = Join-Path $HomeRoot ".gemini\config\plugins\doom-code"
      if ($Uninstall) {
        Remove-SyncedDirectory $dst "Antigravity plugin"
      } else {
        Sync-Directory $PluginSrc $dst "Antigravity plugin (includes rules/AGENTS.md)"
      }
    }
    "claude" {
      $dstSkill = Join-Path $HomeRoot ".claude\skills\doom-code"
      $dstRule = Join-Path $HomeRoot ".claude\CLAUDE.md"
      if ($Uninstall) {
        Remove-SyncedDirectory $dstSkill "Claude Code skill"
        if (!$SkipRules) { Remove-RuleBlock $dstRule }
      } else {
        Sync-Directory $SkillSrc $dstSkill "Claude Code skill"
        if (!$SkipRules) { Upsert-RuleBlock $dstRule $version $ruleBody }
      }
    }
    "cursor" {
      $dstSkill = Join-Path $HomeRoot ".cursor\skills\doom-code"
      $dstRule = Join-Path $HomeRoot ".cursor\AGENTS.md"
      if ($Uninstall) {
        Remove-SyncedDirectory $dstSkill "Cursor skill"
        if (!$SkipRules) { Remove-RuleBlock $dstRule }
      } else {
        Sync-Directory $SkillSrc $dstSkill "Cursor skill"
        if (!$SkipRules) { Upsert-RuleBlock $dstRule $version $ruleBody }
      }
    }
    "codex" {
      $dstSkill = Join-Path $HomeRoot ".codex\skills\doom-code"
      $dstRule = Join-Path $HomeRoot ".codex\AGENTS.md"
      if ($Uninstall) {
        Remove-SyncedDirectory $dstSkill "Codex skill"
        if (!$SkipRules) { Remove-RuleBlock $dstRule }
      } else {
        Sync-Directory $SkillSrc $dstSkill "Codex skill"
        if (!$SkipRules) { Upsert-RuleBlock $dstRule $version $ruleBody }
      }
    }
  }
}
