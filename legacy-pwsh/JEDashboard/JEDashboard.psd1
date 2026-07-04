@{
    RootModule         = 'JEDashboard.psm1'
    ModuleVersion      = '1.0.0'
    GUID               = 'b2e4a1c8-3f7d-4e9a-b5c1-8d2f6a9e4b7c'
    Author             = 'JEDashboard Contributors'
    CompanyName         = 'Open Source'
    Copyright          = '(c) 2026 JEDashboard Contributors. Licensed under the Apache License, Version 2.0.'
    Description        = 'A polished developer dashboard for PowerShell 7+ on Windows 11. Displays system, git, language, framework, and project information in a Nerd Font aware, theme-able layout.'
    PowerShellVersion  = '7.0'
    CompatiblePSEditions = @('Core')
    FunctionsToExport  = @(
        'Invoke-Dashboard'
    )
    AliasesToExport    = @(
        'inf'
    )
    CmdletsToExport    = @()
    VariablesToExport  = @()
    PrivateData        = @{
        PSData = @{
            Tags       = @('dashboard', 'developer', 'productivity', 'terminal', 'nerdfont', 'windows', 'powershell7')
            LicenseUri = 'https://github.com/jeffreyjyz/je-dashboard/blob/main/LICENSE'
            License    = 'Apache-2.0'
            ProjectUri = 'https://github.com/jeffreyjyz/je-dashboard'
            IconUri    = 'https://raw.githubusercontent.com/jeffreyjyz/je-dashboard/main/assets/icon.png'
            ReleaseNotes = 'Initial 1.0.0 release.'
        }
    }
}
