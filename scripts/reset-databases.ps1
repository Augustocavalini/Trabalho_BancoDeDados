# Script PowerShell para resetar e recarregar os bancos de dados
# Execute: .\scripts\reset-databases.ps1

Write-Host "🔄 Resetando bancos de dados Neo4j e MongoDB..." -ForegroundColor Green
Write-Host ""

# Verificar se os containers estão rodando
Write-Host "📋 Verificando containers..." -ForegroundColor Yellow
docker-compose ps

Write-Host ""
Write-Host "🗑️  Limpando dados existentes..." -ForegroundColor Red

# Limpar Neo4j
Write-Host ""
Write-Host "  → Limpando Neo4j..." -ForegroundColor Yellow
docker exec -i airbnb-neo4j cypher-shell -u neo4j -p password "MATCH (n) DETACH DELETE n;"

if ($LASTEXITCODE -eq 0) {
    Write-Host "    ✅ Neo4j limpo com sucesso!" -ForegroundColor Green
} else {
    Write-Host "    ❌ Erro ao limpar Neo4j" -ForegroundColor Red
}

# Limpar MongoDB
Write-Host ""
Write-Host "  → Limpando MongoDB..." -ForegroundColor Yellow
docker exec -i airbnb-mongodb mongosh --username root --password password --authenticationDatabase admin --eval "use airbnb; db.dropDatabase();"

if ($LASTEXITCODE -eq 0) {
    Write-Host "    ✅ MongoDB limpo com sucesso!" -ForegroundColor Green
} else {
    Write-Host "    ❌ Erro ao limpar MongoDB" -ForegroundColor Red
}

Write-Host ""
Write-Host "⏳ Aguardando 3 segundos..." -ForegroundColor Yellow
Start-Sleep -Seconds 3

# Recarregar dados
Write-Host ""
Write-Host "📊 Recarregando dados..." -ForegroundColor Cyan
Write-Host ""

# Neo4j
Write-Host "  → Carregando dados no Neo4j..." -ForegroundColor Cyan
docker exec -i airbnb-neo4j cypher-shell -u neo4j -p password -f /import/seed.cypher

if ($LASTEXITCODE -eq 0) {
    Write-Host "    ✅ Dados do Neo4j carregados com sucesso!" -ForegroundColor Green
} else {
    Write-Host "    ❌ Erro ao carregar dados no Neo4j" -ForegroundColor Red
}

# MongoDB
Write-Host ""
Write-Host "  → Carregando dados no MongoDB..." -ForegroundColor Cyan

Write-Host "    • Importando usuários..." -ForegroundColor Gray
docker exec -i airbnb-mongodb mongoimport --username root --password password --authenticationDatabase admin --db airbnb --collection users --file /docker-entrypoint-initdb.d/users.json --jsonArray

Write-Host "    • Importando anúncios..." -ForegroundColor Gray
docker exec -i airbnb-mongodb mongoimport --username root --password password --authenticationDatabase admin --db airbnb --collection listings --file /docker-entrypoint-initdb.d/listings.json --jsonArray

Write-Host "    • Importando reservas..." -ForegroundColor Gray
docker exec -i airbnb-mongodb mongoimport --username root --password password --authenticationDatabase admin --db airbnb --collection bookings --file /docker-entrypoint-initdb.d/bookings.json --jsonArray

Write-Host "    • Importando promoções..." -ForegroundColor Gray
docker exec -i airbnb-mongodb mongoimport --username root --password password --authenticationDatabase admin --db airbnb --collection promotions --file /docker-entrypoint-initdb.d/promotions.json --jsonArray

Write-Host "    • Importando amenidades..." -ForegroundColor Gray
docker exec -i airbnb-mongodb mongoimport --username root --password password --authenticationDatabase admin --db airbnb --collection amenities --file /docker-entrypoint-initdb.d/amenities.json --jsonArray

Write-Host "    • Importando bairros..." -ForegroundColor Gray
docker exec -i airbnb-mongodb mongoimport --username root --password password --authenticationDatabase admin --db airbnb --collection neighborhoods --file /docker-entrypoint-initdb.d/neighborhoods.json --jsonArray

if ($LASTEXITCODE -eq 0) {
    Write-Host "    ✅ Dados do MongoDB carregados com sucesso!" -ForegroundColor Green
} else {
    Write-Host "    ❌ Erro ao carregar dados no MongoDB" -ForegroundColor Red
}

Write-Host ""
Write-Host "🎉 Reset e recarga concluídos!" -ForegroundColor Green
Write-Host ""
Write-Host "Acesse:" -ForegroundColor Yellow
Write-Host "  Neo4j: http://localhost:7474 (user: neo4j, pass: password)" -ForegroundColor White
Write-Host "  MongoDB: mongodb://root:password@localhost:27017/" -ForegroundColor White
