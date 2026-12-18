# Exports the printable parts of every poem (and the fit test, the universal set and its mini test) as STL, plus a PrusaSlicer project:
#   out/<poem>/board_<col>_<row>.stl   one file per board segment
#   out/<poem>/tiles_<n>.stl           one file per tile print plate
#   out/<poem>/<poem>.3mf              all of them, one PrusaSlicer bed each, with colour changes (make_3mf.py)
# Usage: ./export_stl.ps1 [-Poems svoboda,bariera] [-Split] [-Throttle 8]
#   -Split  additionally writes tiles_<n>_body.stl / tiles_<n>_raised.stl for two-colour printing
[CmdletBinding()]
param(
    [string[]]$Poems,
    [switch]$Split,
    [int]$Throttle = [Environment]::ProcessorCount,
    [string]$OpenScad = $(if ($IsLinux -or $IsMacOS) { "openscad-nightly" } else { "C:\Program Files\OpenSCAD (Nightly)\openscad.com" })
)

$root = $PSScriptRoot
$files = Get-ChildItem "$root/poems/*.scad", "$root/test/*.scad" -ErrorAction SilentlyContinue | Where-Object { -not $Poems -or $Poems -contains $_.BaseName }

$files | ForEach-Object -ThrottleLimit $Throttle -Parallel {
    $exe = $using:OpenScad; $split = $using:Split
    $name = $_.BaseName; $src = $_.FullName
    $dir = Join-Path $using:root "out/$name"
    New-Item -ItemType Directory -Force $dir | Out-Null
    Remove-Item (Join-Path $dir "*.stl")   # make_3mf.py takes every STL in the folder, so drop old parts
    function Export-Part($file, [string[]]$defs) {
        $a = @("--backend=manifold", "--export-format", "binstl", "-o", (Join-Path $dir $file))
        foreach ($d in $defs) { $a += @("-D", $d) }
        $log = & $exe @a $src 2>&1 | Out-String
        if ($LASTEXITCODE -ne 0 -or $log -cmatch "ERROR:") { Write-Warning "$name/$file failed:`n$log" }
    }

    # ask the model how many segments and plates it needs
    $echo = & $exe -o (Join-Path $dir "info.echo") $src 2>&1 | Out-String
    $info = Get-Content (Join-Path $dir "info.echo") -Raw
    if ($info -notmatch 'BOARD: (\d+) x (\d+)') { Write-Warning "${name}: no BOARD info`n$echo"; return }
    $nx = [int]$Matches[1]; $ny = [int]$Matches[2]
    $null = $info -match 'tiles on (\d+) plate'; $np = [int]$Matches[1]

    for ($c = 0; $c -lt $nx; $c++) { for ($r = 0; $r -lt $ny; $r++) {
        Export-Part "board_${c}_${r}.stl" @('mode="segment"', "segment=[$c,$r]")
    } }
    for ($p = 0; $p -lt $np; $p++) {
        Export-Part "tiles_$p.stl" @('mode="plate"', "plate=$p")
        if ($split) {
            Export-Part "tiles_${p}_body.stl" @('mode="plate"', "plate=$p", 'part="body"')
            Export-Part "tiles_${p}_raised.stl" @('mode="plate"', "plate=$p", 'part="raised"')
        }
    }
    Write-Host ("{0,-30} {1} board segment(s), {2} tile plate(s)" -f $name, ($nx * $ny), $np)
}

# Universal set (universal/universal.scad): board module (printed MODULES times), border plates, letter plates
$names = @($files | ForEach-Object { $_.BaseName })
if (-not $Poems -or $Poems -contains "universal") {
    & python -X utf8 "$root/make_universal.py"
    $src = "$root/universal/universal.scad"; $dir = "$root/out/universal"
    New-Item -ItemType Directory -Force $dir | Out-Null
    & $OpenScad -o "$dir/info.echo" $src 2>&1 | Out-Null
    $info = Get-Content "$dir/info.echo" -Raw
    if ($info -notmatch 'UNIVERSAL: (\d+) module.* (\d+) border plate.*on (\d+) plate') { Write-Warning "universal: no UNIVERSAL info" }
    else {
        $nm = [int]$Matches[1]; $nb = [int]$Matches[2]; $np = [int]$Matches[3]
        Remove-Item "$dir/*.stl"   # make_3mf.py takes every STL in the folder, so drop parts of an older version
        $parts = @(@{ f = "board_module.stl"; d = @('mode="module"') })
        $parts += 0..($nb - 1) | ForEach-Object { @{ f = "board_borders_$_.stl"; d = @('mode="borders"', "plate=$_") } }
        $parts += 0..($np - 1) | ForEach-Object { @{ f = "tiles_$_.stl"; d = @('mode="plate"', "plate=$_") } }
        $parts | ForEach-Object -ThrottleLimit $Throttle -Parallel {
            $a = @("--backend=manifold", "--export-format", "binstl", "-o", (Join-Path $using:dir $_.f))
            foreach ($d in $_.d) { $a += @("-D", $d) }
            $log = & $using:OpenScad @a $using:src 2>&1 | Out-String
            if ($LASTEXITCODE -ne 0 -or $log -cmatch "ERROR:") { Write-Warning "universal/$($_.f) failed:`n$log" }
        }
        "board_module.stl $nm" | Set-Content "$dir/copies.txt"
        Write-Host ("{0,-30} {1} board module(s), {2} border plate(s), {3} letter plate(s)" -f "universal", $nm, $nb, $np)
        $names += "universal"
    }
}

# Miniature universal set (universal/mini.scad): a test print of the universal parts on one bed,
# and universal_mini_fit, a small sample of it to try the snap fit first
$minis = @{ universal_mini = "test"; universal_mini_fit = "fit" }
foreach ($mini in $minis.Keys | Where-Object { -not $Poems -or $Poems -contains $_ }) {
    $dir = "$root/out/$mini"
    New-Item -ItemType Directory -Force $dir | Out-Null
    $log = & $OpenScad --backend=manifold --export-format binstl -D "mode=`"$($minis[$mini])`"" -o "$dir/$mini.stl" "$root/universal/mini.scad" 2>&1 | Out-String
    if ($LASTEXITCODE -ne 0 -or $log -cmatch "ERROR:") { Write-Warning "$mini failed:`n$log" }
    else {
        Write-Host ("{0,-30} all parts on 1 bed" -f $mini)
        $names += $mini
    }
}

# PrusaSlicer projects
if ($names) { & python -X utf8 "$root/make_3mf.py" @names }
