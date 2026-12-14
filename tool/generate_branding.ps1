$ErrorActionPreference = 'Stop'
Push-Location (Split-Path -Parent $PSScriptRoot)
try {
    dart run flutter_launcher_icons
    if ($LASTEXITCODE -ne 0) { throw 'Launcher generation failed.' }
    # Version 0.14.4 also matches this newer Xcode boolean setting. Preserve it.
    $projectFile = Join-Path (Get-Location).Path 'ios/Runner.xcodeproj/project.pbxproj'
    $project = [IO.File]::ReadAllText($projectFile)
    $project = $project.Replace('ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = AppIcon;', 'ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = YES;')
    [IO.File]::WriteAllText($projectFile, $project)
    dart run flutter_native_splash:create
    if ($LASTEXITCODE -ne 0) { throw 'Splash generation failed.' }
    foreach ($variant in @('values-v31', 'values-night-v31')) {
        $stylesFile = Join-Path (Get-Location).Path "android/app/src/main/res/$variant/styles.xml"
        $styles = [IO.File]::ReadAllText($stylesFile)
        [IO.File]::WriteAllText($stylesFile, [regex]::Replace($styles, '(?m)[\t ]+(?=\r?$)', ''))
    }
} finally {
    Pop-Location
}
