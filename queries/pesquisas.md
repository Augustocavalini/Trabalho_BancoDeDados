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

4. Performance por tipo de imóvel (receita total, média e ocupação)

```javascript
db.listings.aggregate([
  {
    $lookup: {
      from: "bookings",
      localField: "_id",
      foreignField: "listingId",
      as: "reservas",
    },
  },
  {
    $group: {
      _id: "$tipo",
      qtdImoveis: { $sum: 1 },
      receitaTotal: { $sum: { $arrayElemAt: ["$reservas.total", 0] } },
      receitaMedia: { $avg: { $arrayElemAt: ["$reservas.total", 0] } },
      ocupacao: {
        $avg: { $cond: [{ $gt: [{ $size: "$reservas" }, 0] }, 1, 0] },
      },
      precoMedio: { $avg: "$preco_noite" },
    },
  },
  { $sort: { receitaTotal: -1 } },
]);
```

5. Bairros em alta (taxa de ocupação real)

```javascript
db.listings.aggregate([
  {
    $lookup: {
      from: "bookings",
      localField: "_id",
      foreignField: "listingId",
      as: "booking",
    },
  },
  {
    $group: {
      _id: "$localizacao.bairro",
      totalListagens: { $sum: 1 },
      listagesComReserva: {
        $sum: { $cond: [{ $gt: [{ $size: "$booking" }, 0] }, 1, 0] },
      },
      receitaTotalBairro: { $sum: { $arrayElemAt: ["$booking.total", 0] } },
      precoMedioBairro: { $avg: "$preco_noite" },
    },
  },
  {
    $addFields: {
      taxaOcupacao: {
        $round: [
          {
            $multiply: [
              { $divide: ["$listagesComReserva", "$totalListagens"] },
              100,
            ],
          },
          2,
        ],
      },
    },
  },
  { $sort: { taxaOcupacao: -1 } },
]);
```

6. Ciclo de vida (tempo até primeira reserva)

```javascript
db.listings.aggregate([
  {
    $lookup: {
      from: "bookings",
      localField: "_id",
      foreignField: "listingId",
      as: "bookings",
    },
  },
  {
    $addFields: {
      primeiraReserva: { $min: "$bookings.checkin" },
    },
  },
  { $match: { primeiraReserva: { $ne: null } } },
  {
    $group: {
      _id: "$hostId",
      qtdListagens: { $sum: 1 },
      primeiraReservaMedia: { $avg: "$primeiraReserva" },
      listadoMenos30dias: {
        $sum: {
          $cond: [{ $lte: [{ $dayOfMonth: "$primeiraReserva" }, 30] }, 1, 0],
        },
      },
    },
  },
  { $sort: { primeiraReservaMedia: 1 } },
]);
```

7. Segmentação de mercado (clusters de imóveis)

```javascript
db.listings.aggregate([
  {
    $addFields: {
      segmento: {
        $switch: {
          branches: [
            {
              case: {
                $and: [
                  { $lte: ["$preco_noite", 200] },
                  { $lte: [{ $size: "$amenidades" }, 2] },
                ],
              },
              then: "Budget Básico",
            },
            {
              case: {
                $and: [
                  { $lte: ["$preco_noite", 200] },
                  { $gt: [{ $size: "$amenidades" }, 2] },
                ],
              },
              then: "Budget Premium",
            },
            {
              case: {
                $and: [
                  { $gt: ["$preco_noite", 200] },
                  { $lte: ["$preco_noite", 350] },
                  { $lte: [{ $size: "$amenidades" }, 2] },
                ],
              },
              then: "Médio Básico",
            },
            {
              case: {
                $and: [
                  { $gt: ["$preco_noite", 200] },
                  { $lte: ["$preco_noite", 350] },
                  { $gt: [{ $size: "$amenidades" }, 2] },
                ],
              },
              then: "Médio Premium",
            },
          ],
          default: "Luxo",
        },
      },
    },
  },
  {
    $group: {
      _id: "$segmento",
      qtdImoveis: { $sum: 1 },
      precoMedio: { $avg: "$preco_noite" },
      amenidadesMedia: { $avg: { $size: "$amenidades" } },
      bairros: { $addToSet: "$localizacao.bairro" },
    },
  },
  { $sort: { qtdImoveis: -1 } },
]);
```

8. Rentabilidade por amenidade

```javascript
db.listings.aggregate([
  { $unwind: "$amenidades" },
  {
    $lookup: {
      from: "bookings",
      localField: "_id",
      foreignField: "listingId",
      as: "booking",
    },
  },
  {
    $group: {
      _id: "$amenidades",
      qtdListagensComAmenidade: { $sum: 1 },
      receitaTotalAmenidade: { $sum: { $arrayElemAt: ["$booking.total", 0] } },
      precoMedioAmenidade: { $avg: "$preco_noite" },
      listagensComReserva: {
        $sum: { $cond: [{ $gt: [{ $size: "$booking" }, 0] }, 1, 0] },
      },
    },
  },
  {
    $addFields: {
      receitaMediaPorListagem: {
        $divide: [
          "$receitaTotalAmenidade",
          { $max: ["$qtdListagensComAmenidade", 1] },
        ],
      },
    },
  },
  { $sort: { receitaTotalAmenidade: -1 } },
]);
```

9. Anomalias de pricing (imóveis com preço inconsistente)

```javascript
db.listings.aggregate([
  {
    $group: {
      _id: { tipo: "$tipo", bairro: "$localizacao.bairro" },
      precoMedio: { $avg: "$preco_noite" },
      precoStdDev: { $stdDevPop: "$preco_noite" },
      count: { $sum: 1 },
    },
  },
  { $match: { precoStdDev: { $gt: 50 } } },
  { $sort: { precoStdDev: -1 } },
]);
```

10. Hosts com portfólio diversificado (múltiplos tipos)

```javascript
db.listings.aggregate([
  {
    $group: {
      _id: "$hostId",
      tipos: { $addToSet: "$tipo" },
      bairros: { $addToSet: "$localizacao.bairro" },
      qtdListagens: { $sum: 1 },
      precoMedio: { $avg: "$preco_noite" },
      amenidadesTotal: { $sum: { $size: "$amenidades" } },
    },
  },
  {
    $addFields: {
      diversidadeTipos: { $size: "$tipos" },
      diversidadeBairros: { $size: "$bairros" },
      amenidadesPorListagem: {
        $divide: ["$amenidadesTotal", { $max: ["$qtdListagens", 1] }],
      },
    },
  },
  { $match: { diversidadeTipos: { $gt: 1 } } },
  { $sort: { qtdListagens: -1 } },
]);
```

11. Imóveis similares (clustering por padrões estruturais)

```javascript
db.listings.aggregate([
  {
    $addFields: {
      precoFaixa: {
        $switch: {
          branches: [
            { case: { $lte: ["$preco_noite", 200] }, then: "Budget" },
            { case: { $lte: ["$preco_noite", 350] }, then: "Médio" },
          ],
          default: "Premium",
        },
      },
      amenidadesFaixa: {
        $switch: {
          branches: [
            { case: { $lte: [{ $size: "$amenidades" }, 1] }, then: "Básico" },
            { case: { $lte: [{ $size: "$amenidades" }, 3] }, then: "Conforto" },
          ],
          default: "Completo",
        },
      },
    },
  },
  {
    $group: {
      _id: {
        bairro: "$localizacao.bairro",
        preco: "$precoFaixa",
        amenidades: "$amenidadesFaixa",
        tipo: "$tipo",
      },
      cluster: { $addToSet: "$titulo" },
      qtdImoveis: { $sum: 1 },
      precoMin: { $min: "$preco_noite" },
      precoMax: { $max: "$preco_noite" },
    },
  },
  { $sort: { qtdImoveis: -1 } },
]);
```

12. Oportunidades (bairros subutilizados)

```javascript
db.listings.aggregate([
  {
    $lookup: {
      from: "bookings",
      localField: "_id",
      foreignField: "listingId",
      as: "reservas",
    },
  },
  {
    $group: {
      _id: "$localizacao.bairro",
      totalListagens: { $sum: 1 },
      precoMedioBairro: { $avg: "$preco_noite" },
      amenidadesMediaBairro: { $avg: { $size: "$amenidades" } },
      tiposDisponiveis: { $addToSet: "$tipo" },
      listagensComReserva: {
        $sum: { $cond: [{ $gt: [{ $size: "$reservas" }, 0] }, 1, 0] },
      },
    },
  },
  {
    $addFields: {
      potencialCrescimento: {
        $round: [
          {
            $multiply: [
              {
                $divide: [
                  { $subtract: ["$totalListagens", "$listagensComReserva"] },
                  { $max: ["$totalListagens", 1] },
                ],
              },
              100,
            ],
          },
          2,
        ],
      },
    },
  },
  { $match: { potencialCrescimento: { $gt: 40 } } },
  { $sort: { potencialCrescimento: -1 } },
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

3. Taxa de ocupação por listagem (reservas / possíveis)

```cypher
WITH date("2026-01-01") AS mStart, date("2026-02-01") AS mEnd
MATCH (l:Listing)
OPTIONAL MATCH (guest:User)-[:BOOKED]->(b:Booking)-[:FOR]->(l)
WITH l, mStart, mEnd, duration.between(mStart, mEnd).days AS days, b
WITH l, days,
     SUM(CASE WHEN b.checkin < mEnd AND b.checkout > mStart THEN 1 ELSE 0 END) AS reservasPeriodo
RETURN l.id AS listingId,
       l.titulo AS titulo,
       reservasPeriodo,
       round(100.0 * toFloat(reservasPeriodo) / toFloat(days), 2) AS ocupacao_pct
ORDER BY ocupacao_pct DESC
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
WITH host, COUNT(l) AS listagensSemPiscina
MATCH (host)-[:HOSTS]->(lAll:Listing)
WITH host, listagensSemPiscina, COUNT(lAll) AS totalListagens
RETURN host.id AS hostId, host.nome AS hostNome, listagensSemPiscina, totalListagens
ORDER BY listagensSemPiscina DESC
```

11. Listagens por bucket de preço

```cypher
MATCH (l:Listing)
WITH CASE WHEN l.preco_noite < 200 THEN '<200'
    WHEN l.preco_noite <= 300 THEN '200-300'
    ELSE '>300' END AS faixa
RETURN faixa, COUNT(*) AS qtd
ORDER BY faixa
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
