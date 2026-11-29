# Diagnostic: which file names make native ICE30 fail, with this tree and with main.
$ErrorActionPreference = 'Continue'
$old = 'github.com/goreleaser/nfpm/v2/cmd/nfpm@145586e71eb471213f7c98801f0deddf0c71a1a4'
New-Item -ItemType Directory -Force dist | Out-Null
Set-Content dist/p.txt 'x'
$emoji = [char]::ConvertFromUtf32(0x1F600)
$cases = @{
    ascii = 'plain.txt'; latin = "caf$([char]0xE9).txt"; bmp = "$([char]0x65E5)$([char]0x672C).txt"
    emoji = "$emoji.txt"; bracket = '[[[.txt'; mixed = ('[' * 45) + ($emoji * 30) + '.txt'
}
foreach ($perUser in @('true', 'false')) {
    foreach ($name in $cases.Keys) {
        $yaml = "name: T`narch: amd64`nversion: 1.0.0`nmaintainer: t`ndescription: t`ncontents:`n  - src: ./dist/p.txt`n    dst: `"/$($cases[$name])`"`nmsi:`n  per_user: $perUser`n"
        [IO.File]::WriteAllText("$PWD/dist/case.yaml", $yaml)
        foreach ($tool in @('./cmd/nfpm', $old)) {
            $label = if ($tool -eq $old) { 'main' } else { 'pr' }
            go run $tool pkg -f ./dist/case.yaml -p msi -t "./dist/$name-$label-$perUser.msi" | Out-Null
            $out = ./dist/wix/wix.exe msi validate "./dist/$name-$label-$perUser.msi" 2>&1 | Select-String 'error'
            Write-Host "RESULT name=$name nfpm=$label perUser=$perUser exit=$LASTEXITCODE $($out -join ' | ')"
        }
    }
}
exit 0
