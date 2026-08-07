param(
    [string]$StackName = "jobup-dev-ai",
    [string]$AwsProfile = "jobup-ai-worker",
    [string]$ImageTag = "dev",
    [switch]$UseLocalImage
)

$ErrorActionPreference = "Stop"
$region = "ap-northeast-2"
Set-Location $PSScriptRoot

$identityArn = aws sts get-caller-identity --profile $AwsProfile --query Arn --output text
if ($LASTEXITCODE -ne 0) {
    throw "AWS profile '$AwsProfile' is not configured. Configure the least-privilege AI worker profile first."
}
if ($identityArn -match ":root$") {
    throw "Refusing to run the worker with an AWS root credential. Use the jobup-ai-worker profile."
}

function Get-StackOutput([string]$outputKey) {
    $value = aws cloudformation describe-stacks `
        --profile $AwsProfile `
        --region $region `
        --stack-name $StackName `
        --query "Stacks[0].Outputs[?OutputKey=='$outputKey'].OutputValue | [0]" `
        --output text
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($value) -or $value -eq "None") {
        throw "CloudFormation output '$outputKey' is missing."
    }
    return $value.Trim()
}

$env:AI_ARTIFACT_BUCKET = Get-StackOutput "AiArtifactBucketName"
$env:AI_JOB_QUEUE_URL = Get-StackOutput "AiJobQueueUrl"
$env:AI_RESULT_QUEUE_URL = Get-StackOutput "AiResultQueueUrl"
$env:AWS_PROFILE = $AwsProfile
$env:AWS_REGION = $region

# Expose only the dedicated worker profile to Docker. Mounting the user's full
# ~/.aws directory could also expose unrelated or root credentials.
$workerAwsDirectory = Join-Path $PSScriptRoot ".aws-worker"
New-Item -ItemType Directory -Path $workerAwsDirectory -Force | Out-Null
$workerAccessKey = aws configure get aws_access_key_id --profile $AwsProfile
$workerSecretKey = aws configure get aws_secret_access_key --profile $AwsProfile
if ([string]::IsNullOrWhiteSpace($workerAccessKey) -or [string]::IsNullOrWhiteSpace($workerSecretKey)) {
    throw "The '$AwsProfile' profile does not contain a complete static worker credential."
}
$credentialsText = "[$AwsProfile]`naws_access_key_id=$workerAccessKey`naws_secret_access_key=$workerSecretKey`n"
$configText = "[profile $AwsProfile]`nregion=$region`n"
Set-Content -LiteralPath (Join-Path $workerAwsDirectory "credentials") -Value $credentialsText -Encoding ascii
Set-Content -LiteralPath (Join-Path $workerAwsDirectory "config") -Value $configText -Encoding ascii
$workerAccessKey = $null
$workerSecretKey = $null
$credentialsText = $null
$env:AI_AWS_DIR = $workerAwsDirectory

if ($UseLocalImage) {
    $env:AI_IMAGE_URI = "jobup-ai:local"
} else {
    $repositoryUri = Get-StackOutput "AiWorkerEcrRepositoryUri"
    $env:AI_IMAGE_URI = "${repositoryUri}:$ImageTag"
    $registry = $repositoryUri.Split('/')[0]
    aws ecr get-login-password --profile $AwsProfile --region $region |
        docker login --username AWS --password-stdin $registry
    if ($LASTEXITCODE -ne 0) {
        throw "ECR login failed."
    }

    docker compose --profile worker pull worker
    if ($LASTEXITCODE -ne 0) {
        throw "AI worker image pull failed."
    }
}
docker compose --profile worker up -d --no-build worker
if ($LASTEXITCODE -ne 0) {
    throw "AI worker startup failed."
}

docker compose --profile worker ps worker
