# Dados de exemplo — Airbnb (AABD)

Este diretório contém arquivos prontos para carregar os dados de exemplo nos SGBDs.

## Neo4j

- Arquivo: `neo4j/seed.cypher`
- Importação (Neo4j Browser):
  ```cypher
  :source /caminho/para/seed.cypher
  ```
- Importação (cypher-shell):
  ```bash
  cypher-shell -u neo4j -p <senha> -f data/neo4j/seed.cypher
  ```

## MongoDB

Arquivos em formato **JSON Lines** (um documento por linha):

- `mongodb/users.json`
- `mongodb/listings.json`
- `mongodb/bookings.json`
- `mongodb/promotions.json`

Importação:

```bash
mongoimport --db airbnb --collection users --file data/mongodb/users.json
mongoimport --db airbnb --collection listings --file data/mongodb/listings.json
mongoimport --db airbnb --collection bookings --file data/mongodb/bookings.json
mongoimport --db airbnb --collection promotions --file data/mongodb/promotions.json
```

Para buscas geoespaciais, crie o índice 2dsphere:

```javascript
db.listings.createIndex({ 'localizacao.geo': '2dsphere' });
```
