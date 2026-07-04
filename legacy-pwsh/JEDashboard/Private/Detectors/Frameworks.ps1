# Frameworks.ps1 - detect frameworks by inspecting the closest package.json /
# Cargo.toml / pyproject.toml / go.mod / pubspec.yaml / composer.json / etc.
# Falls back to a workspace-wide search when no lockfile is found.

Set-StrictMode -Version Latest

function Get-JDFrameworkInfo {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([string]$Path)

    if ([string]::IsNullOrEmpty($Path)) {
        $Path = (Get-Location).Path
    }
    return Invoke-JDCached -Key "fw:$Path" -TtlSeconds 30 -Producer {
        $info = [ordered]@{
            Path      = $Path
            Frontend  = @()
            Desktop   = @()
            Backend   = @()
            Meta      = @()
            Css       = @()
            Other     = @()
            Raw       = @{}
        }

        $pkg = $null
        $pkgPath = Join-Path -Path $Path -ChildPath 'package.json'
        if (Test-Path -LiteralPath $pkgPath) {
            $pkg = Read-JDPackageJson -Path $pkgPath
        }

        if ($pkg) {
            $info.Path = $Path
            $deps = @{}
            if ($pkg.ContainsKey('dependencies') -and $pkg.dependencies) {
                foreach ($k in $pkg.dependencies.Keys) { $deps[$k] = $pkg.dependencies[$k] }
            }
            if ($pkg.ContainsKey('devDependencies') -and $pkg.devDependencies) {
                foreach ($k in $pkg.devDependencies.Keys) { $deps[$k] = $pkg.devDependencies[$k] }
            }
            if ($pkg.ContainsKey('peerDependencies') -and $pkg.peerDependencies) {
                foreach ($k in $pkg.peerDependencies.Keys) { $deps[$k] = $pkg.peerDependencies[$k] }
            }

            $frontend = @{
                'react'     = 'react'
                'next'      = 'next'
                'vite'      = 'vite'
                'angular'   = '@angular/core'
                'vue'       = 'vue'
                'nuxt'      = 'nuxt'
                'solid'     = 'solid-js'
                'svelte'    = 'svelte'
                'sveltekit' = '@sveltejs/kit'
                'astro'     = 'astro'
                'qwik'      = '@builder.io/qwik'
                '@builder.io/qwik' = 'qwik'
                '@builder.io/qwik-city' = 'qwik'
            }
            $desktop = @{
                'tauri'      = '@tauri-apps/api'
                'electron'   = 'electron'
                'wails'      = '@wailsapp/runtime'
            }
            $backend = @{
                'express'  = 'express'
                'nestjs'   = '@nestjs/core'
                'hono'     = 'hono'
                'fastify'  = 'fastify'
                'koa'      = 'koa'
                'adonis'   = '@adonisjs/core'
            }
            $meta = @{
                'turborepo' = 'turbo'
                'nx'        = 'nx'
                'lerna'     = 'lerna'
            }
            $css = @{
                'tailwindcss' = 'tailwindcss'
                'tailwind'    = 'tailwindcss'
                '@tailwindcss/postcss' = 'tailwindcss'
                'shadcn-ui'   = 'shadcn-ui'
                'shadcn'      = 'shadcn-ui'
                'unocss'      = 'unocss'
                'bootstrap'   = 'bootstrap'
                'bulma'       = 'bulma'
                'sass'        = 'sass'
                'less'        = 'less'
                'postcss'     = 'postcss'
            }

            foreach ($map in @($frontend, $desktop, $backend, $meta, $css)) {
                foreach ($key in $map.Keys) {
                    if ($deps.ContainsKey($key)) {
                        $value = $deps[$key]
                        $valueStr = if ($value -is [string]) { $value } else { $value.ToString() }
                        $info.Raw[$map[$key]] = $valueStr
                    }
                }
            }

            $info.Frontend = @($frontend.Keys | Where-Object { $deps.ContainsKey($_) } | ForEach-Object { $frontend[$_] })
            $info.Desktop  = @($desktop.Keys  | Where-Object { $deps.ContainsKey($_) } | ForEach-Object { $desktop[$_] })
            $info.Backend  = @($backend.Keys  | Where-Object { $deps.ContainsKey($_) } | ForEach-Object { $backend[$_] })
            $info.Meta     = @($meta.Keys     | Where-Object { $deps.ContainsKey($_) } | ForEach-Object { $meta[$_] })
            $info.Css      = @($css.Keys      | Where-Object { $deps.ContainsKey($_) } | ForEach-Object { $css[$_] })
        } else {
            # search for any nested package.json
            try {
                $found = Get-ChildItem -LiteralPath $Path -Filter 'package.json' -Recurse -Depth 3 -ErrorAction SilentlyContinue | Select-Object -First 1
                if ($found) {
                    $nested = Read-JDPackageJson -Path $found.FullName
                    if ($nested -and $nested.ContainsKey('dependencies') -and $nested.dependencies) {
                        $info.Other += 'package.json:' + $found.Directory.Name
                    }
                }
            } catch {}
        }

        $cargoPath = Join-Path -Path $Path -ChildPath 'Cargo.toml'
        if (Test-Path -LiteralPath $cargoPath) {
            $info.Other += 'rust'
            try {
                $cargo = Get-Content -LiteralPath $cargoPath -Raw | ConvertFrom-Json -AsHashtable -ErrorAction Stop
                if ($cargo.ContainsKey('name') -and $cargo.name) { $info.Raw['rust.crate'] = $cargo.name }
                if ($cargo.ContainsKey('package') -and $cargo.package -and $cargo.package.ContainsKey('edition') -and $cargo.package.edition) {
                    $info.Raw['rust.edition'] = $cargo.package.edition
                }
            } catch {}
        }

        $pyPath = Join-Path -Path $Path -ChildPath 'pyproject.toml'
        if (Test-Path -LiteralPath $pyPath) {
            $info.Other += 'python'
            try {
                $raw = Get-Content -LiteralPath $pyPath -Raw -ErrorAction Stop
                $m = [System.Text.RegularExpressions.Regex]::Match($raw, '^name\s*=\s*"(?<n>[^"]+)"', [System.Text.RegularExpressions.RegexOptions]::Multiline)
                if ($m.Success) { $info.Raw['python.name'] = $m.Groups['n'].Value }
            } catch {}
        }

        $goPath = Join-Path -Path $Path -ChildPath 'go.mod'
        if (Test-Path -LiteralPath $goPath) {
            $info.Other += 'go'
            try {
                $raw = Get-Content -LiteralPath $goPath -Raw -ErrorAction Stop
                $m = [System.Text.RegularExpressions.Regex]::Match($raw, '^module\s+(?<n>\S+)', [System.Text.RegularExpressions.RegexOptions]::Multiline)
                if ($m.Success) { $info.Raw['go.module'] = $m.Groups['n'].Value }
            } catch {}
        }

        $csproj = Get-ChildItem -LiteralPath $Path -Filter '*.csproj' -File -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($csproj) {
            $info.Other += 'dotnet'
        }

        $sln = Get-ChildItem -LiteralPath $Path -Filter '*.sln' -File -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($sln) {
            $info.Other += 'solution'
        }

        $mixPath = Join-Path -Path $Path -ChildPath 'mix.exs'
        if (Test-Path -LiteralPath $mixPath) { $info.Other += 'elixir' }

        $pomPath = Join-Path -Path $Path -ChildPath 'pom.xml'
        if (Test-Path -LiteralPath $pomPath) { $info.Other += 'maven' }

        $gradlePath = Join-Path -Path $Path -ChildPath 'build.gradle'
        if (Test-Path -LiteralPath $gradlePath -ErrorAction SilentlyContinue) { $info.Other += 'gradle' }

        return $info
    }
}

function Get-JDProjectInfo {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([string]$Path)

    if ([string]::IsNullOrEmpty($Path)) {
        $Path = (Get-Location).Path
    }
    return Invoke-JDCached -Key "project:$Path" -TtlSeconds 30 -Producer {
        $info = [ordered]@{
            Path = $Path
            Files = @()
            Package = $null
            Cargo = $null
            Python = $null
            Go = $null
            Dotnet = $null
        }

        $pkg = Join-Path -Path $Path -ChildPath 'package.json'
        if (Test-Path -LiteralPath $pkg) {
            $p = Read-JDPackageJson -Path $pkg
            if ($p) {
                $scripts = if ($p.ContainsKey('scripts') -and $p.scripts) { @($p.scripts.Keys) } else { @() }
                $deps    = if ($p.ContainsKey('dependencies') -and $p.dependencies) { @($p.dependencies.Keys) } else { @() }
                $devDeps = if ($p.ContainsKey('devDependencies') -and $p.devDependencies) { @($p.devDependencies.Keys) } else { @() }
                $pm = 'npm'
                if     (Test-Path -LiteralPath (Join-Path $Path 'pnpm-lock.yaml'))  { $pm = 'pnpm' }
                elseif (Test-Path -LiteralPath (Join-Path $Path 'yarn.lock'))      { $pm = 'yarn' }
                elseif (Test-Path -LiteralPath (Join-Path $Path 'bun.lockb'))      { $pm = 'bun' }
                elseif (Test-Path -LiteralPath (Join-Path $Path 'package-lock.json')) { $pm = 'npm' }
                $framework = $null
                foreach ($f in 'next','nuxt','@nestjs/core','@angular/core','svelte','vue','astro','@builder.io/qwik','react','vite') {
                    if ($deps -contains $f -or $devDeps -contains $f) { $framework = $f; break }
                }
        $info.Package = [ordered]@{
            Name        = if ($p.ContainsKey('name')) { $p['name'] } else { $null }
            Version     = if ($p.ContainsKey('version')) { $p['version'] } else { $null }
            Description = if ($p.ContainsKey('description')) { $p['description'] } else { $null }
            Type        = if ($p.ContainsKey('type')) { $p['type'] } else { $null }
            Private     = if ($p.ContainsKey('private')) { $p['private'] } else { $null }
            PackageManager = $pm
            Framework   = $framework
            ScriptsCount = @($scripts).Count
            DependencyCount = @($deps).Count
            DevDependencyCount = @($devDeps).Count
            Scripts     = $scripts
            Dependencies = $deps
            Stack       = @(Get-JDProjectStack -Path $Path)
        }
            }
        }

        $cargo = Join-Path -Path $Path -ChildPath 'Cargo.toml'
        if (Test-Path -LiteralPath $cargo) {
            try {
                $raw = Get-Content -LiteralPath $cargo -Raw -ErrorAction Stop
                $mName    = [regex]::Match($raw, '(?m)^name\s*=\s*"(?<n>[^"]+)"')
                $mEdition = [regex]::Match($raw, '(?m)^edition\s*=\s*"(?<n>[^"]+)"')
                $mVersion = [regex]::Match($raw, '(?m)^version\s*=\s*"(?<n>[^"]+)"')
                $info.Cargo = [ordered]@{
                    Name        = if ($mName.Success)    { $mName.Groups['n'].Value }    else { $null }
                    Edition     = if ($mEdition.Success) { $mEdition.Groups['n'].Value } else { $null }
                    Version     = if ($mVersion.Success) { $mVersion.Groups['n'].Value } else { $null }
                    DependencyCount = ([regex]::Matches($raw, '(?m)^\[dependencies\.[^\]]+\]') ).Count + ([regex]::Matches($raw, '(?m)^\[dependencies\]\s*\n' )).Count
                }
            } catch {}
        }

        $py = Join-Path -Path $Path -ChildPath 'pyproject.toml'
        if (Test-Path -LiteralPath $py) {
            try {
                $raw = Get-Content -LiteralPath $py -Raw -ErrorAction Stop
                $mName    = [regex]::Match($raw, '(?m)^\s*name\s*=\s*"(?<n>[^"]+)"')
                $mVersion = [regex]::Match($raw, '(?m)^\s*version\s*=\s*"(?<n>[^"]+)"')
                $mReqPy   = [regex]::Match($raw, '(?m)requires-python\s*=\s*"(?<n>[^"]+)"')
                $info.Python = [ordered]@{
                    Name    = if ($mName.Success)    { $mName.Groups['n'].Value }    else { $null }
                    Version = if ($mVersion.Success) { $mVersion.Groups['n'].Value } else { $null }
                    RequiresPython = if ($mReqPy.Success) { $mReqPy.Groups['n'].Value } else { $null }
                }
            } catch {}
        }

        $gomod = Join-Path -Path $Path -ChildPath 'go.mod'
        if (Test-Path -LiteralPath $gomod) {
            try {
                $raw = Get-Content -LiteralPath $gomod -Raw -ErrorAction Stop
                $mModule = [regex]::Match($raw, '(?m)^module\s+(?<n>\S+)')
                $mGo     = [regex]::Match($raw, '(?m)^go\s+(?<n>\S+)')
                $info.Go = [ordered]@{
                    Module  = if ($mModule.Success) { $mModule.Groups['n'].Value } else { $null }
                    Go      = if ($mGo.Success)     { $mGo.Groups['n'].Value }     else { $null }
                }
            } catch {}
        }

        $csproj = Get-ChildItem -LiteralPath $Path -Filter '*.csproj' -File -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($csproj) {
            $info.Dotnet = [ordered]@{
                Name = [System.IO.Path]::GetFileNameWithoutExtension($csproj.Name)
                Path = $csproj.FullName
            }
        }

        foreach ($f in @('README.md','LICENSE','Dockerfile','docker-compose.yml','Makefile','Cargo.toml','package.json','pyproject.toml','go.mod','pubspec.yaml','composer.json','mix.exs','build.gradle','pom.xml')) {
            if (Test-Path -LiteralPath (Join-Path $Path $f)) { $info.Files += $f }
        }
        return $info
    }
}

$script:JDFrontendMap = @{
    'next'              = 'Next.js'
    'react'             = 'React'
    'react-dom'         = 'React'
    'vite'              = 'Vite'
    'svelte'            = 'Svelte'
    '@sveltejs/kit'     = 'SvelteKit'
    'astro'             = 'Astro'
    'solid-js'          = 'Solid'
    'tauri'             = 'Tauri'
    '@tauri-apps/api'   = 'Tauri'
    'electron'          = 'Electron'
    'nuxt'              = 'Nuxt'
    'remix'             = 'Remix'
    'gatsby'            = 'Gatsby'
    'vue'               = 'Vue'
    'angular'           = 'Angular'
    'preact'            = 'Preact'
    'qwik'              = 'Qwik'
    '@builder.io/qwik'  = 'Qwik'
}

function Get-JDFrontendFrameworks {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param([string]$Path)
    if ([string]::IsNullOrEmpty($Path)) { $Path = (Get-Location).Path }
    return Invoke-JDCached -Key "frontend:$Path" -TtlSeconds 60 -Producer {
        $found = [ordered]@{
            Frameworks = @()
            HasPackageJson = $false
            HasTypeScript  = $false
            PackageManager = $null
        }
        $pkgPath = Join-Path $Path 'package.json'
        if (-not (Test-Path -LiteralPath $pkgPath)) { return $found }
        $found.HasPackageJson = $true
        try {
            $raw = Get-Content -LiteralPath $pkgPath -Raw -ErrorAction Stop
            $pkg = $raw | ConvertFrom-Json -ErrorAction Stop
        } catch { return $found }
        $deps = @{}
        foreach ($p in @('dependencies','devDependencies','peerDependencies','optionalDependencies')) {
            $prop = $pkg.PSObject.Properties[$p]
            if ($null -ne $prop -and $null -ne $prop.Value) {
                foreach ($d in $prop.Value.PSObject.Properties) { $deps[$d.Name] = $true }
            }
        }
        if ($deps.ContainsKey('typescript')) { $found.HasTypeScript = $true }
        $seen = @{}
        foreach ($k in $deps.Keys) {
            if ($script:JDFrontendMap.ContainsKey($k) -and -not $seen[$k]) {
                $found.Frameworks += $script:JDFrontendMap[$k]
                $seen[$k] = $true
            }
        }
        if ($deps.ContainsKey('@sveltejs/kit')) { $found.Frameworks = @('SvelteKit') + @($found.Frameworks | Where-Object { $_ -ne 'Svelte' }) }
        if ($deps.ContainsKey('next')) { $found.Frameworks = @('Next.js') + @($found.Frameworks | Where-Object { $_ -in @('React','Tauri','Electron') }) }
        if ($deps.ContainsKey('nuxt')) { $found.Frameworks = @('Nuxt') + @($found.Frameworks | Where-Object { $_ -eq 'Vue' }) }
        if ($deps.ContainsKey('@tauri-apps/api')) { $found.Frameworks = @('Tauri') + @($found.Frameworks | Where-Object { $_ -ne 'Tauri' }) }
        $found.Frameworks = @($found.Frameworks | Select-Object -Unique)
        if (Test-Path -LiteralPath (Join-Path $Path 'pnpm-lock.yaml'))      { $found.PackageManager = 'pnpm' }
        elseif (Test-Path -LiteralPath (Join-Path $Path 'yarn.lock'))      { $found.PackageManager = 'yarn' }
        elseif (Test-Path -LiteralPath (Join-Path $Path 'bun.lockb'))     { $found.PackageManager = 'bun' }
        elseif (Test-Path -LiteralPath (Join-Path $Path 'package-lock.json')) { $found.PackageManager = 'npm' }
        elseif ($deps.ContainsKey('deno'))                                { $found.PackageManager = 'deno' }
        return $found
    }
}

$script:JDProjectTypeOrder = @(
    @{ Label = 'Node';   Test = { param($p) Test-Path -LiteralPath (Join-Path $p 'package.json') } }
    @{ Label = 'Rust';   Test = { param($p) Test-Path -LiteralPath (Join-Path $p 'Cargo.toml') } }
    @{ Label = 'Go';     Test = { param($p) Test-Path -LiteralPath (Join-Path $p 'go.mod') } }
    @{ Label = 'Python'; Test = { param($p) Test-Path -LiteralPath (Join-Path $p 'pyproject.toml') } }
    @{ Label = 'Python'; Test = { param($p) Test-Path -LiteralPath (Join-Path $p 'requirements.txt') } }
    @{ Label = 'Dart';   Test = { param($p) Test-Path -LiteralPath (Join-Path $p 'pubspec.yaml') } }
    @{ Label = 'PHP';    Test = { param($p) Test-Path -LiteralPath (Join-Path $p 'composer.json') } }
    @{ Label = 'Ruby';   Test = { param($p) Test-Path -LiteralPath (Join-Path $p 'Gemfile') } }
    @{ Label = 'Elixir'; Test = { param($p) Test-Path -LiteralPath (Join-Path $p 'mix.exs') } }
    @{ Label = 'Maven';  Test = { param($p) Test-Path -LiteralPath (Join-Path $p 'pom.xml') } }
    @{ Label = 'Gradle'; Test = { param($p) Test-Path -LiteralPath (Join-Path $p 'build.gradle') -PathType Leaf } }
    @{ Label = '.NET';   Test = { param($p) [bool](Get-ChildItem -LiteralPath $p -Filter '*.csproj' -ErrorAction SilentlyContinue) } }
    @{ Label = '.NET';   Test = { param($p) [bool](Get-ChildItem -LiteralPath $p -Filter '*.sln' -ErrorAction SilentlyContinue) } }
    @{ Label = 'Zig';    Test = { param($p) Test-Path -LiteralPath (Join-Path $p 'build.zig') } }
    @{ Label = 'Deno';   Test = { param($p) Test-Path -LiteralPath (Join-Path $p 'deno.json') -PathType Leaf } }
    @{ Label = 'Deno';   Test = { param($p) Test-Path -LiteralPath (Join-Path $p 'deno.jsonc') -PathType Leaf } }
    @{ Label = 'Bun';    Test = { param($p) Test-Path -LiteralPath (Join-Path $p 'bun.lockb') -PathType Leaf } }
)

function Get-JDProjectType {
    [CmdletBinding()]
    [OutputType([string])]
    param([string]$Path)
    if ([string]::IsNullOrEmpty($Path)) { $Path = (Get-Location).Path }
    $primary = $null
    foreach ($entry in $script:JDProjectTypeOrder) {
        $r = & $entry.Test $Path 2>$null
        if ($r) { $primary = $entry.Label; break }
    }
    if (-not $primary) {
        $exts = @()
        try {
            $files = Get-ChildItem -LiteralPath $Path -File -ErrorAction SilentlyContinue | Select-Object -First 50
            if ($files) { $exts = $files.Extension }
        } catch {}
        if ($exts.Count -gt 0) {
            $counts = $exts | Group-Object | Sort-Object Count -Descending
            $top = ($counts | Select-Object -First 1).Name
            $map = @{ '.py'='Python'; '.js'='Node'; '.ts'='Node'; '.rs'='Rust'; '.go'='Go'; '.java'='Java'; '.rb'='Ruby'; '.cs'='.NET'; '.php'='PHP'; '.dart'='Dart'; '.ex'='Elixir'; '.exs'='Elixir'; '.zig'='Zig' }
            if ($map.ContainsKey($top)) { $primary = $map[$top] }
        }
    }
    if (-not $primary) { return $null }
    $sub = $null
    if ($primary -eq 'Node') {
        $fe = Get-JDFrontendFrameworks -Path $Path
        if ($fe.HasTypeScript) { $sub = 'TypeScript' }
        if ($fe.HasPackageJson) {
            try {
                $pkg = Get-Content -LiteralPath (Join-Path $Path 'package.json') -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
                if ($pkg.type -eq 'module') { $sub = if ($sub) { "$sub ESM" } else { 'ESM' } }
            } catch {}
        }
    }
    if ($primary -eq 'Python') {
        if (Test-Path -LiteralPath (Join-Path $Path 'pyproject.toml')) {
            try {
                $c = Get-Content -LiteralPath (Join-Path $Path 'pyproject.toml') -Raw -ErrorAction Stop
                if ($c -match '\[tool\.poetry\]') { $sub = 'Poetry' }
                elseif ($c -match '\[tool\.uv\]') { $sub = 'uv' }
                elseif ($c -match '\[tool\.pdm\]') { $sub = 'PDM' }
            } catch {}
        }
    }
    if ($sub) { return "$primary ($sub)" }
    return $primary
}

$script:JDLibraryMap = @{
    'drizzle-orm'              = @{ Name='Drizzle'; Kind='orm' }
    'prisma'                   = @{ Name='Prisma';  Kind='orm' }
    '@prisma/client'           = @{ Name='Prisma';  Kind='orm' }
    'kysely'                   = @{ Name='Kysely';  Kind='orm' }
    'typeorm'                  = @{ Name='TypeORM'; Kind='orm' }
    'sequelize'                = @{ Name='Sequelize'; Kind='orm' }
    'mongoose'                 = @{ Name='Mongoose'; Kind='orm' }
    'pg'                       = @{ Name='PostgreSQL'; Kind='db' }
    'postgres'                 = @{ Name='PostgreSQL'; Kind='db' }
    '@neondatabase/serverless' = @{ Name='Neon'; Kind='db' }
    '@vercel/postgres'         = @{ Name='Vercel Postgres'; Kind='db' }
    'mysql2'                   = @{ Name='MySQL'; Kind='db' }
    'mysql'                    = @{ Name='MySQL'; Kind='db' }
    '@planetscale/database'    = @{ Name='PlanetScale'; Kind='db' }
    'better-sqlite3'           = @{ Name='SQLite'; Kind='db' }
    '@libsql/client'           = @{ Name='libSQL'; Kind='db' }
    'mongodb'                  = @{ Name='MongoDB'; Kind='db' }
    'ioredis'                  = @{ Name='Redis'; Kind='db' }
    'redis'                    = @{ Name='Redis'; Kind='db' }
    '@upstash/redis'           = @{ Name='Upstash Redis'; Kind='db' }
    '@vercel/blob'             = @{ Name='Vercel Blob'; Kind='storage' }
    '@vercel/kv'               = @{ Name='Vercel KV'; Kind='storage' }
    '@aws-sdk/client-s3'       = @{ Name='S3'; Kind='storage' }
    'firebase'                 = @{ Name='Firebase'; Kind='storage' }
    '@supabase/supabase-js'    = @{ Name='Supabase'; Kind='bff' }
    'convex'                   = @{ Name='Convex'; Kind='bff' }
    'next-auth'                = @{ Name='Auth.js'; Kind='auth' }
    '@auth/core'               = @{ Name='Auth.js'; Kind='auth' }
    '@clerk/nextjs'            = @{ Name='Clerk'; Kind='auth' }
    'lucia'                    = @{ Name='Lucia'; Kind='auth' }
    'hono'                     = @{ Name='Hono'; Kind='api' }
    'trpc'                     = @{ Name='tRPC'; Kind='api' }
    '@trpc/server'             = @{ Name='tRPC'; Kind='api' }
    '@trpc/client'             = @{ Name='tRPC'; Kind='api' }
    'graphql'                  = @{ Name='GraphQL'; Kind='api' }
    '@apollo/server'           = @{ Name='Apollo'; Kind='api' }
    'zustand'                  = @{ Name='Zustand'; Kind='state' }
    'jotai'                    = @{ Name='Jotai'; Kind='state' }
    '@reduxjs/toolkit'         = @{ Name='Redux'; Kind='state' }
    '@tanstack/react-query'    = @{ Name='TanStack Query'; Kind='data' }
    'swr'                      = @{ Name='SWR'; Kind='data' }
    'zod'                      = @{ Name='Zod'; Kind='validate' }
    'valibot'                  = @{ Name='Valibot'; Kind='validate' }
    'yup'                      = @{ Name='Yup'; Kind='validate' }
    'tailwindcss'              = @{ Name='Tailwind'; Kind='ui' }
    'framer-motion'            = @{ Name='Framer Motion'; Kind='ui' }
    'lucide-react'             = @{ Name='Lucide'; Kind='ui' }
    '@radix-ui/react-icons'    = @{ Name='Radix'; Kind='ui' }
    'react-hook-form'          = @{ Name='React Hook Form'; Kind='ui' }
    'recharts'                 = @{ Name='Recharts'; Kind='ui' }
    'next-themes'              = @{ Name='next-themes'; Kind='ui' }
    'resend'                   = @{ Name='Resend'; Kind='email' }
    'nodemailer'               = @{ Name='Nodemailer'; Kind='email' }
    '@react-email/components'  = @{ Name='React Email'; Kind='email' }
    'stripe'                   = @{ Name='Stripe'; Kind='pay' }
    'openai'                   = @{ Name='OpenAI SDK'; Kind='ai' }
    '@anthropic-ai/sdk'        = @{ Name='Anthropic SDK'; Kind='ai' }
    'ai'                       = @{ Name='AI SDK'; Kind='ai' }
    'ollama'                   = @{ Name='Ollama'; Kind='ai' }
    'langchain'                = @{ Name='LangChain'; Kind='ai' }
    '@langchain/core'          = @{ Name='LangChain'; Kind='ai' }
    'dayjs'                    = @{ Name='Day.js'; Kind='time' }
    'date-fns'                 = @{ Name='date-fns'; Kind='time' }
    'luxon'                    = @{ Name='Luxon'; Kind='time' }
    'nanoid'                   = @{ Name='nanoid'; Kind='util' }
    'uuid'                     = @{ Name='uuid'; Kind='util' }
    'bcryptjs'                 = @{ Name='bcrypt'; Kind='util' }
}

$script:JDLibraryPriority = @('orm','db','auth','api','bff','validate','state','data','pay','storage','email','ui','time','util','ai')
$script:JDLibraryMax     = 5

function Get-JDPackageVersion {
    [CmdletBinding()]
    [OutputType([string])]
    param([string]$Path,[string]$Name,[hashtable]$Pkg)
    $raw = $null
    if ($Pkg) {
        foreach ($k in 'dependencies','devDependencies','peerDependencies','optionalDependencies') {
            if ($Pkg.ContainsKey($k) -and $Pkg[$k] -and $Pkg[$k].ContainsKey($Name)) {
                $raw = [string]$Pkg[$k][$Name]
                break
            }
        }
    }
    if ($raw) {
        $clean = ($raw -replace '^\^','' -replace '^~','' -replace '^>=','' -replace '^=')
        if ($clean -match '(\d+)(?:\.\d+)?') { return $Matches[1] }
    }
    $nm = Join-Path -Path $Path -ChildPath (Join-Path 'node_modules' $Name)
    $pkgFile = Join-Path -Path $nm -ChildPath 'package.json'
    if (Test-Path -LiteralPath $pkgFile) {
        try {
            $obj = Get-Content -LiteralPath $pkgFile -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
            if ($obj.version) {
                $v = [string]$obj.version
                if ($v -match '(\d+)(?:\.\d+)?') { return $Matches[1] }
            }
        } catch {}
    }
    return $null
}

function Get-JDProjectStack {
    [CmdletBinding()]
    param([string]$Path)
    if ([string]::IsNullOrEmpty($Path)) { $Path = (Get-Location).Path }
    $pkgPath = Join-Path -Path $Path -ChildPath 'package.json'
    if (-not (Test-Path -LiteralPath $pkgPath)) { return ,@() }
    $pkg = Read-JDPackageJson -Path $pkgPath
    if (-not $pkg) { return ,@() }
    $deps    = if ($pkg.ContainsKey('dependencies') -and $pkg['dependencies']) { @($pkg['dependencies'].Keys) } else { @() }
    $devDeps = if ($pkg.ContainsKey('devDependencies') -and $pkg['devDependencies']) { @($pkg['devDependencies'].Keys) } else { @() }
    $all = @($deps) + @($devDeps)
    $stack = @()
    $seen  = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    $hasTs = ($all -contains 'typescript') -or (Test-Path -LiteralPath (Join-Path $Path 'tsconfig.json'))
    if ($hasTs) {
        $v = Get-JDPackageVersion -Path $Path -Name 'typescript' -Pkg $pkg
        $stack += [pscustomobject]@{ Name = 'TypeScript'; Version = $v; Kind = 'lang' }
        [void]$seen.Add('TypeScript')
    } else {
        $js = ($all -contains 'tsx') -or (Test-Path -LiteralPath (Join-Path $Path 'jsconfig.json'))
        if ($js) {
            $stack += [pscustomobject]@{ Name = 'JavaScript'; Version = $null; Kind = 'lang' }
            [void]$seen.Add('JavaScript')
        }
    }
    $fwName = $null
    $fwKey  = $null
    foreach ($f in @('next','nuxt','@nestjs/core','@angular/core','@sveltejs/kit','remix','@builder.io/qwik','svelte','vue','astro','gatsby','react','solid-js','preact','qwik','vite','@tanstack/start','redwood')) {
        if ($all -contains $f) { $fwKey = $f; break }
    }
    if ($fwKey) {
        $entry = $script:JDFrontendMap[$fwKey]
        if ($entry) {
            $fwName = [string]$entry
            $v = Get-JDPackageVersion -Path $Path -Name $fwKey -Pkg $pkg
            $stack += [pscustomobject]@{ Name = $fwName; Version = $v; Kind = 'framework' }
            [void]$seen.Add($fwName)
        }
    }
    foreach ($kind in $script:JDLibraryPriority) {
        if ($stack.Count -ge ($script:JDLibraryMax + 2)) { break }
        foreach ($d in $all) {
            if (-not $script:JDLibraryMap.ContainsKey($d)) { continue }
            $entry = $script:JDLibraryMap[$d]
            if (-not $entry) { continue }
            if ($entry.Kind -ne $kind) { continue }
            if ($seen.Contains($entry.Name)) { continue }
            $v = Get-JDPackageVersion -Path $Path -Name $d -Pkg $pkg
            $stack += [pscustomobject]@{ Name = [string]$entry.Name; Version = $v; Kind = [string]$kind }
            [void]$seen.Add([string]$entry.Name)
            break
        }
    }
    return ,$stack
}
