# JobUp AWS dev deployment

The dev backend runs on ECS Fargate behind an Application Load Balancer. Jenkins
builds the backend image, pushes both an immutable commit tag and the moving
`dev` tag to ECR, and then forces a new ECS deployment.

## AWS resources

`ecs-fargate.yml` creates:

- ECR repository `jobup-backend`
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
| `jobup-firebase-groups` | Secret text |

Never place AWS access keys, database passwords, signing passwords, or OAuth
keys in this repository.

## Notification runtime

The notification backend uses one additional Secrets Manager secret whose
entire value is the Firebase Admin service-account JSON. Pass that secret ARN
as `FirebaseServiceAccountSecretArn` when updating the CloudFormation stack.
When the parameter is empty, FCM stays disabled while notification history and
SSE continue to work.

The template configures an ALB idle timeout of 120 seconds and the backend sends
an SSE heartbeat every 25 seconds. Do not log the service-account JSON or FCM
device tokens.

The CD pipeline uses the existing `jobup-firebase-service-account` and
`jobup-firebase-app-id` credentials to generate Android `google-services.json`
inside the Jenkins workspace before the release APK is built. The generated
file and the Firebase Admin key are never committed.

Runtime notification endpoints:

- `POST /api/device-tokens`, `DELETE /api/device-tokens`
- `GET /api/notifications`
- `PATCH /api/notifications/{notificationId}/read`
- `PATCH /api/notifications/read-all`
- `GET /api/notifications/stream` (`Authorization: Bearer`, SSE)

Release builds enable notification delivery by default. A local debug build can
connect to the real notification APIs with
`--dart-define=ENABLE_NOTIFICATIONS=true`.
