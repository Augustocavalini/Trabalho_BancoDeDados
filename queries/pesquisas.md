# Pesquisas Analíticas (MongoDB & Neo4j)

Este documento reúne um conjunto de consultas analíticas abrangentes, incluindo as que você solicitou. Total: 24 (12 MongoDB + 12 Neo4j).

Como executar rapidamente:

- Neo4j (no container):
  ```bash
  docker exec -it airbnb-neo4j cypher-shell -u neo4j -p password
  ```
- MongoDB (no container):
  ```bash
  docker exec -it airbnb-mongodb mongosh --username root --password password --authenticationDatabase admin
  ```

---

## MongoDB (12 consultas)

1. Correlação: Amenidades x Preço

```javascript
db.listings.aggregate([
  { $addFields: { qtdAmenidades: { $size: "$amenidades" } } },
  {
    $group: {
      _id: "$qtdAmenidades",
      qtdListagens: { $sum: 1 },
      precoMedio: { $avg: "$preco_noite" },
      precoMin: { $min: "$preco_noite" },
      precoMax: { $max: "$preco_noite" },
    },
  },
  { $sort: { _id: 1 } },
]);
```

2. Análise por bairro (preço e amenidades)

```javascript
db.listings.aggregate([
  {
    $group: {
      _id: "$localizacao.bairro",
      qtdListagens: { $sum: 1 },
      precoMedio: { $avg: "$preco_noite" },
      precoMin: { $min: "$preco_noite" },
      precoMax: { $max: "$preco_noite" },
      mediaAmenidades: { $avg: { $size: "$amenidades" } },
    },
  },
  { $sort: { precoMedio: -1 } },
]);
```

3. Combinações raras de amenidades

```javascript
db.listings.aggregate([
  {
    $addFields: {
      amenidadesOrdenadas: { $sortArray: { input: "$amenidades", sortBy: 1 } },
    },
  },
  {
    $group: {
      _id: "$amenidadesOrdenadas",
      qtdListagens: { $sum: 1 },
      hosts: { $addToSet: "$hostId" },
      titulos: { $push: "$titulo" },
    },
  },
  { $match: { qtdListagens: { $lt: 2 } } },
  { $sort: { qtdListagens: 1 } },
]);
```

4. Número de amenities por host (por tipo de amenidade)

```javascript
db.listings.aggregate([
  { $unwind: "$amenidades" },
  {
    $group: {
      _id: { hostId: "$hostId", amenidade: "$amenidades" },
      qtd: { $sum: 1 },
    },
  },
  {
    $group: {
      _id: "$_id.hostId",
      amenitiesCount: { $push: { amenidade: "$_id.amenidade", qtd: "$qtd" } },
    },
  },
  {
    $lookup: {
      from: "users",
      localField: "_id",
      foreignField: "_id",
      as: "host",
    },
  },
  { $unwind: "$host" },
  { $project: { hostId: "$_id", hostNome: "$host.nome", amenitiesCount: 1 } },
]);
```

5. Receita por host

```javascript
db.bookings.aggregate([
  {
    $lookup: {
      from: "listings",
      localField: "listingId",
      foreignField: "_id",
      as: "listing",
    },
  },
  { $unwind: "$listing" },
  {
    $group: {
      _id: "$listing.hostId",
      reservas: { $sum: 1 },
      receita: { $sum: "$total" },
    },
  },
  { $sort: { receita: -1 } },
]);
```

6. Sazonalidade de reservas (por mês)

```javascript
db.bookings.aggregate([
  { $addFields: { mes: { $month: "$checkin" } } },
  {
    $group: {
      _id: "$mes",
      reservas: { $sum: 1 },
      receita: { $sum: "$total" },
    },
  },
  { $sort: { _id: 1 } },
]);
```

7. Impacto de promoção (reservas durante a promoção por bairro)

```javascript
db.promotions.aggregate([
  {
    $lookup: {
      from: "listings",
      localField: "bairro",
      foreignField: "localizacao.bairro",
      as: "listings",
    },
  },
  { $unwind: "$listings" },
  {
    $lookup: {
      from: "bookings",
      let: { listingId: "$listings._id", inicio: "$inicio", fim: "$fim" },
      pipeline: [
        {
          $match: {
            $expr: {
              $and: [
                { $eq: ["$listingId", "$$listingId"] },
                { $gte: ["$checkin", "$$inicio"] },
                { $lte: ["$checkin", "$$fim"] },
              ],
            },
          },
        },
      ],
      as: "bookingsPromocao",
    },
  },
  {
    $project: {
      bairro: 1,
      promoId: "$_id",
      count: { $size: "$bookingsPromocao" },
    },
  },
  {
    $group: {
      _id: { bairro: "$bairro", promoId: "$promoId" },
      reservasDurantePromo: { $sum: "$count" },
    },
  },
]);
```

8. Diversidade de tipos por host

```javascript
db.listings.aggregate([
  {
    $group: {
      _id: "$hostId",
      tipos: { $addToSet: "$tipo" },
      qtdListagens: { $sum: 1 },
    },
  },
  { $addFields: { diversidade: { $size: "$tipos" } } },
  { $sort: { diversidade: -1 } },
]);
```

9. Distribuição de preço por tipo

```javascript
db.listings.aggregate([
  {
    $group: {
      _id: "$tipo",
      qtd: { $sum: 1 },
      precoMedio: { $avg: "$preco_noite" },
      precoMin: { $min: "$preco_noite" },
      precoMax: { $max: "$preco_noite" },
    },
  },
  { $sort: { precoMedio: -1 } },
]);
```

10. Buckets de preço por bairro

```javascript
db.listings.aggregate([
  {
    $addFields: {
      faixa: {
        $switch: {
          branches: [
            { case: { $lt: ["$preco_noite", 200] }, then: "<200" },
            {
              case: {
                $and: [
                  { $gte: ["$preco_noite", 200] },
                  { $lte: ["$preco_noite", 300] },
                ],
              },
              then: "200-300",
            },
          ],
          default: ">300",
        },
      },
    },
  },
  {
    $group: {
      _id: { bairro: "$localizacao.bairro", faixa: "$faixa" },
      qtdListagens: { $sum: 1 },
      precoMedio: { $avg: "$preco_noite" },
    },
  },
  { $sort: { "_id.bairro": 1, "_id.faixa": 1 } },
]);
```

11. Hóspedes fiéis por host (repetem reserva)

```javascript
db.bookings.aggregate([
  {
    $lookup: {
      from: "listings",
      localField: "listingId",
      foreignField: "_id",
      as: "listing",
    },
  },
  { $unwind: "$listing" },
  {
    $group: {
      _id: { hostId: "$listing.hostId", userId: "$userId" },
      reservas: { $sum: 1 },
    },
  },
  { $match: { reservas: { $gt: 1 } } },
  { $group: { _id: "$_id.hostId", hospedesFieis: { $sum: 1 } } },
  { $sort: { hospedesFieis: -1 } },
]);
```

12. Tempo médio de estadia por bairro

```javascript
db.bookings.aggregate([
  {
    $addFields: {
      noites: {
        $divide: [
          { $subtract: ["$checkout", "$checkin"] },
          1000 * 60 * 60 * 24,
        ],
      },
    },
  },
  {
    $lookup: {
      from: "listings",
      localField: "listingId",
      foreignField: "_id",
      as: "listing",
    },
  },
  { $unwind: "$listing" },
  {
    $group: {
      _id: "$listing.localizacao.bairro",
      reservas: { $sum: 1 },
      noitesMedias: { $avg: "$noites" },
    },
  },
  { $sort: { noitesMedias: -1 } },
]);
```

---

## Neo4j (12 consultas)

1. Preço x Amenidades (estatísticas por quantidade de amenidades)

```cypher
MATCH (l:Listing)
OPTIONAL MATCH (l)-[:HAS_AMENITY]->(a:Amenity)
WITH l, COUNT(a) AS qtdAmenidades
RETURN
  qtdAmenidades,
  COUNT(l) AS qtdListagens,
  AVG(l.preco_noite) AS precoMedio,
  MIN(l.preco_noite) AS precoMin,
  MAX(l.preco_noite) AS precoMax
ORDER BY qtdAmenidades
```

2. Comparação de hosts (múltiplas amenidades vs básicas)

```cypher
MATCH (u:User)-[:HOSTS]->(l:Listing)
WHERE u.tipo IN ['host','host_guest']
OPTIONAL MATCH (l)-[:HAS_AMENITY]->(a:Amenity)
WITH u, COUNT(DISTINCT l) AS numListings, COUNT(DISTINCT a) AS totalAmenities
RETURN
  CASE
    WHEN totalAmenities >= 3 THEN 'Premium'
    WHEN totalAmenities = 2 THEN 'Confortável'
    ELSE 'Básico' END AS nivelAmenidades,
  COUNT(DISTINCT u) AS qtdHosts,
  AVG(numListings) AS mediaListagensPerHost
ORDER BY qtdHosts DESC
```

3. Número de amenities por host (por tipo)

```cypher
MATCH (u:User)-[:HOSTS]->(l:Listing)-[:HAS_AMENITY]->(a:Amenity)
WHERE u.tipo IN ['host','host_guest']
WITH u, a, COUNT(*) AS qtd
RETURN u.id AS hostId, u.nome AS hostNome, COLLECT({amenidade: a.nome, qtd: qtd}) AS amenitiesCount
ORDER BY hostId
```

4. Receita por host

```cypher
MATCH (guest:User)-[:BOOKED]->(b:Booking)-[:FOR]->(l:Listing)<-[:HOSTS]-(host:User)
RETURN host.id AS hostId, host.nome AS hostNome, SUM(b.total) AS receita, COUNT(b) AS reservas
ORDER BY receita DESC
```

5. Sazonalidade de reservas por bairro

```cypher
MATCH (b:Booking)-[:FOR]->(l:Listing)-[:LOCATED_IN]->(n:Neighborhood)
RETURN n.nome AS bairro, b.checkin.month AS mes, COUNT(b) AS reservas, SUM(b.total) AS receita
ORDER BY bairro, mes
```

6. Eficácia de promoções (reservas durante promoção)

```cypher
MATCH (p:Promotion)-[:APPLIES_TO]->(n:Neighborhood)<-[:LOCATED_IN]-(l:Listing)
MATCH (b:Booking)-[:FOR]->(l)
WHERE b.checkin >= p.inicio AND b.checkin <= p.fim
RETURN p.id AS promoId, n.nome AS bairro, COUNT(b) AS reservasDurantePromo
ORDER BY reservasDurantePromo DESC
```

7. Diversidade de tipos por host

```cypher
MATCH (u:User)-[:HOSTS]->(l:Listing)
RETURN u.id AS hostId, u.nome AS hostNome, SIZE(COLLECT(DISTINCT l.tipo)) AS diversidade, COLLECT(DISTINCT l.tipo) AS tipos
ORDER BY diversidade DESC
```

8. Preço por bairro e tipo

```cypher
MATCH (l:Listing)-[:LOCATED_IN]->(n:Neighborhood)
RETURN n.nome AS bairro, l.tipo AS tipo, AVG(l.preco_noite) AS precoMedio, COUNT(l) AS qtd
ORDER BY bairro, tipo
```

9. Hóspedes fiéis por host

```cypher
MATCH (guest:User)-[:BOOKED]->(b:Booking)-[:FOR]->(l:Listing)<-[:HOSTS]-(host:User)
WITH host, guest, COUNT(b) AS num
WHERE num > 1
RETURN host.id AS hostId, host.nome AS hostNome, COUNT(DISTINCT guest) AS qtdHospedesFieis
ORDER BY qtdHospedesFieis DESC
```

10. Listagens sem piscina (por host)

```cypher
MATCH (host:User)-[:HOSTS]->(l:Listing)
WHERE NOT (l)-[:HAS_AMENITY]->(:Amenity {nome:'Piscina'})
RETURN host.id AS hostId, host.nome AS hostNome, COUNT(l) AS listagensSemPiscina
ORDER BY listagensSemPiscina DESC
```

11. Buckets de preço por host

```cypher
MATCH (host:User)-[:HOSTS]->(l:Listing)
WITH host,
CASE WHEN l.preco_noite < 200 THEN '<200'
     WHEN l.preco_noite <= 300 THEN '200-300'
     ELSE '>300' END AS faixa
RETURN host.id AS hostId, host.nome AS hostNome, faixa, COUNT(l) AS qtd
ORDER BY hostNome, faixa
```

12. Bairro: preço vs quantidade de amenidades

```cypher
MATCH (l:Listing)-[:LOCATED_IN]->(n:Neighborhood)
OPTIONAL MATCH (l)-[:HAS_AMENITY]->(a:Amenity)
WITH n, l, COUNT(a) AS qtdAmenidades
RETURN n.nome AS bairro, qtdAmenidades, AVG(l.preco_noite) AS precoMedio, COUNT(l) AS qtdListagens
ORDER BY bairro, qtdAmenidades
```

---

## Dicas rápidas

- Execute primeiro o reset e recarga de dados se necessário: `./scripts/reset-databases.ps1`
- No `mongosh`, selecione o DB: `use airbnb`
- No `cypher-shell`, copie e cole a consulta e veja os resultados.
