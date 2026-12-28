# PSScriptAnalyzer settings for Picture-House.ps1.
# Run: Invoke-ScriptAnalyzer -Path .\src\Picture-House.ps1 -Settings .\PSScriptAnalyzerSettings.psd1
@{
    Severity     = @('Error', 'Warning')
    ExcludeRules = @(
        # The functions are private GUI helpers inside one script, not exported cmdlets,
        # so -WhatIf/-Confirm support, singular nouns and approved verbs add nothing here.
        'PSUseShouldProcessForStateChangingFunctions',
        'PSUseSingularNouns',
        'PSUseApprovedVerbs',
        # Background workers share helpers through script scope on purpose.
        'PSAvoidGlobalVars',
        # Event handlers have fixed signatures (sender, event args) and not all use both.
        'PSReviewUnusedParameter',
        # Write-Log is the app's own log helper; Windows PowerShell 5.1 and PowerShell 7 have no
        # Write-Log cmdlet, so nothing is hidden by it.
        'PSAvoidOverwritingBuiltInCmdlets',
        # The parts are dot-sourced into one script: a variable set in one part is used in another,
        # which this rule (checking file by file) can't see.
        'PSUseDeclaredVarsMoreThanAssignments'
    )
}
