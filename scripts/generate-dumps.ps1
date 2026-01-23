# Script PowerShell para gerar dumps (backups) dos bancos de dados
# Execute: .\scripts\generate-dumps.ps1

Write-Host "💾 Gerando dumps dos bancos de dados..." -ForegroundColor Green
Write-Host ""

# Criar diretório para dumps se não existir
$dumpsDir = "dumps"
if (-Not (Test-Path $dumpsDir)) {
    New-Item -ItemType Directory -Path $dumpsDir | Out-Null
    Write-Host "📁 Diretório 'dumps' criado" -ForegroundColor Gray
}

# Neo4j Dump
Write-Host "📊 Gerando dump do Neo4j..." -ForegroundColor Cyan
docker exec airbnb-neo4j neo4j-admin database dump neo4j --to-path=/import

if ($LASTEXITCODE -eq 0) {
    # Copiar dump para pasta dumps/
    Copy-Item "data\neo4j\neo4j.dump" -Destination "dumps\neo4j-airbnb.dump" -Force
    Write-Host "✅ Dump do Neo4j criado: dumps\neo4j-airbnb.dump" -ForegroundColor Green
} else {
    Write-Host "❌ Erro ao gerar dump do Neo4j" -ForegroundColor Red
}

# MongoDB Dump
Write-Host ""
Write-Host "📊 Gerando dump do MongoDB..." -ForegroundColor Cyan
docker exec airbnb-mongodb mongodump --username root --password password --authenticationDatabase admin --db airbnb --out /dump

if ($LASTEXITCODE -eq 0) {
    # Copiar dump para host
    docker cp airbnb-mongodb:/dump/airbnb dumps/mongodb-airbnb
    Write-Host "✅ Dump do MongoDB criado: dumps\mongodb-airbnb\" -ForegroundColor Green
} else {
    Write-Host "❌ Erro ao gerar dump do MongoDB" -ForegroundColor Red
}

Write-Host ""
Write-Host "🎉 Dumps gerados com sucesso!" -ForegroundColor Green
Write-Host "📁 Localização: ./dumps/" -ForegroundColor Yellow
