#requires -Version 7.0
# Master test runner. Discovers all *.Tests.ps1 files in Tests/ and runs
# them as a single suite. Use:
#
#     Invoke-Pester ./Tests
#
# Individual files can be run with:
#
#     Invoke-Pester ./Tests/Unit/Themes.Tests.ps1

BeforeDiscovery {
    $script:TestsRoot = $PSScriptRoot
}

# Pester picks up Describe/Context blocks automatically. Nothing else is
# required at this level.
