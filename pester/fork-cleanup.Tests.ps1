#===========================================================================
# Tests - WinUtil files that were removed from Nakhla Boost stay removed
#===========================================================================

BeforeAll {
    $script:repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
    $workflow = Get-Content -Path (Join-Path $script:repoRoot ".github\workflows\upstream-sync.yaml") -Raw
    $block = [regex]::Match($workflow, '(?ms)^\s+DROP: >-\s*\n(.*?)(?=^\s{4}\S|^\s+steps:)').Groups[1].Value
    $script:drop = @($block -split "`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ })
}

Describe "Upstream-only files" {
    It "the sync workflow lists files to drop" {
        $script:drop.Count | Should -BeGreaterThan 5
        $script:drop | Should -Contain ".github/FUNDING.yml"
        $script:drop | Should -Contain "docs"
        $script:drop | Should -Contain "AGENTS.md"
    }

    It "none of them are in the repository" {
        $present = @($script:drop | Where-Object { Test-Path -LiteralPath (Join-Path $script:repoRoot $_) })
        $present | Should -BeNullOrEmpty
    }

    It "keeps the MIT licence and the WinUtil credit" {
        $license = Get-Content -Path (Join-Path $script:repoRoot "LICENSE") -Raw
        $license | Should -Match "MIT License"
        $license | Should -Match "CT Tech Group"
    }
}
