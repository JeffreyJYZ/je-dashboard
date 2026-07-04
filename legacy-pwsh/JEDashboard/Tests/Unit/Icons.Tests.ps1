#requires -Version 7.0
# Pester 5+ test for the icon registry.

using module 'C:\disk-files\coding\pwsh-mods\JEDashboard\JEDashboard.psd1'

InModuleScope JEDashboard {
    $script:IconMap = Get-JDIconMap
    $script:FallbackMap = Get-JDIconFallbackMap

    Describe 'Icon map integrity' {
        It 'contains at least 50 entries' {
            $script:IconMap.Count | Should -BeGreaterOrEqual 50
        }
        It 'every value is a non-empty string' {
            foreach ($k in $script:IconMap.Keys) {
                $script:IconMap[$k] | Should -Not -BeNullOrEmpty
            }
        }
        It 'covers every language referenced by the languages section' {
            $required = @('node','npm','pnpm','yarn','bun','deno','typescript','rustc','cargo',
                         'rustup','gcc','g++','clang','clang++','cmake','ninja','mingw','msvc','make',
                         'go','python','uv','pip','poetry','java','javac','gradle','maven',
                         'dotnet','zig','php','composer','ruby','gem','bundler')
            foreach ($k in $required) { $script:IconMap.Contains($k) | Should -BeTrue }
        }
        It 'covers every framework referenced by the framework section' {
            $required = @('react','next','vue','nuxt','svelte','sveltekit','angular','solid',
                         'astro','qwik','vite','tauri','electron','wails','express','nestjs',
                         'hono','fastify','koa','adonis','turborepo','nx','lerna','tailwind','shadcn','unocss')
            foreach ($k in $required) { $script:IconMap.Contains($k) | Should -BeTrue }
        }
        It 'covers every database referenced by the database section' {
            foreach ($k in @('postgres','mysql','sqlite','mongodb','redis','prisma','drizzle')) {
                $script:IconMap.Contains($k) | Should -BeTrue
            }
        }
        It 'covers every cloud service referenced by the cloud section' {
            foreach ($k in @('vercel','netlify','cloudflare','wrangler','aws','azure','gcloud','docker','podman','kubernetes','kubectl')) {
                $script:IconMap.Contains($k) | Should -BeTrue
            }
        }
        It 'covers every editor referenced by the editor section' {
            foreach ($k in @('vscode','vscode_insiders','zed','neovim','vim','cursor','windsurf','jetbrains','intellij','webstorm','pycharm','goland')) {
                $script:IconMap.Contains($k) | Should -BeTrue
            }
        }
    }

    Describe 'Fallback map' {
        It 'covers the high-traffic keys from the primary map' {
            $required = @('windows','node','npm','pnpm','yarn','rust','go','python','java','dotnet','git')
            foreach ($k in $required) {
                $script:FallbackMap.Contains($k) | Should -BeTrue
            }
        }
        It 'falls back to plain ASCII only' {
            foreach ($k in $script:FallbackMap.Keys) {
                $script:FallbackMap[$k] | Should -Match '^[\x20-\x7E]+$' -Because "$k fallback must be printable ASCII"
            }
        }
        It 'Get-JDIcon returns ? for unknown names even with fallback' {
            Get-JDIcon -Name 'totally-unknown-xyz' -UseFallback | Should -Be '?'
        }
    }

    Describe 'Get-JDIcon' {
        It 'returns the Nerd Font glyph for known names' {
            $icon = Get-JDIcon -Name 'node'
            $icon | Should -Not -BeNullOrEmpty
        }
        It 'returns the fallback string when -UseFallback is set' {
            $icon = Get-JDIcon -Name 'node' -UseFallback
            $icon | Should -Not -BeNullOrEmpty
        }
        It 'returns ? for unknown names' {
            Get-JDIcon -Name 'totally-unknown-xyz' | Should -Be '?'
        }
        It 'returns a string, not null' {
            Get-JDIcon -Name 'windows' | Should -BeOfType ([string])
        }
    }
}
