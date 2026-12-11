#Requires -Version 7.0
# Aligns every GFM table in markdown files so the pipes line up in the raw
# text (markdownlint MD060 "aligned" style, which markdownlint can check but
# not fix):
#
#   | Key | Action |            | Key    | Action  |
#   | --- | --- |        ->     | ------ | ------- |
#   | Ctrl+S | Save |          | Ctrl+S | Save    |
#
# Cells are split on every pipe not escaped as \| (what GFM does, even inside
# backticks), trimmed, and padded to the widest cell of their column, counted
# in displayed characters (CJK/emoji count as 2). Delimiter alignment colons
# (:---, ---:, :---:) are kept. Fenced code blocks are skipped. Line endings,
# indentation and everything outside tables are left as they are.
#
#   pwsh lib/format-markdown-tables.ps1                 # every tracked *.md
#   pwsh lib/format-markdown-tables.ps1 -Path a.md,docs # files and/or folders
#   pwsh lib/format-markdown-tables.ps1 -Check          # list, change nothing; exit 1 if any
[CmdletBinding()]
param(
    [string[]]$Path,
    [switch]$Check
)

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "common.ps1")
$tag = "md-tables"

function Get-DisplayWidth {
    param([string]$Text)
    $width = 0
    $enumerator = [System.Globalization.StringInfo]::GetTextElementEnumerator($Text)
    while ($enumerator.MoveNext()) {
        $cp = [char]::ConvertToUtf32([string]$enumerator.Current, 0)
        if (($cp -ge 0x200B -and $cp -le 0x200F) -or $cp -eq 0xFEFF) { continue }
        $wide = ($cp -ge 0x1100 -and $cp -le 0x115F) -or ($cp -ge 0x2E80 -and $cp -le 0xA4CF) -or
            ($cp -ge 0xAC00 -and $cp -le 0xD7A3) -or ($cp -ge 0xF900 -and $cp -le 0xFAFF) -or
            ($cp -ge 0xFE30 -and $cp -le 0xFE4F) -or ($cp -ge 0xFF00 -and $cp -le 0xFF60) -or
            ($cp -ge 0xFFE0 -and $cp -le 0xFFE6) -or ($cp -ge 0x1F300 -and $cp -le 0x1F64F) -or
            ($cp -ge 0x1F900 -and $cp -le 0x1F9FF) -or ($cp -ge 0x20000 -and $cp -le 0x3FFFD)
        $width += $(if ($wide) { 2 } else { 1 })
    }
    return $width
}

# Splits "| a | b \| c |" into its trimmed cells ("a", "b \| c").
function Split-TableRow {
    param([string]$Line)
    $body = $Line.Trim()
    if ($body.StartsWith("|")) { $body = $body.Substring(1) }
    if ($body.EndsWith("|") -and -not $body.EndsWith("\|")) { $body = $body.Substring(0, $body.Length - 1) }
    return , @([regex]::Split($body, '(?<!\\)\|') | ForEach-Object { $_.Trim() })
}

function Test-DelimiterRow {
    param([string]$Line)
    return $Line -match '^\s*\|?\s*:?-+:?\s*(\|\s*:?-+:?\s*)*\|?\s*$' -and $Line.Contains("|")
}

# Returns the aligned lines of one table, or $null when it cannot be aligned
# safely (a row with more cells than the header).
function Format-TableLines {
    param([string[]]$Lines, [string]$Indent)
    $rows = @($Lines | ForEach-Object { , (Split-TableRow $_) })
    $columns = $rows[0].Count
    foreach ($row in $rows) { if ($row.Count -gt $columns) { return $null } }

    $align = @(foreach ($cell in $rows[1]) {
            $left = $cell.StartsWith(":"); $right = $cell.EndsWith(":")
            if ($left -and $right) { "center" } elseif ($right) { "right" } elseif ($left) { "left" } else { "none" }
        })
    while ($align.Count -lt $columns) { $align += "none" }

    $widths = @(for ($c = 0; $c -lt $columns; $c++) {
            $max = 3
            for ($r = 0; $r -lt $rows.Count; $r++) {
                if ($r -eq 1 -or $c -ge $rows[$r].Count) { continue }
                $max = [Math]::Max($max, (Get-DisplayWidth $rows[$r][$c]))
            }
            $max
        })

    $out = for ($r = 0; $r -lt $rows.Count; $r++) {
        $cells = for ($c = 0; $c -lt $columns; $c++) {
            $w = $widths[$c]
            if ($r -eq 1) {
                switch ($align[$c]) {
                    "center" { ":" + ("-" * ($w - 2)) + ":" }
                    "right" { ("-" * ($w - 1)) + ":" }
                    "left" { ":" + ("-" * ($w - 1)) }
                    default { "-" * $w }
                }
                continue
            }
            $text = $(if ($c -lt $rows[$r].Count) { $rows[$r][$c] } else { "" })
            $pad = $w - (Get-DisplayWidth $text)
            switch ($align[$c]) {
                "right" { (" " * $pad) + $text }
                "center" { (" " * [Math]::Floor($pad / 2)) + $text + (" " * [Math]::Ceiling($pad / 2)) }
                default { $text + (" " * $pad) }
            }
        }
        $Indent + "| " + ($cells -join " | ") + " |"
    }
    return , @($out)
}

# Returns @{ Text = <new text>; Tables = <tables changed> } for one file's text.
function Format-MarkdownText {
    param([string]$Text, [string]$Name)
    $newline = $(if ($Text.Contains("`r`n")) { "`r`n" } else { "`n" })
    $lines = $Text -split '\r?\n'
    $result = [System.Collections.Generic.List[string]]::new()
    $fence = $null
    $changed = 0
    $i = 0
    while ($i -lt $lines.Count) {
        $line = $lines[$i]
        if ($line -match '^\s*(```+|~~~+)') {
            $marker = $Matches[1]
            if (-not $fence) { $fence = $marker } elseif ($marker.StartsWith($fence)) { $fence = $null }
            $result.Add($line); $i++; continue
        }
        if (-not $fence -and $line -match '^(\s*)\|' -and ($i + 1) -lt $lines.Count -and (Test-DelimiterRow $lines[$i + 1])) {
            $indent = $Matches[1]
            $end = $i + 2
            while ($end -lt $lines.Count -and $lines[$end] -match ('^' + [regex]::Escape($indent) + '\|')) { $end++ }
            $table = $lines[$i..($end - 1)]
            $formatted = Format-TableLines -Lines $table -Indent $indent
            if ($null -eq $formatted) {
                Write-Log -Tag $tag -Level "WARN" -Message "$($Name):$($i + 1): a row has more cells than the header; table left as is"
                $formatted = $table
            } elseif (($formatted -join "`n") -cne ($table -join "`n")) {
                $changed++
                if ($Check) { Write-Log -Tag $tag -Level "WARN" -Message "$($Name):$($i + 1): table not aligned" }
            }
            foreach ($l in $formatted) { $result.Add($l) }
            $i = $end
            continue
        }
        $result.Add($line); $i++
    }
    return @{ Text = ($result -join $newline); Tables = $changed }
}

$root = Split-Path $PSScriptRoot -Parent
if (-not $Path) {
    $Path = @(git -C $root ls-files -- "*.md" | ForEach-Object { Join-Path $root $_ })
}
$files = foreach ($p in $Path) {
    if (Test-Path -LiteralPath $p -PathType Container) {
        Get-ChildItem -LiteralPath $p -Recurse -File -Filter "*.md" |
            Where-Object { $_.FullName -notmatch '[\\/](\.git|node_modules)[\\/]' } |
            ForEach-Object FullName
    } elseif (Test-Path -LiteralPath $p -PathType Leaf) {
        (Resolve-Path -LiteralPath $p).Path
    } else {
        throw "Not found: $p"
    }
}

$encoding = [System.Text.UTF8Encoding]::new($false)
$touched = 0
foreach ($file in $files) {
    $text = [System.IO.File]::ReadAllText($file)
    $name = [System.IO.Path]::GetRelativePath($root, $file)
    $formatted = Format-MarkdownText -Text $text -Name $name
    if ($formatted.Tables -eq 0) { continue }
    $touched++
    if (-not $Check) {
        [System.IO.File]::WriteAllText($file, $formatted.Text, $encoding)
        Write-Log -Tag $tag -Message "$($name): aligned $($formatted.Tables) table(s)"
    }
}

$verb = $(if ($Check) { "need aligning" } else { "aligned" })
Write-Log -Tag $tag -Message "$touched of $(@($files).Count) file(s) $verb"
if ($Check -and $touched -gt 0) { exit 1 }
