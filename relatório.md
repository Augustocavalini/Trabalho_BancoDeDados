# Trabalho AABD — Modelagem NoSQL (Airbnb)

## 1) SGBDs escolhidos

- **Banco de grafos**: **Neo4j** (Cypher) — excelente para relacionamentos ricos (hóspede ↔ hospedagem ↔ anfitrião ↔ bairro).
- **Banco de documentos**: **MongoDB** — natural para documentos de anúncios com atributos variados e reservas embutidas.

## 2) Tema da aplicação

**Airbnb**: controlar usuários-hoteleiros e usuários-hóspedes, encontrar quartos mais próximos, armazenar valor das hospedagens, promoções por região, etc.

## 3) Conjunto de dados (descrição)

### Entidades principais

- **Usuário**: pode ser anfitrião, hóspede ou ambos.
- **Anúncio**: quarto/casa disponível para aluguel.
- **Bairro/Região**: localização do anúncio.
- **Reserva**: relação entre hóspede e anúncio, com datas e preço.
- **Amenidade**: Wi‑Fi, piscina, estacionamento, etc.
- **Promoção**: descontos por região e período.

### Amostra de dados (tuplas lógicas)

- Usuários: Alice (host), Bruno (guest), Carla (host/guest), Diego (guest), Elisa (host), Felipe(host), Gabriela(guest), Henrique(host/guest), Isabela(guest), João(host), Karen(guest), Leonardo(guest), Mariana(host), Nicolas(guest), Olivia(host/guest), Paulo(guest), Quentin(host), Rafaela(guest), Samuel(guest), Thais(host)
- Bairros: Centro, Praia, Serra.
- Anúncios: Loft Centro, Casa Praia, Chalé Serra, Apartamento Praia Vista, Casa Moderna Centro, Studio Praia Barato, Chalé Luxo Serra, Apartamento Centro Premium, Casa Praia Familiar, Chalé Serra Rustico, Penthouse Centro, Casa Praia Compartilhada, Cabana Serra Simples, Apartamento Centro Deluxe
- Reservas: Bruno→Loft Centro, Diego→Casa Praia, Carla→Chalé Serra, Gabriela→Apto Praia Vista, Isabela→Casa Moderna Centro, Karen→Studio Praia Barato, Leonardo→Chalé Luxo Serra, Nicolas→Loft Centro, Paulo→Casa Praia Familiar, Rafaela→Chalé Serra Rustico, Henrique→Penthouse Centro, Bruno→Casa Praia Compartilhada, Samuel→Cabana Serra Simples, Karen→Apto Centro Deluxe.
- Amenidades: Wi‑Fi, Piscina, Ar‑condicionado, Estacionamento.
- Promoções: 10% Centro (baixa temporada), 15% Praia (feriado), 20% Serra (inverno).

## 4) Modelagem

### 4.1) Modelo para banco de grafos (Neo4j)

**Nós**

- `User {id, nome, tipo}`
- `Listing {id, titulo, tipo, preco_noite, lat, lng}`
- `Neighborhood {id, nome}`
- `Amenity {id, nome}`
- `Booking {id, checkin, checkout, total}`
- `Promotion {id, percentual, inicio, fim}`

**Relacionamentos**

- `(:User)-[:HOSTS]->(:Listing)`
- `(:User)-[:BOOKED]->(:Booking)-[:FOR]->(:Listing)`
- `(:Listing)-[:LOCATED_IN]->(:Neighborhood)`
- `(:Listing)-[:HAS_AMENITY]->(:Amenity)`
- `(:Promotion)-[:APPLIES_TO]->(:Neighborhood)`

#### Diagrama (Mermaid)

```mermaid
graph LR
  User -->|HOSTS| Listing
  User -->|BOOKED| Booking
  Booking -->|FOR| Listing
  Listing -->|LOCATED_IN| Neighborhood
  Listing -->|HAS_AMENITY| Amenity
  Promotion -->|APPLIES_TO| Neighborhood
```

### 4.2) Modelo para banco de documentos (MongoDB)

**Coleções**

- `users` — usuários (hosts, guests ou ambos)
- `listings` — anúncios de hospedagens (com amenidades embutidas)
- `bookings` — reservas (referencia usuários e anúncios)
- `promotions` — promoções por bairro
- `amenities` — amenidades disponíveis (opcional, pode estar normalizada ou desnormalizada em listings)

**Decisões de modelagem**

- `listings` armazena localização, preço e lista de amenidades (desnormalizada para melhor performance).
- `bookings` referencia `userId` e `listingId` para evitar duplicação de dados.
- `promotions` referencia bairros alvo por nome.
- `amenities` pode ser uma coleção separada (normalizada) ou embutida em `listings` (desnormalizada).

#### Diagrama ER com Mermaid

```mermaid
erDiagram
  USERS ||--o{ BOOKINGS : creates
  BOOKINGS }o--|| LISTINGS : references
  LISTINGS }o--|| NEIGHBORHOODS : located-in
  LISTINGS }o--o{ AMENITIES : has-many
  PROMOTIONS }o--|| NEIGHBORHOODS : applies-to
```

#### Legendas da notação Mermaid ER

| Notação | Significado                 | Exemplo                                              |
| --------- | --------------------------- | ---------------------------------------------------- |
| `\|\|`    | Um (exatamente um)          | Uma PROMOTION aplica-se a exatamente um NEIGHBORHOOD |
| `o\{`   | Zero ou muitos              | Um NEIGHBORHOOD pode ter zero ou muitos LISTINGS     |
| `\|\{`   | Um ou muitos                | Um USER cria um ou muitos BOOKINGS                   |
| `}o`    | Muitos (no lado esquerdo)   | Muitas AMENITIES podem estar em um LISTING           |
| `\}\|`   | Muitos-para-um              | Muitos LISTINGS estão em um NEIGHBORHOOD            |
| `-`     | Relacionamento bidirecional | Conexão de ida e volta                              |

**Interpretação do diagrama do trabalho:**

- **USERS \|\|--o{ BOOKINGS**: um usuário pode fazer zero ou muitas reservas
- **BOOKINGS }o--\|\| LISTINGS**: muitas reservas referem-se a um anúncio específico
- **LISTINGS }o--\|\| NEIGHBORHOODS**: muitos anúncios estão localizados em um bairro
- **LISTINGS }o--o{ AMENITIES**: muitos anúncios podem ter muitas amenidades (relacionamento N-para-N)
- **PROMOTIONS }o--\|\| NEIGHBORHOODS**: muitas promoções aplicam-se a um bairro específico

## 5) Comandos de inserção e consultas

### 5.1) Neo4j (Cypher)

#### Inserção de dados

```cypher
CREATE
  (u1:User {id: 1, nome: 'Alice', tipo: 'host'}),
  (u2:User {id: 2, nome: 'Bruno', tipo: 'guest'}),
  (u3:User {id: 3, nome: 'Carla', tipo: 'host_guest'}),
  (u4:User {id: 4, nome: 'Diego', tipo: 'guest'}),
  (u5:User {id: 5, nome: 'Elisa', tipo: 'host'}),
  (u6:User {id: 6, nome: 'Felipe', tipo: 'host'}),
  (u7:User {id: 7, nome: 'Gabriela', tipo: 'guest'}),
  (u8:User {id: 8, nome: 'Henrique', tipo: 'host_guest'}),
  (u9:User {id: 9, nome: 'Isabela', tipo: 'guest'}),
  (u10:User {id: 10, nome: 'Joao', tipo: 'host'}),
  (u11:User {id: 11, nome: 'Karen', tipo: 'guest'}),
  (u12:User {id: 12, nome: 'Leonardo', tipo: 'guest'}),
  (u13:User {id: 13, nome: 'Mariana', tipo: 'host'}),
  (u14:User {id: 14, nome: 'Nicolas', tipo: 'guest'}),
  (u15:User {id: 15, nome: 'Olivia', tipo: 'host_guest'}),
  (u16:User {id: 16, nome: 'Paulo', tipo: 'guest'}),
  (u17:User {id: 17, nome: 'Quentin', tipo: 'host'}),
  (u18:User {id: 18, nome: 'Rafaela', tipo: 'guest'}),
  (u19:User {id: 19, nome: 'Samuel', tipo: 'guest'}),
  (u20:User {id: 20, nome: 'Thais', tipo: 'host'}),

  (n1:Neighborhood {id: 1, nome: 'Centro'}),
  (n2:Neighborhood {id: 2, nome: 'Praia'}),
  (n3:Neighborhood {id: 3, nome: 'Serra'}),

  (a1:Amenity {id: 1, nome: 'Wi-Fi'}),
  (a2:Amenity {id: 2, nome: 'Piscina'}),
  (a3:Amenity {id: 3, nome: 'Ar-condicionado'}),
  (a4:Amenity {id: 4, nome: 'Estacionamento'}),

  (l1:Listing {id: 1, titulo: 'Loft Centro', tipo: 'apto', preco_noite: 180, lat: -21.76, lng: -43.35}),
  (l2:Listing {id: 2, titulo: 'Casa Praia', tipo: 'casa', preco_noite: 350, lat: -23.00, lng: -43.50}),
  (l3:Listing {id: 3, titulo: 'Chalé Serra', tipo: 'chale', preco_noite: 220, lat: -22.50, lng: -45.50}),
  (l4:Listing {id: 4, titulo: 'Apartamento Praia Vista', tipo: 'apto', preco_noite: 280, lat: -23.05, lng: -43.48}),
  (l5:Listing {id: 5, titulo: 'Casa Moderna Centro', tipo: 'casa', preco_noite: 320, lat: -21.74, lng: -43.38}),
  (l6:Listing {id: 6, titulo: 'Studio Praia Barato', tipo: 'apto', preco_noite: 150, lat: -23.02, lng: -43.52}),
  (l7:Listing {id: 7, titulo: 'Chalé Luxo Serra', tipo: 'chale', preco_noite: 450, lat: -22.48, lng: -45.48}),
  (l8:Listing {id: 8, titulo: 'Apartamento Centro Premium', tipo: 'apto', preco_noite: 200, lat: -21.78, lng: -43.36}),
  (l9:Listing {id: 9, titulo: 'Casa Praia Familiar', tipo: 'casa', preco_noite: 400, lat: -23.01, lng: -43.49}),
  (l10:Listing {id: 10, titulo: 'Chalé Serra Rustico', tipo: 'chale', preco_noite: 190, lat: -22.52, lng: -45.52}),
  (l11:Listing {id: 11, titulo: 'Penthouse Centro', tipo: 'apto', preco_noite: 550, lat: -21.75, lng: -43.34}),
  (l12:Listing {id: 12, titulo: 'Casa Praia Compartilhada', tipo: 'casa', preco_noite: 250, lat: -23.04, lng: -43.51}),
  (l13:Listing {id: 13, titulo: 'Cabana Serra Simples', tipo: 'chale', preco_noite: 130, lat: -22.49, lng: -45.51}),
  (l14:Listing {id: 14, titulo: 'Apartamento Centro Deluxe', tipo: 'apto', preco_noite: 380, lat: -21.77, lng: -43.37}),

  (p1:Promotion {id: 1, percentual: 10, inicio: date('2024-03-01'), fim: date('2024-04-30')}),
  (p2:Promotion {id: 2, percentual: 15, inicio: date('2024-06-01'), fim: date('2024-06-15')}),
  (p3:Promotion {id: 3, percentual: 20, inicio: date('2024-07-01'), fim: date('2024-08-31')}),

  (b1:Booking {id: 1, checkin: date('2024-04-10'), checkout: date('2024-04-12'), total: 360}),
  (b2:Booking {id: 2, checkin: date('2024-06-05'), checkout: date('2024-06-08'), total: 1050}),
  (b3:Booking {id: 3, checkin: date('2024-07-10'), checkout: date('2024-07-12'), total: 440}),
  (b4:Booking {id: 4, checkin: date('2024-05-15'), checkout: date('2024-05-18'), total: 840}),
  (b5:Booking {id: 5, checkin: date('2024-08-01'), checkout: date('2024-08-03'), total: 640}),
  (b6:Booking {id: 6, checkin: date('2024-03-20'), checkout: date('2024-03-22'), total: 300}),
  (b7:Booking {id: 7, checkin: date('2024-07-15'), checkout: date('2024-07-18'), total: 1350}),
  (b8:Booking {id: 8, checkin: date('2024-09-01'), checkout: date('2024-09-04'), total: 540}),
  (b9:Booking {id: 9, checkin: date('2024-06-20'), checkout: date('2024-06-23'), total: 1200}),
  (b10:Booking {id: 10, checkin: date('2024-08-10'), checkout: date('2024-08-12'), total: 380}),
  (b11:Booking {id: 11, checkin: date('2024-05-05'), checkout: date('2024-05-08'), total: 1650}),
  (b12:Booking {id: 12, checkin: date('2024-07-25'), checkout: date('2024-07-27'), total: 500}),
  (b13:Booking {id: 13, checkin: date('2024-04-01'), checkout: date('2024-04-03'), total: 260}),
  (b14:Booking {id: 14, checkin: date('2024-08-15'), checkout: date('2024-08-18'), total: 1140})

CREATE
  (u1)-[:HOSTS]->(l1),
  (u5)-[:HOSTS]->(l2),
  (u3)-[:HOSTS]->(l3),
  (u6)-[:HOSTS]->(l4),
  (u10)-[:HOSTS]->(l5),
  (u8)-[:HOSTS]->(l6),
  (u13)-[:HOSTS]->(l7),
  (u17)-[:HOSTS]->(l8),
  (u20)-[:HOSTS]->(l9),
  (u6)-[:HOSTS]->(l10),
  (u10)-[:HOSTS]->(l11),
  (u5)-[:HOSTS]->(l12),
  (u3)-[:HOSTS]->(l13),
  (u1)-[:HOSTS]->(l14),

  (l1)-[:LOCATED_IN]->(n1),
  (l2)-[:LOCATED_IN]->(n2),
  (l3)-[:LOCATED_IN]->(n3),
  (l4)-[:LOCATED_IN]->(n2),
  (l5)-[:LOCATED_IN]->(n1),
  (l6)-[:LOCATED_IN]->(n2),
  (l7)-[:LOCATED_IN]->(n3),
  (l8)-[:LOCATED_IN]->(n1),
  (l9)-[:LOCATED_IN]->(n2),
  (l10)-[:LOCATED_IN]->(n3),
  (l11)-[:LOCATED_IN]->(n1),
  (l12)-[:LOCATED_IN]->(n2),
  (l13)-[:LOCATED_IN]->(n3),
  (l14)-[:LOCATED_IN]->(n1),

  (l1)-[:HAS_AMENITY]->(a1),
  (l1)-[:HAS_AMENITY]->(a3),
  (l2)-[:HAS_AMENITY]->(a1),
  (l2)-[:HAS_AMENITY]->(a2),
  (l2)-[:HAS_AMENITY]->(a4),
  (l3)-[:HAS_AMENITY]->(a1),
  (l3)-[:HAS_AMENITY]->(a4),
  (l4)-[:HAS_AMENITY]->(a1),
  (l4)-[:HAS_AMENITY]->(a2),
  (l4)-[:HAS_AMENITY]->(a3),
  (l5)-[:HAS_AMENITY]->(a1),
  (l5)-[:HAS_AMENITY]->(a3),
  (l5)-[:HAS_AMENITY]->(a4),
  (l6)-[:HAS_AMENITY]->(a1),
  (l7)-[:HAS_AMENITY]->(a1),
  (l7)-[:HAS_AMENITY]->(a2),
  (l7)-[:HAS_AMENITY]->(a3),
  (l7)-[:HAS_AMENITY]->(a4),
  (l8)-[:HAS_AMENITY]->(a1),
  (l8)-[:HAS_AMENITY]->(a3),
  (l9)-[:HAS_AMENITY]->(a1),
  (l9)-[:HAS_AMENITY]->(a2),
  (l9)-[:HAS_AMENITY]->(a4),
  (l9)-[:HAS_AMENITY]->(a3),
  (l10)-[:HAS_AMENITY]->(a1),
  (l11)-[:HAS_AMENITY]->(a1),
  (l11)-[:HAS_AMENITY]->(a2),
  (l11)-[:HAS_AMENITY]->(a3),
  (l11)-[:HAS_AMENITY]->(a4),
  (l12)-[:HAS_AMENITY]->(a1),
  (l12)-[:HAS_AMENITY]->(a3),
  (l13)-[:HAS_AMENITY]->(a1),
  (l14)-[:HAS_AMENITY]->(a1),
  (l14)-[:HAS_AMENITY]->(a3),
  (l14)-[:HAS_AMENITY]->(a4),

  (p1)-[:APPLIES_TO]->(n1),
  (p2)-[:APPLIES_TO]->(n2),
  (p3)-[:APPLIES_TO]->(n3),

  (u2)-[:BOOKED]->(b1)-[:FOR]->(l1),
  (u4)-[:BOOKED]->(b2)-[:FOR]->(l2),
  (u3)-[:BOOKED]->(b3)-[:FOR]->(l3),
  (u7)-[:BOOKED]->(b4)-[:FOR]->(l4),
  (u9)-[:BOOKED]->(b5)-[:FOR]->(l5),
  (u11)-[:BOOKED]->(b6)-[:FOR]->(l6),
  (u12)-[:BOOKED]->(b7)-[:FOR]->(l7),
  (u14)-[:BOOKED]->(b8)-[:FOR]->(l1),
  (u16)-[:BOOKED]->(b9)-[:FOR]->(l9),
  (u18)-[:BOOKED]->(b10)-[:FOR]->(l10),
  (u8)-[:BOOKED]->(b11)-[:FOR]->(l11),
  (u2)-[:BOOKED]->(b12)-[:FOR]->(l12),
  (u19)-[:BOOKED]->(b13)-[:FOR]->(l13),
  (u11)-[:BOOKED]->(b14)-[:FOR]->(l14);CREATE
  (u1:User {id: 1, nome: 'Alice', tipo: 'host'}),
  (u2:User {id: 2, nome: 'Bruno', tipo: 'guest'}),
  (u3:User {id: 3, nome: 'Carla', tipo: 'host_guest'}),
  (u4:User {id: 4, nome: 'Diego', tipo: 'guest'}),
  (u5:User {id: 5, nome: 'Elisa', tipo: 'host'}),

  (n1:Neighborhood {id: 1, nome: 'Centro'}),
  (n2:Neighborhood {id: 2, nome: 'Praia'}),
  (n3:Neighborhood {id: 3, nome: 'Serra'}),

  (a1:Amenity {id: 1, nome: 'Wi-Fi'}),
  (a2:Amenity {id: 2, nome: 'Piscina'}),
  (a3:Amenity {id: 3, nome: 'Ar-condicionado'}),
  (a4:Amenity {id: 4, nome: 'Estacionamento'}),

  (l1:Listing {id: 1, titulo: 'Loft Centro', tipo: 'apto', preco_noite: 180, lat: -21.76, lng: -43.35}),
  (l2:Listing {id: 2, titulo: 'Casa Praia', tipo: 'casa', preco_noite: 350, lat: -23.00, lng: -43.50}),
  (l3:Listing {id: 3, titulo: 'Chalé Serra', tipo: 'chale', preco_noite: 220, lat: -22.50, lng: -45.50}),

  (p1:Promotion {id: 1, percentual: 10, inicio: date('2024-03-01'), fim: date('2024-04-30')}),
  (p2:Promotion {id: 2, percentual: 15, inicio: date('2024-06-01'), fim: date('2024-06-15')}),
  (p3:Promotion {id: 3, percentual: 20, inicio: date('2024-07-01'), fim: date('2024-08-31')}),

  (b1:Booking {id: 1, checkin: date('2024-04-10'), checkout: date('2024-04-12'), total: 360}),
  (b2:Booking {id: 2, checkin: date('2024-06-05'), checkout: date('2024-06-08'), total: 1050}),
  (b3:Booking {id: 3, checkin: date('2024-07-10'), checkout: date('2024-07-12'), total: 440})

CREATE
  (u1)-[:HOSTS]->(l1),
  (u5)-[:HOSTS]->(l2),
  (u3)-[:HOSTS]->(l3),

  (l1)-[:LOCATED_IN]->(n1),
  (l2)-[:LOCATED_IN]->(n2),
  (l3)-[:LOCATED_IN]->(n3),

  (l1)-[:HAS_AMENITY]->(a1),
  (l1)-[:HAS_AMENITY]->(a3),
  (l2)-[:HAS_AMENITY]->(a1),
  (l2)-[:HAS_AMENITY]->(a2),
  (l2)-[:HAS_AMENITY]->(a4),
  (l3)-[:HAS_AMENITY]->(a1),
  (l3)-[:HAS_AMENITY]->(a4),

  (p1)-[:APPLIES_TO]->(n1),
  (p2)-[:APPLIES_TO]->(n2),
  (p3)-[:APPLIES_TO]->(n3),

  (u2)-[:BOOKED]->(b1)-[:FOR]->(l1),
  (u4)-[:BOOKED]->(b2)-[:FOR]->(l2),
  (u3)-[:BOOKED]->(b3)-[:FOR]->(l3);
```

---

### 5.2) MongoDB

#### Inserção de dados

```javascript
// users
db.users.insertMany([
  { _id: 1, nome: "Alice", tipo: "host", email: "alice@airbnb.com" },
  { _id: 2, nome: "Bruno", tipo: "guest", email: "bruno@airbnb.com" },
  { _id: 3, nome: "Carla", tipo: "host_guest", email: "carla@airbnb.com" },
  { _id: 4, nome: "Diego", tipo: "guest", email: "diego@airbnb.com" },
  { _id: 5, nome: "Elisa", tipo: "host", email: "elisa@airbnb.com" },
  { _id: 6, nome: "Felipe", tipo: "host", email: "felipe@airbnb.com" },
  { _id: 7, nome: "Gabriela", tipo: "guest", email: "gabriela@airbnb.com" },
  {
    _id: 8,
    nome: "Henrique",
    tipo: "host_guest",
    email: "henrique@airbnb.com",
  },
  { _id: 9, nome: "Isabela", tipo: "guest", email: "isabela@airbnb.com" },
  { _id: 10, nome: "João", tipo: "host", email: "joao@airbnb.com" },
  { _id: 11, nome: "Karen", tipo: "guest", email: "karen@airbnb.com" },
  { _id: 12, nome: "Leonardo", tipo: "guest", email: "leonardo@airbnb.com" },
  { _id: 13, nome: "Mariana", tipo: "host", email: "mariana@airbnb.com" },
  { _id: 14, nome: "Nicolas", tipo: "guest", email: "nicolas@airbnb.com" },
  { _id: 15, nome: "Olivia", tipo: "host_guest", email: "olivia@airbnb.com" },
  { _id: 16, nome: "Paulo", tipo: "guest", email: "paulo@airbnb.com" },
  { _id: 17, nome: "Quentin", tipo: "host", email: "quentin@airbnb.com" },
  { _id: 18, nome: "Rafaela", tipo: "guest", email: "rafaela@airbnb.com" },
  { _id: 19, nome: "Samuel", tipo: "guest", email: "samuel@airbnb.com" },
  { _id: 20, nome: "Thais", tipo: "host", email: "thais@airbnb.com" },
]);

// listings
db.listings.insertMany([
  {
    _id: 1,
    titulo: "Loft Centro",
    tipo: "apto",
    preco_noite: 180,
    localizacao: { bairro: "Centro" },
    amenidades: ["Wi-Fi", "Ar-condicionado"],
    hostId: 1,
  },
  {
    _id: 2,
    titulo: "Casa Praia",
    tipo: "casa",
    preco_noite: 350,
    localizacao: { bairro: "Praia" },
    amenidades: ["Wi-Fi", "Piscina", "Estacionamento"],
    hostId: 5,
  },
  {
    _id: 3,
    titulo: "Chalé Serra",
    tipo: "chale",
    preco_noite: 220,
    localizacao: { bairro: "Serra" },
    amenidades: ["Wi-Fi", "Estacionamento"],
    hostId: 3,
  },
  {
    _id: 4,
    titulo: "Apartamento Praia Vista",
    tipo: "apto",
    preco_noite: 280,
    localizacao: { bairro: "Praia" },
    amenidades: ["Wi-Fi", "Piscina"],
    hostId: 6,
  },
  {
    _id: 5,
    titulo: "Casa Moderna Centro",
    tipo: "casa",
    preco_noite: 320,
    localizacao: { bairro: "Centro" },
    amenidades: ["Wi-Fi", "Ar-condicionado", "Estacionamento"],
    hostId: 10,
  },
  {
    _id: 6,
    titulo: "Studio Praia Barato",
    tipo: "apto",
    preco_noite: 150,
    localizacao: { bairro: "Praia" },
    amenidades: ["Wi-Fi"],
    hostId: 8,
  },
  {
    _id: 7,
    titulo: "Chalé Luxo Serra",
    tipo: "chale",
    preco_noite: 450,
    localizacao: { bairro: "Serra" },
    amenidades: ["Wi-Fi", "Piscina", "Ar-condicionado", "Estacionamento"],
    hostId: 13,
  },
  {
    _id: 8,
    titulo: "Apartamento Centro Premium",
    tipo: "apto",
    preco_noite: 200,
    localizacao: { bairro: "Centro" },
    amenidades: ["Wi-Fi", "Ar-condicionado"],
    hostId: 17,
  },
  {
    _id: 9,
    titulo: "Casa Praia Familiar",
    tipo: "casa",
    preco_noite: 400,
    localizacao: { bairro: "Praia" },
    amenidades: ["Wi-Fi", "Piscina", "Estacionamento", "Ar-condicionado"],
    hostId: 20,
  },
  {
    _id: 10,
    titulo: "Chalé Serra Rustico",
    tipo: "chale",
    preco_noite: 190,
    localizacao: { bairro: "Serra" },
    amenidades: ["Wi-Fi"],
    hostId: 6,
  },
  {
    _id: 11,
    titulo: "Penthouse Centro",
    tipo: "apto",
    preco_noite: 550,
    localizacao: { bairro: "Centro" },
    amenidades: ["Wi-Fi", "Piscina", "Ar-condicionado", "Estacionamento"],
    hostId: 10,
  },
  {
    _id: 12,
    titulo: "Casa Praia Compartilhada",
    tipo: "casa",
    preco_noite: 250,
    localizacao: { bairro: "Praia" },
    amenidades: ["Wi-Fi", "Ar-condicionado"],
    hostId: 5,
  },
  {
    _id: 13,
    titulo: "Cabana Serra Simples",
    tipo: "chale",
    preco_noite: 130,
    localizacao: { bairro: "Serra" },
    amenidades: ["Wi-Fi"],
    hostId: 3,
  },
  {
    _id: 14,
    titulo: "Apartamento Centro Deluxe",
    tipo: "apto",
    preco_noite: 380,
    localizacao: { bairro: "Centro" },
    amenidades: ["Wi-Fi", "Ar-condicionado", "Estacionamento"],
    hostId: 1,
  },
]);

// bookings
db.bookings.insertMany([
  {
    _id: 1,
    userId: 2,
    listingId: 1,
    checkin: ISODate("2024-04-10"),
    checkout: ISODate("2024-04-12"),
    total: 360,
  },
  {
    _id: 2,
    userId: 4,
    listingId: 2,
    checkin: ISODate("2024-06-05"),
    checkout: ISODate("2024-06-08"),
    total: 1050,
  },
  {
    _id: 3,
    userId: 3,
    listingId: 3,
    checkin: ISODate("2024-07-10"),
    checkout: ISODate("2024-07-12"),
    total: 440,
  },
  {
    _id: 4,
    userId: 7,
    listingId: 4,
    checkin: ISODate("2024-05-15"),
    checkout: ISODate("2024-05-18"),
    total: 840,
  },
  {
    _id: 5,
    userId: 9,
    listingId: 5,
    checkin: ISODate("2024-08-01"),
    checkout: ISODate("2024-08-03"),
    total: 640,
  },
  {
    _id: 7,
    userId: 12,
    listingId: 7,
    checkin: ISODate("2024-07-15"),
    checkout: ISODate("2024-07-18"),
    total: 1350,
  },
  {
    _id: 8,
    userId: 14,
    listingId: 1,
    checkin: ISODate("2024-09-01"),
    checkout: ISODate("2024-09-04"),
    total: 540,
  },
  {
    _id: 9,
    userId: 16,
    listingId: 9,
    checkin: ISODate("2024-06-20"),
    checkout: ISODate("2024-06-23"),
    total: 1200,
  },
  {
    _id: 10,
    userId: 18,
    listingId: 10,
    checkin: ISODate("2024-08-10"),
    checkout: ISODate("2024-08-12"),
    total: 380,
  },
  {
    _id: 12,
    userId: 2,
    listingId: 12,
    checkin: ISODate("2024-07-25"),
    checkout: ISODate("2024-07-27"),
    total: 500,
  },
  {
    _id: 13,
    userId: 19,
    listingId: 13,
    checkin: ISODate("2024-04-01"),
    checkout: ISODate("2024-04-03"),
    total: 260,
  },
  {
    _id: 14,
    userId: 11,
    listingId: 14,
    checkin: ISODate("2024-08-15"),
    checkout: ISODate("2024-08-18"),
    total: 1140,
  },
]);

// amenities
db.amenities.insertMany([
  {
    _id: 1,
    nome: "Wi-Fi",
    descricao: "Conexão de internet de alta velocidade",
  },
  { _id: 2, nome: "Piscina", descricao: "Piscina para uso dos hóspedes" },
  {
    _id: 3,
    nome: "Ar-condicionado",
    descricao: "Ar-condicionado em todos os cômodos",
  },
  {
    _id: 4,
    nome: "Estacionamento",
    descricao: "Garagem ou estacionamento gratuito",
  },
]);

// neighborhoods
db.neighborhoods.insertMany([
  {
    _id: 1,
    nome: "Centro",
    descricao: "Região central da cidade",
    lat: -21.76,
    lng: -43.35,
  },
  {
    _id: 2,
    nome: "Praia",
    descricao: "Região litorânea",
    lat: -23.0,
    lng: -43.5,
  },
  {
    _id: 3,
    nome: "Serra",
    descricao: "Região serrana",
    lat: -22.5,
    lng: -45.5,
  },
]);

// promotions
db.promotions.insertMany([
  {
    _id: 1,
    bairro: "Centro",
    percentual: 10,
    inicio: ISODate("2024-03-01"),
    fim: ISODate("2024-04-30"),
  },
  {
    _id: 2,
    bairro: "Praia",
    percentual: 15,
    inicio: ISODate("2024-06-01"),
    fim: ISODate("2024-06-15"),
  },
  {
    _id: 3,
    bairro: "Serra",
    percentual: 20,
    inicio: ISODate("2024-07-01"),
    fim: ISODate("2024-08-31"),
  },
]);
```

## 6) Consultas

Resumo executivo das pesquisas:

**Neo4j (12)**

- **Preço x Amenidades** : Estatísticas de preço por quantidade de amenidades ligada à `Listing`.
- **Comparação Hosts Premium vs Básicos** : Classifica hosts por diversidade de amenidades das listagens.
- **Taxa de Ocupação por Listagem** : Ocupação baseada em reservas realizadas versus possíveis no período.
- **Receita por Host** : Soma de `Booking.total` por host com `BOOKED → FOR → HOSTS`.
- **Sazonalidade por Bairro** : Reservas e receita por mês e bairro.
- **Eficácia de Promoções** : Reservas ocorridas durante promoções por bairro.
- **Diversidade de Tipos por Host** : Quantos tipos distintos um host oferece.
- **Preço por Bairro e Tipo** : Média de preço e contagem por bairro e tipo de imóvel.
- **Hóspedes Fiéis por Host** : Hóspedes com mais de uma reserva no mesmo host.
- **Listagens sem Piscina por Host** : Contagem de listagens de cada host sem amenidade “Piscina”.
- **Buckets de Preço por Host** : Distribuição de listagens por faixa de preço para cada host.
- **Bairro: Preço vs Qtd Amenidades** : Preço médio por bairro estratificado pela contagem de amenidades.

**MongoDB (12)**

- **Correlação Amenidades x Preço** : Agrupa por quantidade de amenidades e calcula preço médio, mínimo, máximo.
- **Análise por Bairro** : Preço médio, min/max, quantidade de listagens e média de amenidades por bairro.
- **Combinações Raras de Amenidades** : Identifica conjuntos de amenidades únicos com baixa frequência.
- **Performance por Tipo** : Receita total, média e ocupação por tipo de imóvel.
- **Bairros em Alta** : Taxa de ocupação real por bairro (sem sobreposição de reservas).
- **Ciclo de Vida** : Tempo até primeira reserva por host e rapidez de monetização.
- **Segmentação de Mercado** : Clusters de imóveis por preço + amenidades (Budget/Médio/Luxo).
- **Rentabilidade por Amenidade** : Qual amenidade contribui mais para receita total.
- **Anomalias de Pricing** : Imóveis com preço fora do padrão para seu tipo/bairro.
- **Hosts Diversificados** : Portfólio em múltiplos tipos e bairros com métricas de eficiência.
- **Imóveis Similares (Clustering)** : Agrupa imóveis por padrões de estrutura (preço, amenidades, localização).
- **Oportunidades** : Bairros subutilizados com potencial de crescimento.

Há intencionalmente temas similares presentes em ambos bancos como por exemplo: preço x amenidades, para existir uma comparação na forma das pesquisas

### 6.1) Neo4j

**1. Preço x Amenidades (estatísticas por quantidade de amenidades)**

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

![1769211971918](image/relatório/1769211971918.png)

**2. Comparação de hosts (múltiplas amenidades vs básicas)**

se um host tem Listagens com 3 ou mais amenidades ele é um host "premium", 2 amenidades "Confortável" e uma amenidade "Básico"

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
  AVG(numListings) AS mediaListagensPorHost
ORDER BY qtdHosts DESC
```

![1769212063739](image/relatório/1769212063739.png)

**3. Taxa de ocupação por listagem (reservas / possíveis)**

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

**4. Receita por host**

```cypher
MATCH (guest:User)-[:BOOKED]->(b:Booking)-[:FOR]->(l:Listing)<-[:HOSTS]-(host:User)
RETURN host.id AS hostId, host.nome AS hostNome, SUM(b.total) AS receita, COUNT(b) AS reservas
ORDER BY receita DESC
```

![1769212481124](image/relatório/1769212481124.png)

**5. Sazonalidade de reservas por bairro**

```cypher
MATCH (b:Booking)-[:FOR]->(l:Listing)-[:LOCATED_IN]->(n:Neighborhood)
RETURN n.nome AS bairro, b.checkin.month AS mes, COUNT(b) AS reservas, SUM(b.total) AS receita
ORDER BY bairro, mes
```

![1769212544943](image/relatório/1769212544943.png)

**6. Eficácia de promoções (reservas durante promoção)**

```cypher
MATCH (p:Promotion)-[:APPLIES_TO]->(n:Neighborhood)<-[:LOCATED_IN]-(l:Listing)
MATCH (b:Booking)-[:FOR]->(l)
WHERE b.checkin >= p.inicio AND b.checkin <= p.fim
RETURN p.id AS promoId, n.nome AS bairro, COUNT(b) AS reservasDurantePromo
ORDER BY reservasDurantePromo DESC
```

![1769212589963](image/relatório/1769212589963.png)

**7. Diversidade de tipos por host**

```cypher
MATCH (u:User)-[:HOSTS]->(l:Listing)
RETURN u.id AS hostId, u.nome AS hostNome, SIZE(COLLECT(DISTINCT l.tipo)) AS diversidade, COLLECT(DISTINCT l.tipo) AS tipos
ORDER BY diversidade DESC
```

![1769217486612](image/relatório/1769217486612.png)

**8. Preço por bairro e tipo**

```cypher
MATCH (l:Listing)-[:LOCATED_IN]->(n:Neighborhood)
RETURN n.nome AS bairro, l.tipo AS tipo, AVG(l.preco_noite) AS precoMedio, COUNT(l) AS qtd
ORDER BY bairro, tipo
```

![1769212687831](image/relatório/1769212687831.png)

**9. Hóspedes fiéis por host**

```cypher
MATCH (guest:User)-[:BOOKED]->(b:Booking)-[:FOR]->(l:Listing)<-[:HOSTS]-(host:User)
WITH host, guest, COUNT(b) AS num
WHERE num > 1
RETURN host.id AS hostId, host.nome AS hostNome, COUNT(DISTINCT guest) AS qtdHospedesFieis
ORDER BY qtdHospedesFieis DESC
```

**10. Listagens sem piscina (por host)**

```cypher
MATCH (host:User)-[:HOSTS]->(l:Listing)
WHERE NOT (l)-[:HAS_AMENITY]->(:Amenity {nome:'Piscina'})
WITH host, COUNT(l) AS listagensSemPiscina
MATCH (host)-[:HOSTS]->(lAll:Listing)
WITH host, listagensSemPiscina, COUNT(lAll) AS totalListagens
RETURN host.id AS hostId, host.nome AS hostNome, listagensSemPiscina, totalListagens
ORDER BY listagensSemPiscina DESC
```

![1769213117890](image/relatório/1769213117890.png)

**11. Listagens por bucket de preço**

```cypher
MATCH (l:Listing)
WITH CASE WHEN l.preco_noite < 200 THEN '<200'
    WHEN l.preco_noite <= 300 THEN '200-300'
    ELSE '>300' END AS faixa
RETURN faixa, COUNT(*) AS qtd
ORDER BY faixa
```

![1769213517763](image/relatório/1769213517763.png)

**12. Bairro: preço vs quantidade de amenidades**

```cypher
MATCH (l:Listing)-[:LOCATED_IN]->(n:Neighborhood)
OPTIONAL MATCH (l)-[:HAS_AMENITY]->(a:Amenity)
WITH n, l, COUNT(a) AS qtdAmenidades
RETURN n.nome AS bairro, qtdAmenidades, AVG(l.preco_noite) AS precoMedio, COUNT(l) AS qtdListagens
ORDER BY bairro, qtdAmenidades
```

![1769213574972](image/relatório/1769213574972.png)

### 6.2) MongoDB

**1. Correlação: Amenidades x Preço**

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

![1769215042334](image/relatório/1769215042334.png)

**2. Análise por bairro (preço e amenidades)**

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

![1769215103902](image/relatório/1769215103902.png)

**3. Combinações raras de amenidades**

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

![1769215195774](image/relatório/1769215195774.png)

**4. Performance por tipo de imóvel (receita total, média e ocupação)**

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

![1769216158230](image/relatório/1769216158230.png)

**5. Bairros em alta (taxa de ocupação real)**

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

![1769216260902](image/relatório/1769216260902.png)

**6. Ciclo de vida (tempo até primeira reserva)**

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

**7. Segmentação de mercado (clusters de imóveis)**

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

![1769216361780](image/relatório/1769216361780.png)

**8. Rentabilidade por amenidade**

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

![1769216409062](image/relatório/1769216409062.png)

**9. Anomalias de pricing (imóveis com preço inconsistente)**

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

**10. Hosts com portfólio diversificado (múltiplos tipos)**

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

![1769216506282](image/relatório/1769216506282.png)

**11. Imóveis similares (clustering por padrões estruturais)**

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

**12. Oportunidades (bairros subutilizados)**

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

## 7) Entrega (orientação)

- Exportar o dump do **Neo4j** e do **MongoDB**.
- Anexar este relatório no Classroom junto aos dumps.

### Comandos sugeridos para dump

- **Neo4j (neo4j-admin)**:

```bash
neo4j-admin database dump neo4j --to=neo4j.dump
```

- **MongoDB (mongodump)**:

```bash
mongodump --db airbnb --out mongo_dump
```
