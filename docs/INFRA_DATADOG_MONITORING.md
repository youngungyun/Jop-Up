# Datadog monitoring

JobUp dev 환경은 Datadog AP1(`ap1.datadoghq.com`)을 사용한다.

## 수집 경로

- AWS Integration: ALB, ECS, RDS 및 CloudWatch 메트릭
- Datadog Agent sidecar: Fargate Task·컨테이너 메트릭과 APM trace 수집
- Datadog Java Agent: Spring Boot 자동 계측 및 runtime metric 수집
- CloudWatch Logs subscription: `/ecs/jobup-dev-backend` 로그를 Datadog Forwarder로 전달
- Spring Boot Logstash JSON: MDC의 `dd.trace_id`·`dd.span_id`를 포함해 로그와 trace를 연결

Fargate Task는 백엔드 컨테이너와 Agent의 메모리 경합을 막기 위해 `0.5 vCPU / 2GB`로 구성한다. 백엔드는 최대 1.5GB, Agent는 최대 512MB를 사용한다.

## CloudFormation 파라미터

`infra/aws/ecs-fargate.yml` 배포 시 기존 파라미터와 함께 다음 값을 전달한다.

- `DatadogApiKeySecretArn`: Datadog API Key를 보관하는 Secrets Manager ARN
- `DatadogForwarderArn`: Datadog Forwarder Lambda ARN
- `DatadogAgentImage`: 검증한 Datadog Agent 이미지 태그
- `DatadogSite`: `ap1.datadoghq.com`
- `EnvironmentName`: `dev`
- `DesiredCount`: 스택 갱신 시 기존 값 사용을 선택하지 말고 반드시 `1`을 명시

API Key 값은 저장소, Jenkins 로그, Task Definition 환경변수 평문에 기록하지 않는다. `DatadogApiKeySecretArn`이 가리키는 SecretString에는 JSON 객체가 아닌 Datadog API Key 값만 저장한다.

## 배포 전 확인

1. `/ecs/jobup-dev-backend`에 기존 subscription filter가 없는지 확인한다. 이미 Datadog Forwarder 구독이 있으면 중복 생성하지 않는다.
2. `/ecs/jobup-dev-datadog-agent` 로그 그룹이 CloudFormation 외부에서 미리 생성되지 않았는지 확인한다.
3. Datadog API Key secret이 기본 Secrets Manager KMS 키를 사용하는지 확인한다. 고객 관리형 KMS 키라면 Task Execution Role에 `kms:Decrypt` 권한을 추가한다.

## 배포 순서

1. 변경 코드를 검증하고 커밋한다.
2. CloudFormation change set을 만들 때 `DesiredCount=1`을 명시하고, ECS Service가 0개로 축소되지 않는지 검토한다.
3. change set을 적용해 Datadog Agent sidecar가 포함된 Task Definition으로 ECS 서비스를 안정화한다. 이때 기존 백엔드 이미지는 Java Agent가 없어도 정상 기동한다.
4. `dev` 브랜치를 푸시해 Jenkins가 Java Agent 포함 이미지를 빌드·배포하게 한다.
5. 대상 그룹과 Datadog Metrics·Logs·APM을 확인한다.

## 서비스 태그

- `env:dev`
- `service:jobup-backend`
- `version:<Git commit SHA>`
- `project:jobup`
- `team:jobup`

Jenkins는 Docker 빌드 시 `DD_VERSION`에 Git commit SHA를 전달한다.

## 검증

1. `DatadogIntegration`과 `jobup-dev-ecs` Stack이 `CREATE_COMPLETE` 또는 `UPDATE_COMPLETE`인지 확인한다.
2. ECS `jobup-backend` 서비스가 안정 상태이고 Task에 `jobup-backend`, `datadog-agent` 컨테이너가 모두 `RUNNING`인지 확인한다.
3. 대상 그룹 상태가 `healthy`인지 확인한다.
4. Datadog Infrastructure에서 `ecs_service_name:jobup-backend`가 조회되는지 확인한다.
5. Log Explorer에서 `service:jobup-backend env:dev` 로그가 조회되는지 확인한다.
6. APM Services에서 `jobup-backend` trace가 조회되는지 확인한다.

## 키 교체

Datadog API Key를 교체할 때는 새 키로 AWS Secrets Manager 값을 먼저 갱신한 뒤 ECS 서비스를 재배포한다. 새 Agent와 Forwarder의 데이터 수신을 확인한 다음 이전 키를 Datadog에서 폐기한다.

## 롤백

- ECS 배포 실패 시 Deployment Circuit Breaker가 이전 Task Definition으로 롤백한다.
- 수동 롤백이 필요하면 서비스가 사용하던 이전 `jobup-dev-backend` Task Definition revision을 다시 지정한다.
- 로그 전송만 중지하려면 `/ecs/jobup-dev-backend`의 `datadog-jobup-dev-backend` subscription filter를 제거한다.
