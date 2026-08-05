# JobUp AWS dev deployment

The dev backend runs on ECS Fargate behind an Application Load Balancer. Jenkins
builds the backend image, pushes both an immutable commit tag and the moving
`dev` tag to ECR, and then forces a new ECS deployment. The same CD pipeline
builds a signed Android APK and publishes it from a private S3 bucket through
CloudFront.

## AWS resources

`ecs-fargate.yml` creates:

- ECR repository `jobup-backend`
- private, encrypted, versioned S3 storage for signed Android APKs
- CloudFront distribution with Origin Access Control for public HTTPS downloads
  and a non-caching `api/*` behavior that proxies the backend through HTTPS
- ECS cluster `jobup-dev` and Fargate service `jobup-backend`
- internet-facing ALB and target group
- CloudWatch Logs log group
- task and task-execution IAM roles
- least-privilege Jenkins deploy IAM user (without an access key)
- security-group path ALB -> ECS -> RDS

The stack starts with desired count `0`. The first successful Jenkins CD build
pushes `jobup-backend:dev` and raises the service desired count to `1`.

## Required Jenkins folder credentials

Create the CD job in a restricted folder and pin its SCM branch to `*/dev`.

| Credential ID | Jenkins type |
| --- | --- |
| `jobup-aws-deployer` | Username with password (access key ID / secret access key) |
| `jobup-android-keystore` | Secret file |
| `jobup-android-keystore-password` | Secret text |
| `jobup-android-key-alias` | Secret text |
| `jobup-android-key-password` | Secret text |
| `jobup-kakao-native-app-key` | Secret text |
| `jobup-naver-client-id` | Secret text |
| `jobup-naver-client-secret` | Secret text |
| `jobup-firebase-service-account` | Secret file |
| `jobup-firebase-app-id` | Secret text |

Never place AWS access keys, database passwords, signing passwords, or OAuth
keys in this repository.

## Mobile APK distribution

Firebase App Distribution is no longer used to deliver APK files. Jenkins
publishes every signed build to two private S3 object keys:

- `releases/jobup-<jenkins-build>-<git-commit>.apk` is immutable and retained
  for `MobileApkReleaseRetentionDays` (90 days by default).
- `latest/jobup.apk` is the stable public download target and is never cached by
  CloudFront.

The bucket blocks all public access. CloudFront signs S3 origin requests with
Origin Access Control, redirects viewers to HTTPS, and exposes only `GET` and
`HEAD`. Use the `MobileApkLatestDownloadUrl` stack output as the URL shared with
testers:

```bash
aws cloudformation describe-stacks \
  --stack-name jobup-dev-ecs \
  --query "Stacks[0].Outputs[?OutputKey=='MobileApkLatestDownloadUrl'].OutputValue | [0]" \
  --output text
```

Jenkins sets the Android `versionCode` from `BUILD_NUMBER`. Do not recreate or
reset the CD job below the version code already installed by testers. Keep the
existing Android application ID and signing key so an S3 build can update an
app previously installed from Firebase App Distribution.

### Rollout order

`Jenkinsfile.cd` reads the bucket and CloudFront URL from the CloudFormation
stack; it does not update the stack itself. Apply this template before merging
the matching CD pipeline change to `dev`:

1. Deploy `infra/aws/ecs-fargate.yml` to `jobup-dev-ecs` with the stack's
   existing parameters and `CAPABILITY_NAMED_IAM`.
2. Wait for the stack update and CloudFront distribution deployment to finish.
3. Confirm that the `MobileApkBucketName` and `MobileApkDownloadBaseUrl` outputs
   exist.
4. Merge or run the `dev` CD job with `DISTRIBUTE_MOBILE=true`.

Merging first causes the mobile publish stage to fail because the required
stack outputs and S3 permissions do not exist yet. If that happens, rerun the
CD job after the stack update completes.

After a successful run, verify the public response and metadata:

```bash
APK_URL="$(aws cloudformation describe-stacks \
  --stack-name jobup-dev-ecs \
  --query "Stacks[0].Outputs[?OutputKey=='MobileApkLatestDownloadUrl'].OutputValue | [0]" \
  --output text)"
curl -I "$APK_URL"
```

The response must be `200` with
`Content-Type: application/vnd.android.package-archive`. A direct S3 object URL
must remain inaccessible.

## Local GPU AI worker

AI infrastructure is intentionally isolated in the `jobup-dev-ai` stack so an
AI rollout cannot create or replace unrelated ECS or mobile resources.
`ai-local-worker.yml` creates a private one-day S3 input bucket, SQS job/result
queues with dead-letter queues, the AI worker ECR repository, and narrowly
scoped policies for the backend, Jenkins, and the local worker.

Deploy it before enabling the backend queue path:

```bash
aws cloudformation deploy \
  --region ap-northeast-2 \
  --stack-name jobup-dev-ai \
  --template-file infra/aws/ai-local-worker.yml \
  --capabilities CAPABILITY_NAMED_IAM
```

The backend stack parameters `AiArtifactBucketName`, `AiJobQueueUrl`, and
`AiResultQueueUrl` must be populated from the AI stack outputs. Keep
`AiQueueEnabled=false` until the local worker is running and consuming the job
queue. The local PC requires no inbound firewall or router port; it uses only
outbound HTTPS to AWS.

Create an access key only for the `AiWorkerUserName` output and store it in a
local AWS CLI profile named `jobup-ai-worker`. Never use an account root key or
commit the generated key. See `AI/README_DEPLOY.md` for the Docker startup
procedure.

## Conversational AI sidecar

The conversational FastAPI runtime is separate from the CUDA worker. Jenkins
builds `AI/Dockerfile.agent` as a small CPU image and publishes it to the
existing AI ECR repository with `agent-<commit>` and `agent-dev` tags. The
backend ECS task runs that image as the `jobup-ai-agent` sidecar, so Spring can
keep using `http://localhost:8000` without exposing the internal AI API through
the public load balancer.

Before updating the backend stack, create two single-value Secrets Manager
secrets and pass their ARNs as `AiGmsApiKeySecretArn` and
`AiInternalApiKeySecretArn`. The latter is injected into both Spring and the
FastAPI sidecar. Never place either value in CloudFormation parameters,
Jenkins logs, Docker build arguments, or source control.

OCR and STT continue to use the S3/SQS local GPU worker described above. The
CPU sidecar handles only `/api/internal/agent/start` and
`/api/internal/agent/messages`.

## Notification runtime

The notification backend uses one additional Secrets Manager secret whose
entire value is the Firebase Admin service-account JSON. Pass that secret ARN
as `FirebaseServiceAccountSecretArn` when updating the CloudFormation stack.
When the parameter is empty, FCM stays disabled while notification history and
SSE continue to work.

The template configures an ALB idle timeout of 120 seconds and the backend sends
an SSE heartbeat every 25 seconds. Do not log the service-account JSON or FCM
device tokens.

S3 replaces only Firebase App Distribution. Firebase Cloud Messaging remains
enabled for push notifications. The CD pipeline therefore keeps using
`jobup-firebase-service-account` and `jobup-firebase-app-id` to generate Android
`google-services.json` inside the Jenkins workspace before the release APK is
built. The generated file and the Firebase Admin key are never committed.

Runtime notification endpoints:

- `POST /api/device-tokens`, `DELETE /api/device-tokens`
- `GET /api/notifications`
- `PATCH /api/notifications/{notificationId}/read`
- `PATCH /api/notifications/read-all`
- `GET /api/notifications/stream` (`Authorization: Bearer`, SSE)

Release builds enable notification delivery by default. A local debug build can
connect to the real notification APIs with
`--dart-define=ENABLE_NOTIFICATIONS=true`.

The mobile release receives `BackendBaseUrl` from the stack. That output uses
the CloudFront HTTPS domain; `api/*` requests forward all viewer headers except
`Host`, all cookies, and all query strings to the ALB with caching disabled.
This includes the `Authorization` header and preserves the SSE stream while the
25-second heartbeat keeps the origin response active.
