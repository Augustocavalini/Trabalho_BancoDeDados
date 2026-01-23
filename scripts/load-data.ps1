# Script PowerShell para carregar todos os dados automaticamente
# Execute: .\scripts\load-data.ps1

Write-Host "🚀 Carregando dados no Neo4j e MongoDB..." -ForegroundColor Green
Write-Host ""

# Verificar se os containers estão rodando
Write-Host "📋 Verificando containers..." -ForegroundColor Yellow
docker-compose ps

Write-Host ""
Write-Host "⏳ Aguardando 5 segundos para garantir que os bancos estão prontos..." -ForegroundColor Yellow
Start-Sleep -Seconds 5

# Neo4j
Write-Host ""
Write-Host "📊 Carregando dados no Neo4j..." -ForegroundColor Cyan
docker exec -i airbnb-neo4j cypher-shell -u neo4j -p password -f /import/seed.cypher

if ($LASTEXITCODE -eq 0) {
    Write-Host "✅ Dados do Neo4j carregados com sucesso!" -ForegroundColor Green
} else {
    Write-Host "❌ Erro ao carregar dados no Neo4j" -ForegroundColor Red
}

# MongoDB
Write-Host ""
Write-Host "📊 Carregando dados no MongoDB..." -ForegroundColor Cyan

Write-Host "  → Importando usuários..." -ForegroundColor Gray
docker exec -i airbnb-mongodb mongoimport --username root --password password --authenticationDatabase admin --db airbnb --collection users --file /docker-entrypoint-initdb.d/users.json --jsonArray

Write-Host "  → Importando anúncios..." -ForegroundColor Gray
docker exec -i airbnb-mongodb mongoimport --username root --password password --authenticationDatabase admin --db airbnb --collection listings --file /docker-entrypoint-initdb.d/listings.json --jsonArray

Write-Host "  → Importando reservas..." -ForegroundColor Gray
docker exec -i airbnb-mongodb mongoimport --username root --password password --authenticationDatabase admin --db airbnb --collection bookings --file /docker-entrypoint-initdb.d/bookings.json --jsonArray

Write-Host "  → Importando promoções..." -ForegroundColor Gray
docker exec -i airbnb-mongodb mongoimport --username root --password password --authenticationDatabase admin --db airbnb --collection promotions --file /docker-entrypoint-initdb.d/promotions.json --jsonArray

Write-Host "  → Importando amenidades..." -ForegroundColor Gray
docker exec -i airbnb-mongodb mongoimport --username root --password password --authenticationDatabase admin --db airbnb --collection amenities --file /docker-entrypoint-initdb.d/amenities.json --jsonArray

Write-Host "  → Importando bairros..." -ForegroundColor Gray
docker exec -i airbnb-mongodb mongoimport --username root --password password --authenticationDatabase admin --db airbnb --collection neighborhoods --file /docker-entrypoint-initdb.d/neighborhoods.json --jsonArray

if ($LASTEXITCODE -eq 0) {
    Write-Host "✅ Dados do MongoDB carregados com sucesso!" -ForegroundColor Green
} else {
    Write-Host "❌ Erro ao carregar dados no MongoDB" -ForegroundColor Red
}

Write-Host ""
Write-Host "🎉 Processo concluído!" -ForegroundColor Green
Write-Host ""
Write-Host "Acesse:" -ForegroundColor Yellow
Write-Host "  Neo4j: http://localhost:7474 (user: neo4j, pass: password)" -ForegroundColor White
Write-Host "  MongoDB: mongodb://root:password@localhost:27017/" -ForegroundColor White
