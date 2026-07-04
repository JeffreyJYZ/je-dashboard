# AI.ps1 - detect AI ecosystem presence: env vars, config files, CLI tools.

Set-StrictMode -Version Latest

$script:JDAISpecs = @(
    @{ Name = 'OpenAI';      Keys = @('OPENAI_API_KEY');                     Clis = @('openai', 'codex');     Configs = @("$HOME\.config\openai", "$HOME\.openai") }
    @{ Name = 'Anthropic';   Keys = @('ANTHROPIC_API_KEY');                  Clis = @('claude');              Configs = @("$HOME\.claude.json", "$HOME\.claude", "$HOME\.config\anthropic") }
    @{ Name = 'Google';      Keys = @('GOOGLE_API_KEY','GEMINI_API_KEY');    Clis = @('gemini','gcloud');     Configs = @("$HOME\.config\google", "$HOME\.config\gcloud") }
    @{ Name = 'OpenRouter';  Keys = @('OPENROUTER_API_KEY');                 Clis = @();                      Configs = @("$HOME\.config\openrouter") }
    @{ Name = 'Mistral';     Keys = @('MISTRAL_API_KEY');                    Clis = @('mistral');             Configs = @("$HOME\.config\mistral") }
    @{ Name = 'HuggingFace'; Keys = @('HUGGINGFACE_API_KEY','HF_TOKEN');     Clis = @('huggingface-cli');     Configs = @("$HOME\.cache\huggingface", "$HOME\.huggingface") }
    @{ Name = 'Cohere';      Keys = @('COHERE_API_KEY','CO_API_KEY');        Clis = @('cohere');              Configs = @("$HOME\.config\cohere") }
    @{ Name = 'Ollama';      Keys = @();                                     Clis = @('ollama');              Configs = @("$HOME\.ollama") }
    @{ Name = 'GitHub';      Keys = @('GITHUB_TOKEN','GH_TOKEN');            Clis = @('gh');                  Configs = @("$HOME\.config\gh") }
)

function Get-JDAISpecs { return $script:JDAISpecs }

function Get-JDAIService {
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param([Parameter(Mandatory)][hashtable]$Spec)
    $hasKey = $false
    foreach ($k in $Spec.Keys) { if (Test-Path -LiteralPath "env:$k") { $hasKey = $true; break } }
    $cliFound = @()
    foreach ($c in $Spec.Clis) { if (Get-Command -Name $c -ErrorAction SilentlyContinue) { $cliFound += $c } }
    $configFound = @()
    foreach ($p in $Spec.Configs) { if (Test-Path -LiteralPath $p) { $configFound += $p } }
    $status = if ($hasKey) { 'key' } elseif ($cliFound.Count -gt 0) { 'cli' } elseif ($configFound.Count -gt 0) { 'config' } else { 'none' }
    return [pscustomobject]@{
        Name    = $Spec.Name
        Status  = $status
        HasKey  = $hasKey
        Clis    = $cliFound
        Configs = $configFound
    }
}

function Get-JDAIEcosystem {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param()
    return Invoke-JDCached -Key 'ai.ecosystem' -TtlSeconds 120 -Producer {
        $info = [ordered]@{
            Detected = @()
            Keys     = @()
            Clis     = @()
        }
        foreach ($spec in $script:JDAISpecs) {
            $svc = Get-JDAIService -Spec $spec
            if ($svc.Status -ne 'none') { $info.Detected += $svc }
            if ($svc.HasKey) {
                foreach ($k in $spec.Keys) { if (Test-Path -LiteralPath "env:$k") { $info.Keys += $k } }
            }
            $info.Clis += $svc.Clis
        }
        return $info
    }
}
