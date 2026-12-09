[CmdletBinding()]
param(
  [ValidateSet('project', 'user')][string]$Scope = 'project',
  [string]$Target = (Get-Location).Path,
  [switch]$Force,
  [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
# 不用 Get-FileHash：PS 5.1 继承 pwsh 的 PSModulePath 时该 cmdlet 可能不可用
function Test-SameContent([string]$a, [string]$b) {
  $x = [System.IO.File]::ReadAllBytes($a); $y = [System.IO.File]::ReadAllBytes($b)
  if ($x.Length -ne $y.Length) { return $false }
  for ($i = 0; $i -lt $x.Length; $i++) { if ($x[$i] -ne $y[$i]) { return $false } }
  return $true
}
function Get-SkillVersion([string]$dir) {
  $f = Join-Path $dir 'VERSION'
  if (Test-Path $f) { return (Get-Content $f -Raw).Trim() }
  return '未知'
}
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$claudeRoot = if ($Scope -eq 'user') { Join-Path $HOME '.claude' } else { Join-Path $Target '.claude' }
$skillsDir = Join-Path $claudeRoot 'skills'
$commandsDir = Join-Path $claudeRoot 'commands'
$srcSkill = Join-Path $repo 'skills\learn-anchor'
$srcCommands = Join-Path $repo 'adapters\claude-code\commands'
$newVersion = Get-SkillVersion $srcSkill
$dstSkill = Join-Path $skillsDir 'learn-anchor'
$oldVersion = if (Test-Path $dstSkill) { Get-SkillVersion $dstSkill } else { $null }

if (-not (Test-Path (Join-Path $srcSkill 'SKILL.md'))) {
  Write-Error "找不到 $srcSkill\SKILL.md，请在完整仓库内运行。"
  exit 1
}

$versionNote = if ($oldVersion) { "$oldVersion -> $newVersion" } else { "$newVersion（新安装）" }

if ($DryRun) {
  Write-Host "版本：$versionNote"
  Write-Host "预览（未写入）：$srcSkill -> $dstSkill"
  Get-ChildItem -Path $srcCommands -Filter '*.md' | ForEach-Object {
    $dst = Join-Path $commandsDir $_.Name
    $diff = (Test-Path $dst) -and (-not (Test-SameContent $dst $_.FullName))
    if ($diff -and -not $Force) { Write-Host "  - $($_.Name)（将跳过：同名命令已存在）" } else { Write-Host "  + $($_.Name)" }
  }
  exit 0
}
New-Item -ItemType Directory -Force -Path $skillsDir, $commandsDir | Out-Null
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$installed = @(); $skipped = @(); $backups = @()

# 技能整包：同名目录先改名备份，绝不删除
if (Test-Path $dstSkill) {
  $bak = "$dstSkill.bak-$stamp"
  Move-Item -Path $dstSkill -Destination $bak
  $backups += $bak
}
Copy-Item -Path $srcSkill -Destination $dstSkill -Recurse
$installed += 'skills/learn-anchor'

# 命令：同名且内容不同时默认跳过，-Force 才覆盖
Get-ChildItem -Path $srcCommands -Filter '*.md' | ForEach-Object {
  $dst = Join-Path $commandsDir $_.Name
  if (Test-Path $dst) {
    if (Test-SameContent $dst $_.FullName) {
      $skipped += "$($_.Name)（已是最新）"
      return
    }
    if (-not $Force) {
      $skipped += "$($_.Name)（同名命令已存在，用 -Force 覆盖）"
      return
    }
  }
  Copy-Item $_.FullName $dst -Force
  $installed += "commands/$($_.Name)"
}

if ($Scope -eq 'project') {
  $userSkill = Join-Path $HOME '.claude\skills\learn-anchor'
  if (Test-Path $userSkill) {
    Write-Warning "用户级 $userSkill 也存在。Claude Code 优先级为 企业 > 用户 > 项目，用户级会遮蔽项目级，建议只保留一处。"
  }
}

$missing = @()
if (-not (Test-Path (Join-Path $dstSkill 'SKILL.md'))) { $missing += 'SKILL.md' }
Get-ChildItem (Join-Path $srcSkill 'references') -Filter '*.md' | ForEach-Object {
  if (-not (Test-Path (Join-Path $dstSkill ('references\' + $_.Name)))) { $missing += $_.Name }
}
if ($missing.Count -gt 0) {
  Write-Error "安装校验失败，缺少：$($missing -join ', ')"
  exit 1
}

Write-Host "作用域：$Scope（$claudeRoot）"
Write-Host "版本：$versionNote"
Write-Host "已安装：$($installed.Count) 项"
$installed | ForEach-Object { Write-Host "  + $_" }
if ($skipped.Count -gt 0) {
  Write-Host "已跳过：$($skipped.Count) 项"
  $skipped | ForEach-Object { Write-Host "  - $_" }
}
if ($backups.Count -gt 0) {
  Write-Host "旧版本备份："
  $backups | ForEach-Object { Write-Host "  ~ $_" }
}
Write-Host "完成。重启会话后生效；输入 / 可查看命令。"
