# Utilities Module for CompRemed
# Low-risk helpers extracted from GUI for reuse

function Test-EmailFormat {
    param(
        [Parameter(Mandatory=$true)][string]$Email
    )
    return ($Email -match '^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
}

function Save-EmailConfig {
    param(
        [string]$ToEmail,
        [string]$CcEmail
    )
    try {
        $configFolder = ".\Config"
        if (-not (Test-Path $configFolder)) {
            New-Item -Path $configFolder -ItemType Directory -Force | Out-Null
        }
        $configPath = "$configFolder\email-config.json"
        $config = @{
            ToEmail = $ToEmail
            CcEmail = $CcEmail
            LastSaved = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
        }
        $config | ConvertTo-Json | Out-File -FilePath $configPath -Encoding UTF8
    } catch {
        # fail silently; config persistence is non-critical
    }
}

function Load-EmailConfig {
    try {
        $configPath = ".\Config\email-config.json"
        if (Test-Path $configPath) {
            return (Get-Content $configPath -Raw | ConvertFrom-Json)
        }
        return $null
    } catch {
        return $null
    }
}
