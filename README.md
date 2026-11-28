# Lavanderia AquaClean — Gestão de Clientes, Notas WhatsApp & Dashboard

Sistema completo e protegido por autenticação JWT para gestão de lavanderia composto por:

1. **API REST (`backend/`)** em **Python + FastAPI + SQLAlchemy 2.0 + Argon2id + PyJWT** (SQLite local / PostgreSQL em produção).
2. **Aplicativo Android & Web (`lavanderia_app/`)** em **Flutter** com layout responsivo adaptativo (Bottom Navigation no Android e Navigation Rail na Web/Desktop) e identidade visual extraída diretamente de `logo.png` (`#00878D` teal petróleo, `#C8FDFF` ciano gelo, `#40ADB2` aqua).

---

## Segurança e Autenticação (Pronto para Servidor)

- **Proteção total de rotas**: todos os endpoints de negócio (`/api/v1/customers`, `/api/v1/garments`, `/api/v1/orders`, `/api/v1/dashboard`, `/api/v1/auth/me`, `/api/v1/auth/users`) exigem token JWT `Authorization: Bearer <access_token>`.
- **Hash Argon2id + JWT HS256**: senhas armazenadas com `argon2-cffi` e sessões emitidas com `access_token` + `refresh_token` com renovação automática silenciosa no app.
- **Proteção contra força bruta**: bloqueio temporário (`HTTP 429`) após tentativas inválidas consecutivas no login.
- **Primeiro Acesso Seguro**:
  - Se nenhum usuário existir no banco (e `INITIAL_ADMIN_USERNAME`/`INITIAL_ADMIN_PASSWORD` não forem informados no ambiente), a tela inicial do app/web abre no modo **Criar Conta Administradora** (`POST /api/v1/auth/setup`).
  - Assim que o primeiro administrador é criado, o endpoint de setup inicial é bloqueado permanentemente (`HTTP 403`).
- **Controle de Equipe (RBAC)**: administradores podem criar contas de `Operador / Atendente` ou `Administrador`, ativar/desativar acessos e excluir usuários na aba **Conta / Segurança**.

---

## Estrutura do Projeto

```text
lavanderia/
├── logo.png                    # Logotipo oficial usado como base da identidade visual e ícones
├── docker-compose.yml          # Orquestração PostgreSQL + FastAPI + Flutter Web (Nginx)
├── scripts/run_local.sh        # Inicialização rápida local (API + Web)
├── README.md
├── backend/                    # API Python FastAPI
│   ├── Dockerfile
│   ├── pyproject.toml
│   ├── requirements.txt
│   ├── .env.example
│   ├── app/
│   │   ├── main.py             # Lifespan, CORS, docs configurável, seed seguro
│   │   ├── core/               # Config, SQLAlchemy, Argon2id/JWT/RateLimit, exceções
│   │   ├── models/             # User, Customer, GarmentType, Order, OrderItem, AppMetadata
│   │   ├── schemas/            # Validação Pydantic v2
│   │   ├── repositories/       # Acesso ao banco de dados
│   │   ├── services/           # AuthService, CustomerService, GarmentService, OrderService, DashboardService
│   │   └── api/v1/             # Endpoints REST (/auth, /customers, /garments, /orders, /dashboard, /health)
│   └── tests/                  # Testes automatizados com pytest
└── lavanderia_app/             # App Flutter (Android + Web)
    ├── assets/images/logo.png
    ├── lib/
    │   ├── core/               # Tema AquaClean, formatadores BRL/WhatsApp, ícones de peças
    │   ├── models/             # Modelos tipados (Auth, Customer, Garment, Order, Dashboard)
    │   ├── services/           # ApiClient (Bearer + auto-refresh), SettingsStorage, WhatsappService
    │   ├── state/              # Providers (Auth, Settings, Customers, Garments, Orders, Dashboard)
    │   ├── widgets/            # BrandLogo, ApiUrlDialog, KpiCard, RevenueChart, diálogos CRUD
    │   └── screens/            # Login/Setup, Dashboard, Clientes, Peças, Nova Nota -> WhatsApp, Conta/API
    └── test/                   # Testes unitários e de widget
```

---

## Como Subir em Servidor (Produção com Docker Compose)

1. Gere uma `SECRET_KEY` forte para assinatura dos tokens JWT:
   ```bash
   python3 -c "import secrets; print(secrets.token_urlsafe(48))"
   ```
2. Crie um arquivo `.env` na raiz (ao lado de `docker-compose.yml`) definindo suas credenciais e CORS:
   ```env
   POSTGRES_USER=lavanderia
   POSTGRES_PASSWORD=TROQUE_ESTA_SENHA_FORTE
   POSTGRES_DB=lavanderia
   SECRET_KEY=COLE_A_CHAVE_GERADA_AQUI
   CORS_ORIGINS=["https://seudominio.com"]
   ENABLE_DOCS=false
   ```
   *(Opcional: adicione `INITIAL_ADMIN_USERNAME` e `INITIAL_ADMIN_PASSWORD` ou crie o administrador pela tela inicial do app Web/Android no primeiro acesso).*
3. Suba os containers (o build multi-stage compila automaticamente a versão Web dentro do Docker):
   ```bash
   docker compose up -d --build
   ```
   > O container `web` (Nginx na porta `8080`) já faz proxy de `/api/` e `/health` na mesma origem, evitando bloqueios de CORS no navegador.
4. Recomenda-se colocar um proxy reverso TLS/HTTPS (Caddy, Nginx ou Traefik) na frente da porta `8080` (e da porta `8000`, caso o app Android acesse diretamente).

---

## Como Executar Localmente e Compilar

### 1. API FastAPI (`backend/`)

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

- Testes da API:
  ```bash
  .venv/bin/pytest -v
  ```

### 2. App Flutter (Android & Web) (`lavanderia_app/`)

```bash
cd lavanderia_app
flutter pub get
flutter analyze
flutter test
```

- **Gerar APK Android (release)**:
  ```bash
  flutter build apk --release
  ```
- **Compilar versão Web (release)**:
  ```bash
  flutter build web --release
  ```
- **Rodar stack local completa (API + Web)**:
  ```bash
  ./scripts/run_local.sh
  ```
  - Web App: `http://localhost:8080`
  - API & Swagger: `http://localhost:8000/docs`
