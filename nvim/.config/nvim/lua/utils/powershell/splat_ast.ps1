# AST half of the splatting refactor. Passed to -Command by splat.lua, so it also
# runs where the execution policy blocks script files.
#   stdin:  "<selection start> <selection end>\n<buffer text>" as UTF-8, offsets in UTF-16 units
#   stdout: JSON, either { ok, start, finish, text } or { ok = false, message }
$ErrorActionPreference = 'Stop'
$Language = 'System.Management.Automation.Language'

# Parameters that are switches on every command they appear on. `-Force $path`
# binds $path positionally, so reading it as Force = $path would change meaning.
# The parser cannot see this for other switches without resolving the command.
$KnownSwitches = 'Verbose', 'Debug', 'WhatIf', 'Confirm', 'Force', 'PassThru', 'Recurse', 'AsJob'

function Test-Type($Ast, [string[]]$Names) {
    foreach ($name in $Names) {
        if ($Ast -is "$Language.$name") { return $true }
    }
    return $false
}

function Format-Value($Ast) {
    $source = $Ast.Extent.Text
    if (Test-Type $Ast 'ArrayLiteralAst') {
        return (@($Ast.Elements | ForEach-Object { Format-Value $_ }) -join ', ')
    }
    if (Test-Type $Ast 'StringConstantExpressionAst') {
        if ($Ast.StringConstantType -eq 'BareWord') { return "'" + ($Ast.Value -replace "'", "''") + "'" }
        return $source
    }
    if (Test-Type $Ast 'ExpandableStringExpressionAst') {
        if ($Ast.StringConstantType -ne 'BareWord') { return $source }
        if ($source.Contains('"')) { throw "Cannot quote the argument $source." }
        return '"' + $source + '"'
    }
    if (Test-Type $Ast 'ConstantExpressionAst') {
        # Arguments keep their source text for [string] parameters, values do not.
        if ("$($Ast.Value)" -cne $source) { throw "The number $source may not bind the same way as a hashtable value." }
        return $source
    }
    if ((Test-Type $Ast 'VariableExpressionAst') -and $Ast.Splatted) { throw 'The command is already splatted.' }
    if (Test-Type $Ast 'VariableExpressionAst', 'MemberExpressionAst', 'IndexExpressionAst', 'ParenExpressionAst',
        'SubExpressionAst', 'ArrayExpressionAst', 'HashtableAst', 'ScriptBlockExpressionAst', 'TypeExpressionAst') {
        return $source
    }
    throw "Unsupported argument: $source"
}

function Read-Parameters($Command) {
    $elements = $Command.CommandElements
    $parameters = [ordered]@{}
    for ($i = 1; $i -lt $elements.Count; $i++) {
        $element = $elements[$i]
        if (-not (Test-Type $element 'CommandParameterAst')) {
            throw "Positional argument $($element.Extent.Text) cannot be splatted by name."
        }
        $name = $element.ParameterName
        if ($name -notmatch '^[A-Za-z_]\w*$') { throw "Unsupported parameter name -$name." }
        if ($parameters.Contains($name)) { throw "Parameter -$name is given twice." }

        $next = if ($i + 1 -lt $elements.Count) { $elements[$i + 1] }
        if ($element.Argument) {
            $parameters[$name] = Format-Value $element.Argument
        } elseif ($next -and -not (Test-Type $next 'CommandParameterAst')) {
            if ($KnownSwitches -contains $name) { throw "-$name is a switch, so $($next.Extent.Text) would be positional." }
            $parameters[$name] = Format-Value $next
            $i++
        } else {
            $parameters[$name] = '$true'
        }
    }
    return $parameters
}

function Get-TargetCommand($Ast, [int]$Start, [int]$End) {
    $selected = @($Ast.FindAll({
                param($node)
                $node.Extent.StartOffset -eq $Start -and $node.Extent.EndOffset -eq $End -and
                (Test-Type $node 'AssignmentStatementAst', 'PipelineAst', 'CommandAst')
            }, $true))
    if (-not $selected) { throw 'Select one complete command.' }

    $node = $selected[0]
    while (Test-Type $node 'AssignmentStatementAst') { $node = $node.Right }
    if (Test-Type $node 'CommandAst') { return $node }
    if (-not (Test-Type $node 'PipelineAst')) { throw 'The selection is not a command.' }

    $candidates = @($node.PipelineElements | Where-Object {
            (Test-Type $_ 'CommandAst') -and @($_.CommandElements | Where-Object { Test-Type $_ 'CommandParameterAst' })
        })
    if (-not $candidates) { throw 'The command has no named parameters.' }
    if ($candidates.Count -gt 1) { throw 'The pipeline has several commands with parameters; select just one.' }
    return $candidates[0]
}

function Assert-Splattable($Command, $Tokens, [int]$Start, [int]$End) {
    $name = $Command.GetCommandName()
    if ($Command.InvocationOperator -ne 'Unknown' -or -not $name) { throw 'Only commands invoked by name can be splatted.' }
    # Native programs receive splatted values as -Name:Value.
    if ($name -match '[\\/]|\.(exe|cmd|bat|com)$') { throw "$name looks like a native program." }

    foreach ($redirection in $Command.Redirections) {
        if ($redirection.Extent.StartOffset -lt $End) { throw 'Redirections between arguments are not supported.' }
    }
    foreach ($token in $Tokens) {
        if ($token.Kind -ne 'Comment' -or $token.Extent.StartOffset -lt $Start -or $token.Extent.EndOffset -gt $End) { continue }
        $inside = @($Command.CommandElements | Where-Object {
                $_.Extent.StartOffset -le $token.Extent.StartOffset -and $_.Extent.EndOffset -ge $token.Extent.EndOffset
            })
        if (-not $inside) { throw 'A comment between arguments would be lost.' }
    }

    # Later pipeline commands run per item, but the hashtable is built beforehand.
    $pipeline = $Command.Parent
    if ($pipeline.PipelineElements.IndexOf($Command) -gt 0) {
        $itemVariable = $Command.Find({
                param($node)
                (Test-Type $node 'VariableExpressionAst') -and $node.VariablePath.UserPath -in '_', 'PSItem', 'input'
            }, $false)
        if ($itemVariable) { throw "$($itemVariable.Extent.Text) refers to the pipeline, so it cannot move above it." }
    }

    # The hashtable has to run immediately before the command, in the same place.
    $statement = $pipeline
    while (Test-Type $statement.Parent 'AssignmentStatementAst') { $statement = $statement.Parent }
    if (-not (Test-Type $statement.Parent 'NamedBlockAst', 'StatementBlockAst')) {
        throw 'The command is part of a larger expression or condition.'
    }
    return $statement
}

function Get-VariableName($Ast) {
    $used = @{}
    foreach ($variable in $Ast.FindAll({ param($node) Test-Type $node 'VariableExpressionAst' }, $true)) {
        $used[$variable.VariablePath.UserPath] = $true
    }
    $name = 'Params'
    for ($i = 2; $used.ContainsKey($name); $i++) { $name = "Params$i" }
    return $name
}

function Invoke-Splat([string]$Text, [int]$SelectionStart, [int]$SelectionEnd) {
    $tokens = $errors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseInput($Text, [ref]$tokens, [ref]$errors)

    # Shrink the selection to its code, so trailing comments and blanks stay put.
    $trivia = 'NewLine', 'LineContinuation', 'Comment', 'Semi', 'EndOfInput'
    $code = @($tokens | Where-Object {
            $_.Kind -notin $trivia -and $_.Extent.StartOffset -lt $SelectionEnd -and $_.Extent.EndOffset -gt $SelectionStart
        })
    if (-not $code) { throw 'The selection contains no code.' }
    $start = $code[0].Extent.StartOffset
    $end = $code[-1].Extent.EndOffset
    if ($start -lt $SelectionStart -or $end -gt $SelectionEnd) { throw 'Select one complete command.' }

    foreach ($parseError in $errors) {
        # -le: a missing closing bracket is reported just past the selection.
        if ($parseError.Extent.StartOffset -le $end -and $parseError.Extent.EndOffset -ge $start) {
            throw "Syntax error: $($parseError.Message)"
        }
    }

    $command = Get-TargetCommand $ast $start $end
    $elements = $command.CommandElements
    $commandStart = $elements[0].Extent.StartOffset
    $commandEnd = $elements[$elements.Count - 1].Extent.EndOffset
    $statement = Assert-Splattable $command $tokens $commandStart $commandEnd
    $parameters = Read-Parameters $command
    if (-not $parameters.Count) { throw 'The command has no named parameters.' }

    $statementStart = $statement.Extent.StartOffset
    $lineStart = if ($statementStart) { $Text.LastIndexOf("`n", $statementStart - 1) + 1 } else { 0 }
    $indent = $Text.Substring($lineStart, $statementStart - $lineStart)
    if ($indent.Trim()) { throw 'The command has to start its own line.' }

    $variable = Get-VariableName $ast
    $width = ($parameters.Keys | Measure-Object -Property Length -Maximum).Maximum
    $lines = @("$indent`$$variable = @{")
    foreach ($entry in $parameters.GetEnumerator()) {
        $lines += "$indent    $($entry.Key.PadRight($width)) = $($entry.Value)"
    }
    $lines += "$indent}", ''
    $lines += $Text.Substring($lineStart, $commandStart - $lineStart) + "$($elements[0].Extent.Text) @$variable"
    $replacement = $lines -join "`n"

    $result = $Text.Substring(0, $lineStart) + $replacement + $Text.Substring($commandEnd)
    $newTokens = $newErrors = $null
    [void][System.Management.Automation.Language.Parser]::ParseInput($result, [ref]$newTokens, [ref]$newErrors)
    if ($newErrors.Count -gt $errors.Count) { throw 'The result would not be valid PowerShell.' }

    return @{ ok = $true; start = $lineStart; finish = $commandEnd; text = $replacement }
}

try {
    $reader = New-Object System.IO.StreamReader ([Console]::OpenStandardInput()), ([System.Text.UTF8Encoding]::new($false))
    $header = $reader.ReadLine() -split ' '
    $output = Invoke-Splat $reader.ReadToEnd() ([int]$header[0]) ([int]$header[1])
} catch {
    $output = @{ ok = $false; message = "$_" }
}
$bytes = [System.Text.Encoding]::UTF8.GetBytes((ConvertTo-Json $output -Compress))
$stdout = [Console]::OpenStandardOutput()
$stdout.Write($bytes, 0, $bytes.Length)
