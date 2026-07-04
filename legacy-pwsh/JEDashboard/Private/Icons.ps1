# Icons.ps1 - Nerd Font icon registry. Falls back to ASCII glyphs when the
# Nerd Font codepoints cannot be rendered (which the user can detect using
# `inf doctor`).

Set-StrictMode -Version Latest

$script:JDIcons = [ordered]@{
    # Brand
    'windows'           = "`u{f17a}"
    'apple'             = "`u{f179}"
    'linux'             = "`u{f17c}"
    'tux'               = "`u{e7c7}"

    # Identity
    'user'              = "`u{f2c0}"
    'user_2'            = "`u{f007}"
    'host'              = "`u{f233}"

    # Time
    'clock'             = "`u{f017}"
    'calendar'          = "`u{f073}"
    'timezone'          = "`u{f64f}"

    # Power
    'battery'           = "`u{f240}"
    'battery_full'      = "`u{f240}"
    'battery_3'         = "`u{f241}"
    'battery_2'         = "`u{f242}"
    'battery_1'         = "`u{f243}"
    'battery_empty'     = "`u{f244}"
    'plug'              = "`u{f1e6}"

    # Hardware
    'cpu'               = "`u{f4bc}"
    'microchip'         = "`u{f2db}"
    'memory'            = "`u{f538}"
    'ram'               = "`u{f17a}"
    'gpu'               = "`u{f26c}"
    'disk'              = "`u{f0a0}"
    'hdd'               = "`u{f0a0}"
    'ssd'               = "`u{f1c0}"
    'swap'              = "`u{f0ec}"
    'thermometer'       = "`u{f2c7}"
    'fan'               = "`u{f863}"
    'monitor'           = "`u{f108}"
    'keyboard'          = "`u{f11c}"
    'mouse'             = "`u{f8cc}"

    # Network
    'wifi'              = "`u{f1eb}"
    'ethernet'          = "`u{f796}"
    'network'           = "`u{f0ac}"
    'globe'             = "`u{f0ac}"
    'cloud'             = "`u{f0c2}"
    'server'            = "`u{f233}"
    'signal'            = "`u{f012}"

    # Terminal / shell
    'terminal'          = "`u{f120}"
    'powershell'        = "`u{f489}"
    'pwsh'              = "`u{f489}"
    'cmd'               = "`u{f120}"
    'bash'              = "`u{f489}"
    'zsh'               = "`u{f489}"
    'fish'              = "`u{f489}"
    'nu'                = "`u{f489}"
    'command'           = "`u{f120}"
    'prompt'            = "`u{f0d0}"

    # Languages
    'node'              = "`u{e719}"
    'nodejs'            = "`u{e719}"
    'npm'               = "`u{e71e}"
    'pnpm'              = "`u{f433}"
    'yarn'              = "`u{e6a7}"
    'bun'               = "`u{e76f}"
    'deno'              = "`u{e628}"
    'typescript'        = "`u{e628}"
    'javascript'        = "`u{e74e}"
    'react'             = "`u{e7ba}"
    'next'              = "`u{e7e4}"
    'vue'               = "`u{e6a0}"
    'nuxt'              = "`u{e6a6}"
    'svelte'            = "`u{e697}"
    'sveltekit'         = "`u{e697}"
    'angular'           = "`u{e753}"
    'angularjs'         = "`u{e753}"
    'solid'             = "`u{e6a3}"
    'astro'             = "`u{e6a0}"
    'qwik'              = "`u{e6a0}"
    'vite'              = "`u{e642}"
    'rust'              = "`u{e7a8}"
    'rustlang'          = "`u{e7a8}"
    'rustc'             = "`u{e7a8}"
    'cargo'             = "`u{e7a8}"
    'rustup'            = "`u{e7a8}"
    'c'                 = "`u{e61e}"
    'cpp'               = "`u{e61d}"
    'cplusplus'         = "`u{e61d}"
    'g++'               = "`u{e61d}"
    'gcc'               = "`u{e61e}"
    'clang'             = "`u{e61e}"
    'clang++'           = "`u{e61d}"
    'cmake'             = "`u{e61e}"
    'make'              = "`u{e673}"
    'ninja'             = "`u{e61e}"
    'mingw'             = "`u{e61e}"
    'msvc'              = "`u{e77f}"
    'go'                = "`u{e626}"
    'golang'            = "`u{e626}"
    'python'            = "`u{e73c}"
    'uv'                = "`u{e73c}"
    'pip'               = "`u{e73c}"
    'poetry'            = "`u{e73c}"
    'java'              = "`u{e738}"
    'javac'             = "`u{e738}"
    'gradle'            = "`u{e660}"
    'maven'             = "`u{e7a4}"
    'dotnet'            = "`u{e77f}"
    'cs'                = "`u{e77f}"
    'zig'               = "`u{e6a9}"
    'php'               = "`u{e73d}"
    'composer'          = "`u{e73d}"
    'ruby'              = "`u{e739}"
    'bundler'           = "`u{e739}"
    'gem'               = "`u{e739}"

    # Frameworks / tooling
    'express'           = "`u{e6a0}"
    'nestjs'            = "`u{e6a0}"
    'hono'              = "`u{e6a0}"
    'fastify'           = "`u{e6a0}"
    'koa'               = "`u{e6a0}"
    'adonis'            = "`u{e6a0}"
    'tauri'             = "`u{e7b8}"
    'electron'          = "`u{e61a}"
    'wails'             = "`u{e6a0}"
    'turborepo'         = "`u{e6a0}"
    'nx'                = "`u{e7c3}"
    'lerna'             = "`u{e6a0}"
    'tailwind'          = "`u{e73d}"
    'shadcn'            = "`u{e6a0}"
    'unocss'            = "`u{e6a0}"

    # Database
    'postgres'          = "`u{e76e}"
    'postgresql'        = "`u{e76e}"
    'mysql'             = "`u{e704}"
    'mariadb'           = "`u{e704}"
    'sqlite'            = "`u{e706}"
    'mongodb'           = "`u{e7d2}"
    'redis'             = "`u{e76d}"
    'prisma'            = "`u{e6a0}"
    'drizzle'           = "`u{e6a0}"

    # Cloud
    'vercel'            = "`u{e624}"
    'vercel_prod'       = "`u{f135}"
    'vercel_preview'    = "`u{f121}"
    'netlify'           = "`u{e6a0}"
    'cloudflare'        = "`u{e6a0}"
    'wrangler'          = "`u{e6a0}"
    'aws'               = "`u{e7ad}"
    'azure'             = "`u{e6a0}"
    'gcloud'            = "`u{e7c1}"
    'gcp'               = "`u{e7c1}"
    'docker'            = "`u{e7b0}"
    'podman'            = "`u{e7b0}"
    'kubernetes'        = "`u{e7b0}"
    'kubectl'           = "`u{e7b0}"

    # Editors
    'vscode'            = "`u{e70c}"
    'code'              = "`u{e70c}"
    'vscode_insiders'   = "`u{e70c}"
    'zed'               = "`u{e718}"
    'neovim'            = "`u{e62b}"
    'vim'               = "`u{e62b}"
    'cursor'            = "`u{e6a0}"
    'windsurf'          = "`u{e6a0}"
    'jetbrains'         = "`u{e7cb}"
    'intellij'          = "`u{e7cb}"
    'webstorm'          = "`u{e7cb}"
    'pycharm'           = "`u{e7cb}"
    'goland'            = "`u{e7cb}"

    # Git
    'git'               = "`u{e702}"
    'git_branch'        = "`u{e725}"
    'git_commit'        = "`u{e729}"
    'git_diff'          = "`u{e728}"
    'git_merge'         = "`u{e727}"
    'git_compare'       = "`u{e728}"
    'stash'             = "`u{e7c8}"
    'tag'               = "`u{e723}"
    'up'                = "`u{f148}"
    'down'              = "`u{f149}"

    # Package
    'package'           = "`u{f187}"
    'box'               = "`u{f466}"
    'cube'              = "`u{f1b3}"
    'folder'            = "`u{f07b}"
    'file'              = "`u{f15b}"
    'gear'              = "`u{f013}"
    'tools'             = "`u{f0ad}"

    # Cloud / Web / AI
    'github'            = "`u{f09b}"
    'web'               = "`u{f0ac}"
    'ai'                = "`u{e69e}"
    'wrench'            = "`u{f0ad}"

    # Status
    'check'             = "`u{f00c}"
    'cross'             = "`u{f00d}"
    'warning'           = "`u{f071}"
    'info'              = "`u{f05a}"
    'error'             = "`u{f057}"
    'star'              = "`u{f005}"
    'fire'              = "`u{f06d}"
    'lightning'         = "`u{f0e7}"
    'rocket'            = "`u{f135}"

    # Misc
    'arrow_right'       = "`u{f061}"
    'arrow_up'          = "`u{f062}"
    'arrow_down'        = "`u{f063}"
    'arrow_left'        = "`u{f060}"
    'dot'               = "`u{f444}"
    'circle'            = "`u{f111}"
    'square'            = "`u{f0c8}"
    'diamond'           = "`u{f219}"
    'home'              = "`u{f015}"
    'cog'               = "`u{f013}"
    'pulse'             = "`u{f21e}"
    'heart'             = "`u{f004}"
}

$script:JDIconFallback = [ordered]@{
    'windows'           = 'OS'
    'apple'             = 'OS'
    'linux'             = 'OS'
    'tux'               = 'OS'
    'user'              = '@'
    'user_2'            = '@'
    'vercel'            = 'V'
    'vercel_prod'       = 'P'
    'vercel_preview'    = 'D'
    'host'              = 'h:'
    'clock'             = 't:'
    'calendar'          = 'd:'
    'timezone'          = 'tz'
    'battery'           = 'B:'
    'plug'              = 'p:'
    'cpu'               = 'C:'
    'microchip'         = 'C:'
    'memory'            = 'M:'
    'ram'               = 'M:'
    'gpu'               = 'G:'
    'disk'              = 'D:'
    'hdd'               = 'D:'
    'ssd'               = 'D:'
    'swap'              = 'S:'
    'thermometer'       = 'T:'
    'fan'               = 'F:'
    'monitor'           = 'D:'
    'keyboard'          = 'K:'
    'mouse'             = 'M:'
    'wifi'              = 'W:'
    'ethernet'          = 'E:'
    'network'           = 'N:'
    'globe'             = 'G:'
    'cloud'             = 'X:'
    'server'            = 'S:'
    'signal'            = '~'
    'terminal'          = '$_'
    'powershell'        = 'PS'
    'pwsh'              = 'PS'
    'cmd'               = 'CMD'
    'bash'              = 'Bash'
    'zsh'               = 'Zsh'
    'fish'              = 'Fish'
    'nu'                = 'Nu'
    'command'           = '$_'
    'prompt'            = '$_'
    'node'              = 'Node'
    'npm'               = 'npm'
    'pnpm'              = 'pnpm'
    'yarn'              = 'yarn'
    'bun'               = 'bun'
    'deno'              = 'deno'
    'typescript'        = 'TS'
    'javascript'        = 'JS'
    'react'             = 'React'
    'next'              = 'Next'
    'vue'               = 'Vue'
    'nuxt'              = 'Nuxt'
    'svelte'            = 'Svelte'
    'sveltekit'         = 'SvelteKit'
    'angular'           = 'Angular'
    'solid'             = 'Solid'
    'astro'             = 'Astro'
    'qwik'              = 'Qwik'
    'vite'              = 'Vite'
    'rust'              = 'Rust'
    'c'                 = 'C'
    'cpp'               = 'C++'
    'clang'             = 'Clang'
    'cmake'             = 'CMake'
    'make'              = 'Make'
    'ninja'             = 'Ninja'
    'mingw'             = 'MinGW'
    'msvc'              = 'MSVC'
    'go'                = 'Go'
    'golang'            = 'Go'
    'python'            = 'Py'
    'uv'                = 'uv'
    'pip'               = 'pip'
    'poetry'            = 'Poetry'
    'java'              = 'Java'
    'gradle'            = 'Gradle'
    'maven'             = 'Maven'
    'dotnet'            = '.NET'
    'zig'               = 'Zig'
    'php'               = 'PHP'
    'composer'          = 'cmp'
    'ruby'              = 'Ruby'
    'bundler'           = 'bndl'
    'gem'               = 'gem'
    'git'               = 'git'
    'git_branch'        = 'git'
    'git_commit'        = 'git'
    'git_diff'          = 'git'
    'git_merge'         = 'git'
    'stash'             = 'stsh'
    'tag'               = 'tag'
    'package'           = 'pkg'
    'box'               = 'box'
    'folder'            = 'dir'
    'file'              = 'file'
    'gear'              = 'cfg'
    'tools'             = 'tools'
    'wrench'            = 'fix'
    'github'            = 'gh'
    'web'               = 'web'
    'ai'                = 'AI'
    'check'             = '+'
    'cross'             = 'x'
    'warning'           = '!'
    'info'              = 'i'
    'error'             = 'E'
    'star'              = '*'
    'fire'              = '^'
    'rocket'            = '>'
    'arrow_right'       = '->'
    'arrow_up'          = '^'
    'arrow_down'        = 'v'
    'arrow_left'        = '<-'
    'dot'               = '.'
    'circle'            = 'o'
    'square'            = '[]'
    'diamond'           = '<>'
    'home'              = '~'
    'cog'               = 'cfg'
    'pulse'             = '~'
    'heart'             = '<3'
}

function Get-JDIcon {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Name,
        [switch]$UseFallback
    )
    if ($UseFallback -or [bool]$script:JDUseFallback) {
        if ($script:JDIconFallback.Contains($Name)) {
            return $script:JDIconFallback[$Name]
        }
        return '?'
    }
    if ($script:JDIcons.Contains($Name)) {
        return $script:JDIcons[$Name]
    }
    if ($script:JDIconFallback.Contains($Name)) {
        return $script:JDIconFallback[$Name]
    }
    return '?'
}

function Get-JDIconMap {
    [CmdletBinding()]
    param()
    return $script:JDIcons
}

function Get-JDIconFallbackMap {
    [CmdletBinding()]
    param()
    return $script:JDIconFallback
}
