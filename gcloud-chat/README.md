# Gemma Cloud Chat

Um app de chat standalone que usa o **Gemma** (modelo open source do Google)
hospedado no **Vertex AI Model Garden**, com backend e frontend rodando no
**Cloud Run**. Independente do site da Green Smile — vive em `gcloud-chat/`.

```
gcloud-chat/
  backend/    Express API que fala com o endpoint Vertex AI (Gemma)
  frontend/   Chat UI estático (HTML/CSS/JS) servido por nginx
  infra/
    terraform/  Cloud Run, Artifact Registry, IAM
    scripts/    Deploy do modelo no Model Garden, build/push das imagens, cleanup
```

## Arquitetura

```
Browser --> Cloud Run (frontend, nginx) --> Cloud Run (backend, Express)
                                                   |
                                                   v
                                    Vertex AI Endpoint (Gemma via Model Garden)
```

O backend nunca expõe credenciais ao browser: ele usa a Service Account do
Cloud Run (Application Default Credentials) para chamar o endpoint Vertex AI.

## Pré-requisitos

- Projeto no Google Cloud com **billing ativo**
- `gcloud` CLI autenticado (`gcloud auth login`) e `gcloud auth application-default login`
- `terraform` >= 1.5
- `docker`
- Cota de GPU (ex.: NVIDIA L4) habilitada na região escolhida — o deploy do
  Gemma via Model Garden precisa de um acelerador

## Passo a passo

### 1. Deploy do Gemma no Vertex AI Model Garden

```bash
export PROJECT_ID=seu-projeto
export REGION=us-central1
./infra/scripts/deploy_model_garden.sh
```

Isso cria um endpoint Vertex AI com GPU rodando um Gemma (padrão:
`gemma-3-4b-it`). **Isso gera custo contínuo enquanto o endpoint existir** —
veja a seção Custos abaixo. Ao final, pegue o `ENDPOINT_ID`:

```bash
gcloud ai endpoints list --region=$REGION --filter="displayName=gemma-chat-endpoint"
```

### 2. Provisionar a infra base (Cloud Run + Artifact Registry)

```bash
cd infra/terraform
cp terraform.tfvars.example terraform.tfvars  # edite project_id, region, vertex_endpoint_id
terraform init
terraform apply
```

Na primeira aplicação, `backend_image`/`frontend_image` usam uma imagem
placeholder só para os serviços Cloud Run poderem ser criados — você vai
substituí-las no próximo passo.

### 3. Build e push das imagens reais

```bash
cd ../..  # volta para gcloud-chat/
export PROJECT_ID=seu-projeto
export REGION=us-central1
./infra/scripts/build_and_push.sh
```

Copie os valores impressos (`backend_image`, `frontend_image`) para
`infra/terraform/terraform.tfvars` e rode `terraform apply` de novo.

### 4. Testar

```bash
terraform output frontend_url
```

Abra a URL no navegador e converse com o Gemma.

## Rodando localmente (sem Cloud Run)

```bash
# backend
cd backend
cp .env.example .env   # preencha PROJECT_ID / ENDPOINT_ID
npm install
npm start               # usa suas credenciais via `gcloud auth application-default login`

# frontend (em outro terminal)
cd frontend/public
BACKEND_URL=http://localhost:8080 python3 -m http.server 5173
```

## Custos e limpeza

O endpoint Vertex AI com GPU é o item mais caro e cobra por hora enquanto
estiver deployado, mesmo sem tráfego. Para desligar tudo:

```bash
export PROJECT_ID=seu-projeto
export REGION=us-central1
export ENDPOINT_ID=...   # do passo 1
./infra/scripts/cleanup.sh   # remove o modelo/endpoint do Vertex AI

cd infra/terraform
terraform destroy            # remove Cloud Run + Artifact Registry
```

## Notas

- O formato de request/response em `backend/server.js` assume o container
  de serving padrão (vLLM, formato `chatCompletions`) usado pelo Model
  Garden para Gemma. Se o deploy usar outro container, ajuste
  `callGemmaEndpoint()` conforme o exemplo de request mostrado no Console
  após o deploy.
- Histórico de conversa fica em memória no processo do backend (por
  `sessionId`). Para produção com múltiplas instâncias, troque por
  Firestore/Memorystore.
- `allow_unauthenticated = true` deixa os dois serviços Cloud Run públicos
  (bom para testar). Para expor isso de verdade, coloque atrás de IAP ou
  autenticação própria.
