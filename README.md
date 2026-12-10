# Lavoratto Ateliê (macOS Nativo)

Aplicativo nativo para macOS em **Swift 6 + SwiftUI + SwiftData + Swift Charts**, desenhado com estética editorial minimalista de perfumaria artesanal e fluxos guiados por **máquinas de estado** para quem trabalha sozinha e não quer lidar com planilhas ou sistemas complicados.

## Os 4 espaços do Ateliê

1. **Hoje** — Saudação com resumo em uma frase e 3 caminhos guiados passo a passo: *Registrar uma Venda*, *Anotar uma Compra* e *Criar ou Precificar Produto*.
2. **Produtos** — Fórmulas modulares (monte uma vez e troque essência, frasco, caixa ou rótulo na hora), orçamento pronto para WhatsApp e **Coleções** com barra de progresso até o ponto de equilíbrio.
3. **Prateleira** — Estoque de insumos, itens parados há 30d+, sugestões *"O que dá pra fazer?"* sem gastar nada novo, simulador de compra em volume sob demanda e **Pronta-Entrega com Desapego sem prejuízo**.
4. **Dinheiro** — Três números claros (*Entrou em Vendas*, *Lucro Real* e *Livre no Caixa*), verba criativa para novidades, despesas do mês e exportação CSV.

## Como gerar e abrir o `.app`

```bash
chmod +x scripts/build-app.sh
./scripts/build-app.sh
open "build/Lavoratto Ateliê.app"
```

## Testes

```bash
swift test
```
