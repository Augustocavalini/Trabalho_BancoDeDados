# Guia de Instalação e Uso com Docker

## 📋 Pré-requisitos

- Docker Desktop instalado e rodando
- Verificar se está rodando: abra o Docker Desktop ou execute `docker --version` no terminal

## 🚀 Passo 1: Subir os bancos de dados

Abra o terminal no diretório do projeto e execute:

```powershell
docker-compose up -d
```

**O que esse comando faz:**

- `docker-compose`: ferramenta que gerencia múltiplos containers
- `up`: inicia os containers definidos no arquivo `docker-compose.yml`
- `-d`: roda em modo "detached" (em segundo plano, você não fica preso ao terminal)

**O que vai acontecer:**

1. Docker vai baixar as imagens do Neo4j e MongoDB (pode demorar na primeira vez)
2. Vai criar 2 containers: `airbnb-neo4j` e `airbnb-mongodb`
3. Vai iniciar os bancos de dados

## 🔍 Passo 2: Verificar se está rodando

```powershell
docker-compose ps
```

**O que você deve ver:**

- Dois containers com status "Up"
- Portas: 7474, 7687 (Neo4j) e 27017 (MongoDB)

## 🌐 Passo 3: Acessar as interfaces

### Neo4j (Banco de Grafos)

1. Abra o navegador em: http://localhost:7474
2. Faça login:
   - **Usuário**: `neo4j`
   - **Senha**: `password`
   - **Connect URL**: `neo4j://localhost:7687` (já vem preenchido)

### MongoDB (Banco de Documentos)

MongoDB não tem interface web nativa. Você pode:

**Opção 1: Linha de comando (mongosh)**

```powershell
docker exec -it airbnb-mongodb mongosh -u root -p password
```

**Opção 2: MongoDB Compass (recomendado)**

- Baixe: https://www.mongodb.com/try/download/compass
- String de conexão: `mongodb://root:password@localhost:27017/`

## 📊 Passo 4: Carregar dados

### Neo4j

1. Acesse http://localhost:7474
2. Copie o conteúdo do arquivo `data/neo4j/seed.cypher`
3. Cole no terminal do Neo4j Browser (parte superior)
4. Pressione o botão de "play" ou Ctrl+Enter

**Alternativa via linha de comando:**

```powershell
docker exec -it airbnb-neo4j cypher-shell -u neo4j -p password -f /import/seed.cypher
```

### MongoDB

**Método 1: Importar via linha de comando**

```powershell
# Importar usuários
docker exec -i airbnb-mongodb mongoimport --username root --password password --authenticationDatabase admin --db airbnb --collection users --file /docker-entrypoint-initdb.d/users.json --jsonArray

# Importar anúncios
docker exec -i airbnb-mongodb mongoimport --username root --password password --authenticationDatabase admin --db airbnb --collection listings --file /docker-entrypoint-initdb.d/listings.json --jsonArray

# Importar reservas
docker exec -i airbnb-mongodb mongoimport --username root --password password --authenticationDatabase admin --db airbnb --collection bookings --file /docker-entrypoint-initdb.d/bookings.json --jsonArray

# Importar promoções
docker exec -i airbnb-mongodb mongoimport --username root --password password --authenticationDatabase admin --db airbnb --collection promotions --file /docker-entrypoint-initdb.d/promotions.json --jsonArray
```

**Método 2: Via MongoDB Compass**

1. Conecte no Compass
2. Crie database `airbnb`
3. Para cada collection (users, listings, bookings, promotions):
   - Clique em "Add Data" → "Import JSON/CSV"
   - Selecione o arquivo correspondente em `data/mongoDB/`

## 📝 Passo 5: Executar consultas

### Neo4j

- Use a interface web http://localhost:7474
- Cole as consultas Cypher e execute

### MongoDB

- Use MongoDB Compass ou mongosh
- Execute as consultas no terminal ou na aba "Queries"

## 🛑 Parar os containers

```powershell
docker-compose stop
```

**O que faz:** para os containers mas mantém os dados salvos

## ▶️ Reiniciar os containers

```powershell
docker-compose start
```

**O que faz:** reinicia containers que foram parados

## 🗑️ Remover tudo (cuidado!)

```powershell
docker-compose down
```

**O que faz:** para e remove os containers (mas mantém os volumes com dados)

**Para remover TUDO incluindo dados:**

```powershell
docker-compose down -v
```

## 📦 Gerar dumps (backup dos bancos)

### Neo4j

```powershell
# Dump completo
docker exec airbnb-neo4j neo4j-admin dump --to=/import/neo4j-dump.dump

# O arquivo vai aparecer em: data/neo4j/neo4j-dump.dump
```

### MongoDB

```powershell
# Dump da database airbnb
docker exec airbnb-mongodb mongodump --username root --password password --authenticationDatabase admin --db airbnb --out /docker-entrypoint-initdb.d/dump

# Os arquivos vão aparecer em: data/mongoDB/dump/
```

## 🆘 Comandos úteis de Docker

```powershell
# Ver containers rodando
docker ps

# Ver logs de um container
docker logs airbnb-neo4j
docker logs airbnb-mongodb

# Entrar no terminal de um container
docker exec -it airbnb-neo4j bash
docker exec -it airbnb-mongodb bash

# Ver uso de recursos
docker stats

# Limpar tudo que não está sendo usado
docker system prune
```

## ❓ Troubleshooting

### Porta já está em uso

Se aparecer erro tipo "port already allocated":

```powershell
# Descobrir o que está usando a porta
netstat -ano | findstr :7474
netstat -ano | findstr :27017

# Parar o processo ou alterar a porta no docker-compose.yml
```

### Container não inicia

```powershell
# Ver logs detalhados
docker-compose logs neo4j
docker-compose logs mongodb
```

### Resetar tudo

```powershell
docker-compose down -v
docker-compose up -d
```
