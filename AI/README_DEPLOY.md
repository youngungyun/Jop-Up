# JobUp local GPU AI deployment

The production backend does not call this PC through an inbound port. It uploads an OCR/STT input to a private S3 bucket and publishes a job to SQS. The worker polls AWS over outbound HTTPS, processes the file on the local NVIDIA GPU, and publishes the result to the result queue.

## Local API check

1. Install Docker Desktop with WSL2 GPU support and update the NVIDIA driver.
2. Copy `.env.example` to `.env` and fill only values that are needed.
3. Run `docker compose up -d --build api`.
4. Check `http://127.0.0.1:8000/docs`.

The first OCR/STT request downloads model files into named Docker volumes and can take several minutes.

## Production worker

1. Apply `infra/aws/ai-local-worker.yml` as the `jobup-dev-ai` stack. This is separate from the existing backend/mobile stack.
2. Configure a least-privilege AWS CLI profile named `jobup-ai-worker`. Never use an AWS root access key. The deploy script copies only this profile into the ignored `.aws-worker` directory mounted by Docker; the rest of `~/.aws` is not exposed.
3. Put the output values in `.env`.
4. Run `./deploy-worker.ps1`. It reads the S3/SQS/ECR values from the CloudFormation stack and starts the immutable worker image.
   During development, use `./deploy-worker.ps1 -UseLocalImage` after `docker compose build api`.
5. After the worker is healthy, deploy the backend with `AiQueueEnabled=true`.

Useful checks:

```powershell
docker compose ps
docker compose logs -f worker
nvidia-smi
```

The worker requires only outbound HTTPS (TCP 443). Do not expose port 8000 on the router or Windows firewall.
