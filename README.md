# Trabalho AABD - Sistema Airbnb com NoSQL

Trabalho da disciplina de Arquitetura Avançada de Banco de Dados (AABD) modelando um sistema tipo Airbnb usando bancos de dados NoSQL.

## 🎯 Objetivo

Modelar e implementar um banco de dados para sistema Airbnb usando:

- **Neo4j** (banco de grafos baseado em Cypher)
- **MongoDB** (banco de documentos)

## 📁 Estrutura do Projeto

```
Trabalho_BancoDeDados/
├── data/
│   ├── neo4j/
│   │   └── seed.cypher          # Dados para Neo4j
│   └── mongoDB/
│       ├── users.json           # Dados de usuários
│       ├── listings.json        # Dados de anúncios
│       ├── bookings.json        # Dados de reservas
│       └── promotions.json      # Dados de promoções
├── scripts/
│   ├── load-data.ps1            # Script para carregar dados
│   └── generate-dumps.ps1       # Script para gerar backups
├── docker-compose.yml           # Configuração dos containers
├── DOCKER_GUIDE.md              # Guia completo de uso do Docker
└── relatório.md                 # Relatório do trabalho
```

## 🚀 Início Rápido

### 1. Subir os bancos de dados

```powershell
docker-compose up -d
```

### 2. Carregar os dados

```powershell
.\scripts\load-data.ps1
```

### 3. Acessar os bancos

- **Neo4j**: http://localhost:7474 (user: `neo4j`, senha: `password`)
- **MongoDB**: `mongodb://root:password@localhost:27017/`

## 📚 Documentação

- [DOCKER_GUIDE.md](DOCKER_GUIDE.md) - Guia completo de instalação e uso
- [relatório.md](relatório.md) - Relatório do trabalho com modelagem e consultas

## 🛠️ Comandos Úteis

```powershell
# Iniciar os bancos
docker-compose up -d

# Ver status
docker-compose ps

# Parar os bancos
docker-compose stop

# Carregar dados
.\scripts\load-data.ps1

# Gerar dumps (backups)
.\scripts\generate-dumps.ps1

# Ver logs
docker-compose logs -f
```

## 👥 Grupo

- Augusto De Filippo Cavalini
- Luiz Gustavo Ferreira Nazareth

## 📝 Tema

**Airbnb** - Sistema de aluguel de hospedagens
